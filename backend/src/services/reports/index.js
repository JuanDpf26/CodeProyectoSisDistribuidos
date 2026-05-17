require('dotenv').config()
const grpc = require('@grpc/grpc-js')
const protoLoader = require('@grpc/proto-loader')
const path = require('path')
const supabase = require('../../config/supabase')
const { publish } = require('../../kafka/producer')

const PROTO_PATH = path.join(__dirname, '../../grpc/proto/ecobogota.proto')
const packageDef = protoLoader.loadSync(PROTO_PATH, {
  keepCase: true, longs: String, enums: String, defaults: true, oneofs: true
})
const proto = grpc.loadPackageDefinition(packageDef).ecobogota

const createReport = async (call, callback) => {
  try {
    const { title, description, waste_type, urgency_level, 
            localidad, address, citizen_id, image_url } = call.request

    const { data, error } = await supabase
      .from('reports')
      .insert({
        title, description, waste_type, urgency_level,
        localidad, address, citizen_id, image_url,
        status: 'pendiente'
      })
      .select()
      .single()

    if (error) throw error

    // Publicar evento Kafka
    await publish('reports.created', {
      id: data.id,
      report_code: data.report_code,
      title: data.title,
      urgency_level: data.urgency_level,
      localidad: data.localidad,
      citizen_id: data.citizen_id
    })

    // Si es crítico, disparar alerta
    if (urgency_level === 'critica') {
      await publish('alerts.triggered', {
        report_id: data.id,
        title: `⚠️ Alerta crítica: ${title}`,
        description,
        priority: 'critica',
        localidad,
        address
      })
    }

    callback(null, {
      id: data.id,
      report_code: data.report_code,
      status: data.status,
      message: 'Reporte creado exitosamente',
      success: true
    })
  } catch (err) {
    callback({ code: grpc.status.INTERNAL, message: err.message })
  }
}

const getReports = async (call, callback) => {
  try {
    let query = supabase.from('reports').select('*')
    if (call.request.status) query = query.eq('status', call.request.status)
    if (call.request.localidad) query = query.eq('localidad', call.request.localidad)
    query = query.order('created_at', { ascending: false })
      .limit(call.request.limit || 50)

    const { data, error } = await query
    if (error) throw error

    callback(null, {
      reports: data.map(r => ({
        id: r.id,
        report_code: r.report_code,
        title: r.title,
        status: r.status,
        urgency_level: r.urgency_level,
        localidad: r.localidad,
        address: r.address,
        waste_type: r.waste_type,
        created_at: r.created_at
      })),
      total: data.length
    })
  } catch (err) {
    callback({ code: grpc.status.INTERNAL, message: err.message })
  }
}

const updateStatus = async (call, callback) => {
  try {
    const { report_id, new_status, changed_by, notes } = call.request

    const { data: old } = await supabase
      .from('reports').select('status').eq('id', report_id).single()

    const { data, error } = await supabase
      .from('reports')
      .update({ 
        status: new_status,
        resolved_at: new_status === 'resuelto' ? new Date().toISOString() : null
      })
      .eq('id', report_id)
      .select().single()

    if (error) throw error

    await supabase.from('report_status_history').insert({
      report_id, old_status: old?.status,
      new_status, changed_by, notes
    })

    await publish('reports.status_updated', {
      report_id, old_status: old?.status, new_status, changed_by
    })

    callback(null, {
      id: data.id, report_code: data.report_code,
      status: data.status, message: 'Estado actualizado', success: true
    })
  } catch (err) {
    callback({ code: grpc.status.INTERNAL, message: err.message })
  }
}

const server = new grpc.Server()
server.addService(proto.ReportService.service, {
  createReport, getReports, updateStatus
})

const PORT = process.env.REPORT_SERVICE_PORT || 3002
server.bindAsync(`0.0.0.0:${PORT}`,
  grpc.ServerCredentials.createInsecure(), () => {
    console.log(`✅ Report Service gRPC corriendo en puerto ${PORT}`)
  })