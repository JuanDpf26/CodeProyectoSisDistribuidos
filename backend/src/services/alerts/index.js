require('dotenv').config()
const grpc = require('@grpc/grpc-js')
const protoLoader = require('@grpc/proto-loader')
const path = require('path')
const supabase = require('../../config/supabase')
const { connect, publish } = require('../../kafka/producer')
const { createConsumer } = require('../../kafka/consumer')

const PROTO_PATH = path.join(__dirname, '../../grpc/proto/ecobogota.proto')
const packageDef = protoLoader.loadSync(PROTO_PATH, {
  keepCase: true, longs: String, enums: String, defaults: true, oneofs: true
})
const proto = grpc.loadPackageDefinition(packageDef).ecobogota

const createAlert = async (call, callback) => {
  try {
    const { report_id, title, description, priority, localidad, address } = call.request

    const { data, error } = await supabase
      .from('alerts')
      .insert({ report_id, title, description, priority, localidad, address })
      .select().single()

    if (error) throw error

    await publish('alerts.triggered', { id: data.id, title, priority, localidad })

    callback(null, { id: data.id, success: true, message: 'Alerta creada' })
  } catch (err) {
    callback({ code: grpc.status.INTERNAL, message: err.message })
  }
}

const getAlerts = async (call, callback) => {
  try {
    let query = supabase.from('alerts').select('*').order('created_at', { ascending: false })
    if (call.request.active_only) query = query.eq('is_active', true)

    const { data, error } = await query
    if (error) throw error

    callback(null, {
      alerts: data.map(a => ({
        id: a.id, title: a.title, description: a.description || '',
        priority: a.priority, localidad: a.localidad || '',
        is_active: a.is_active, created_at: a.created_at
      }))
    })
  } catch (err) {
    callback({ code: grpc.status.INTERNAL, message: err.message })
  }
}

// Consumir eventos Kafka de alertas
const startConsumer = async () => {
  await createConsumer('alert-service', ['alerts.triggered'], async (topic, data) => {
    console.log(`🚨 [Alert Service] Procesando alerta:`, data)
    if (data.report_id && !data.id) {
      await supabase.from('alerts').insert({
        report_id: data.report_id,
        title: data.title,
        description: data.description,
        priority: data.priority,
        localidad: data.localidad,
        address: data.address,
        grpc_processed: true
      })
    } else {
      await supabase.from('alerts')
        .update({ grpc_processed: true })
        .eq('id', data.id)
    }
  })
}

const server = new grpc.Server()
server.addService(proto.AlertService.service, { createAlert, getAlerts })

const PORT = process.env.ALERT_SERVICE_PORT || 3003
server.bindAsync(`0.0.0.0:${PORT}`,
  grpc.ServerCredentials.createInsecure(), async () => {
    console.log(`✅ Alert Service gRPC corriendo en puerto ${PORT}`)
    await connect()
    await startConsumer()
  })