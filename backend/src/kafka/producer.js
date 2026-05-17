const { Kafka } = require('kafkajs')

const kafka = new Kafka({
  clientId: 'ecobogota-producer',
  brokers: [process.env.KAFKA_BROKER || 'localhost:9092'],
  retry: { retries: 3 }
})

const producer = kafka.producer()
let connected = false

const connect = async () => {
  try {
    await producer.connect()
    connected = true
    console.log('✅ Kafka producer conectado')
  } catch (err) {
    console.log('⚠️  Kafka no disponible — modo simulado activo')
    connected = false
  }
}

const publish = async (topic, message) => {
  const payload = {
    topic,
    message,
    timestamp: new Date().toISOString(),
    eventId: require('uuid').v4()
  }

  if (!connected) {
    console.log(`📨 [KAFKA SIMULADO] Topic: ${topic}`, message)
    return { simulated: true, ...payload }
  }

  try {
    await producer.send({
      topic,
      messages: [{ 
        key: message.id || 'event',
        value: JSON.stringify(message) 
      }]
    })
    console.log(`📨 [KAFKA] Topic: ${topic}`, message)
    return payload
  } catch (err) {
    console.log(`📨 [KAFKA SIMULADO] Topic: ${topic}`, message)
    return { simulated: true, ...payload }
  }
}

module.exports = { connect, publish }