require('dotenv').config()
const express = require('express')
const cors = require('cors')
const grpc = require('@grpc/grpc-js')
const protoLoader = require('@grpc/proto-loader')
const path = require('path')
const { authMiddleware, requireRole } = require('../middleware/auth.middleware')
const { connect, publish } = require('../kafka/producer')
const supabase = require('../config/supabase')

const app = express()
app.use(cors())
app.use(express.json())

// Cargar proto
const PROTO_PATH = path.join(__dirname, '../grpc/proto/ecobogota.proto')
const packageDef = protoLoader.loadSync(PROTO_PATH, {
  keepCase: true, longs: String, enums: String, defaults: true, oneofs: true
})
const proto = grpc.loadPackageDefinition(packageDef).ecobogota

// Clientes gRPC
const reportClient = new proto.ReportService(
  `localhost:${process.env.REPORT_SERVICE_PORT || 3002}`,
  grpc.credentials.createInsecure()
)
const alertClient = new proto.AlertService(
  `localhost:${process.env.ALERT_SERVICE_PORT || 3003}`,
  grpc.credentials.createInsecure()
)
const analyticsClient = new proto.AnalyticsService(
  `localhost:${process.env.ANALYTICS_SERVICE_PORT || 3005}`,
  grpc.credentials.createInsecure()
)

// Helper para promisificar gRPC
const grpcCall = (client, method, request) => {
  return new Promise((resolve, reject) => {
    client[method](request, (err, response) => {
      if (err) reject(err)
      else resolve(response)
    })
  })
}

// =============================================
// HEALTH CHECK
// =============================================
app.get('/health', (req, res) => {
  res.json({
    status: 'online',
    service: 'API Gateway',
    timestamp: new Date().toISOString(),
    services: {
      report_service: `localhost:${process.env.REPORT_SERVICE_PORT || 3002}`,
      alert_service: `localhost:${process.env.ALERT_SERVICE_PORT || 3003}`,
      analytics_service: `localhost:${process.env.ANALYTICS_SERVICE_PORT || 3005}`
    }
  })
})

// =============================================
// AUTH ROUTES
// =============================================
app.post('/api/auth/login', async (req, res) => {
  try {
    const { email, password } = req.body
    const { data, error } = await supabase.auth.signInWithPassword({ email, password })
    if (error) return res.status(401).json({ error: error.message })

    const { data: profile } = await supabase
      .from('profiles').select('*').eq('id', data.user.id).single()

    await publish('auth.login', { user_id: data.user.id, role: profile?.role })

    res.json({ 
      user: data.user, 
      session: data.session, 
      profile 
    })
  } catch (err) {
    res.status(500).json({ error: err.message })
  }
})

app.post('/api/auth/register', async (req, res) => {
  try {
    const { email, password, full_name, role, cedula, localidad } = req.body
    const { data, error } = await supabase.auth.signUp({
      email, password,
      options: { data: { full_name, role, cedula, localidad } }
    })
    if (error) return res.status(400).json({ error: error.message })

    await publish('auth.register', { user_id: data.user?.id, role })

    res.json({ user: data.user, session: data.session })
  } catch (err) {
    res.status(500).json({ error: err.message })
  }
})

app.get('/api/auth/profile', authMiddleware, async (req, res) => {
  res.json({ user: req.user, profile: req.user.profile })
})

// =============================================
// REPORTS ROUTES
// =============================================
app.get('/api/reports', authMiddleware, async (req, res) => {
  try {
    const { status, localidad, limit, offset } = req.query
    const response = await grpcCall(reportClient, 'getReports', {
      status: status || '',
      localidad: localidad || '',
      limit: parseInt(limit) || 50,
      offset: parseInt(offset) || 0
    })
    res.json(response)
  } catch (err) {
    // Fallback directo a Supabase si gRPC no está disponible
    const { data } = await supabase.from('reports').select('*')
      .order('created_at', { ascending: false })
    res.json({ reports: data, total: data?.length || 0 })
  }
})

