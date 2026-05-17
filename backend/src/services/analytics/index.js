require('dotenv').config()
const grpc = require('@grpc/grpc-js')
const protoLoader = require('@grpc/proto-loader')
const path = require('path')
const supabase = require('../../config/supabase')
const { createConsumer } = require('../../kafka/consumer')

const PROTO_PATH = path.join(__dirname, '../../grpc/proto/ecobogota.proto')
const packageDef = protoLoader.loadSync(PROTO_PATH, {
  keepCase: true, longs: String, enums: String, defaults: true, oneofs: true
})
const proto = grpc.loadPackageDefinition(packageDef).ecobogota

const getStats = async (call, callback) => {
  try {
    const { data: reports } = await supabase.from('reports').select('id, status, localidad')
    const { data: alerts } = await supabase.from('alerts').select('id').eq('is_active', true)

    const total = reports?.length || 0
    const resueltos = reports?.filter(r => r.status === 'resuelto').length || 0
    const localidades = new Set(reports?.map(r => r.localidad)).size

    callback(null, {
      total_reports: total,
      resolved_reports: resueltos,
      active_alerts: alerts?.length || 0,
      resolution_rate: total > 0 ? (resueltos / total) * 100 : 0,
      active_localidades: localidades
    })
  } catch (err) {
    callback({ code: grpc.status.INTERNAL, message: err.message })
  }
}

const startConsumer = async () => {
  await createConsumer('analytics-service', 
    ['reports.created', 'reports.status_updated'], 
    async (topic, data) => {
      console.log(`📊 [Analytics] Evento recibido: ${topic}`, data)
    })
}

const server = new grpc.Server()
server.addService(proto.AnalyticsService.service, { getStats })

const PORT = process.env.ANALYTICS_SERVICE_PORT || 3005
server.bindAsync(`0.0.0.0:${PORT}`,
  grpc.ServerCredentials.createInsecure(), async () => {
    console.log(`✅ Analytics Service gRPC corriendo en puerto ${PORT}`)
    await startConsumer()
  })