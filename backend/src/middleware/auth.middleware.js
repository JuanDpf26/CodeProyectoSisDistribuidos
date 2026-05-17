const jwt = require('jsonwebtoken')
const supabase = require('../config/supabase')

const authMiddleware = async (req, res, next) => {
  try {
    const authHeader = req.headers.authorization
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      return res.status(401).json({ error: 'Token requerido' })
    }

    const token = authHeader.split(' ')[1]
    const { data: { user }, error } = await supabase.auth.getUser(token)

    if (error || !user) {
      return res.status(401).json({ error: 'Token inválido' })
    }

    const { data: profile } = await supabase
      .from('profiles')
      .select('*')
      .eq('id', user.id)
      .single()

    req.user = { ...user, profile }
    next()
  } catch (err) {
    return res.status(401).json({ error: 'No autorizado' })
  }
}

const requireRole = (...roles) => {
  return (req, res, next) => {
    const userRole = req.user?.profile?.role
    if (!roles.includes(userRole)) {
      return res.status(403).json({ 
        error: 'No tienes permisos para esta acción' 
      })
    }
    next()
  }
}

module.exports = { authMiddleware, requireRole }