app.post('/api/reports', authMiddleware, async (req, res) => {
  try {
    const { title, description, waste_type, urgency_level, 
            localidad, address, image_url } = req.body

    const response = await grpcCall(reportClient, 'createReport', {
      title, description, waste_type, urgency_level,
      localidad, address, image_url: image_url || '',
      citizen_id: req.user.id
    })
    res.json(response)
  } catch (err) {
    // Fallback directo a Supabase
    const { data, error } = await supabase.from('reports').insert({
      title: req.body.title,
      description: req.body.description,
      waste_type: req.body.waste_type,
      urgency_level: req.body.urgency_level,
      localidad: req.body.localidad,
      address: req.body.address,
      citizen_id: req.user.id,
      status: 'pendiente'
    }).select().single()

    if (error) return res.status(400).json({ error: error.message })

    await publish('reports.created', {
      id: data.id, title: data.title,
      urgency_level: data.urgency_level, localidad: data.localidad
    })

    res.json({ ...data, success: true })
  }
})

app.patch('/api/reports/:id/status', authMiddleware, 
  requireRole('autoridad_ambiental', 'empresa_recoleccion'), async (req, res) => {
  try {
    const { new_status, notes } = req.body
    const response = await grpcCall(reportClient, 'updateStatus', {
      report_id: req.params.id,
      new_status, notes: notes || '',
      changed_by: req.user.id
    })
    res.json(response)
  } catch (err) {
    const { data, error } = await supabase.from('reports')
      .update({ status: req.body.new_status })
      .eq('id', req.params.id).select().single()
    if (error) return res.status(400).json({ error: error.message })
    res.json({ ...data, success: true })
  }
})

// =============================================
// ALERTS ROUTES
// =============================================
app.get('/api/alerts', authMiddleware, async (req, res) => {
  try {
    const response = await grpcCall(alertClient, 'getAlerts', {
      active_only: req.query.active_only === 'true'
    })
    res.json(response)
  } catch (err) {
    const { data } = await supabase.from('alerts').select('*')
      .order('created_at', { ascending: false })
    res.json({ alerts: data || [] })
  }
})

app.post('/api/alerts', authMiddleware,
  requireRole('autoridad_ambiental'), async (req, res) => {
  try {
    const response = await grpcCall(alertClient, 'createAlert', req.body)
    res.json(response)
  } catch (err) {
    const { data, error } = await supabase.from('alerts')
      .insert(req.body).select().single()
    if (error) return res.status(400).json({ error: error.message })
    res.json({ ...data, success: true })
  }
})

// =============================================
// ANALYTICS ROUTES
// =============================================
app.get('/api/analytics/stats', authMiddleware, async (req, res) => {
  try {
    const response = await grpcCall(analyticsClient, 'getStats', {
      period: req.query.period || 'month'
    })
    res.json(response)
  } catch (err) {
    const { data: reports } = await supabase.from('reports').select('id, status, localidad')
    const { data: alerts } = await supabase.from('alerts').select('id').eq('is_active', true)
    const total = reports?.length || 0
    const resueltos = reports?.filter(r => r.status === 'resuelto').length || 0
    res.json({
      total_reports: total,
      resolved_reports: resueltos,
      active_alerts: alerts?.length || 0,
      resolution_rate: total > 0 ? ((resueltos / total) * 100).toFixed(1) : 0,
      active_localidades: new Set(reports?.map(r => r.localidad)).size
    })
  }
})

// =============================================
// NOTIFICATIONS ROUTES
// =============================================
app.get('/api/notifications', authMiddleware, async (req, res) => {
  const { data } = await supabase.from('notifications')
    .select('*').eq('user_id', req.user.id)
    .order('created_at', { ascending: false })
  res.json({ notifications: data || [] })
})

app.patch('/api/notifications/:id/read', authMiddleware, async (req, res) => {
  const { data } = await supabase.from('notifications')
    .update({ is_read: true }).eq('id', req.params.id)
    .eq('user_id', req.user.id).select().single()
  res.json({ success: true, notification: data })
})

// =============================================
// SYSTEM HEALTH
// =============================================
app.get('/api/system/health', authMiddleware, async (req, res) => {
  const { data } = await supabase.from('system_health').select('*')
  res.json({ services: data || [] })
})

// Start
const PORT = process.env.PORT || 3000
app.listen(PORT, async () => {
  console.log(`✅ API Gateway corriendo en http://localhost:${PORT}`)
  await connect()
})