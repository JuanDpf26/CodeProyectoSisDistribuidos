const { Kafka } = require('kafkajs')

const kafka = new Kafka({
  clientId: 'ecobogota-consumer',
  brokers: [process.env.KAFKA_BROKER || 'localhost:9092'],
  retry: { retries: 3 }
})

const createConsumer = async (groupId, topics, handler) => {
  try {
    const consumer = kafka.consumer({ groupId })
    await consumer.connect()
    for (const topic of topics) {
      await consumer.subscribe({ topic, fromBeginning: false })
    }
    await consumer.run({
      eachMessage: async ({ topic, message }) => {
        try {
          const data = JSON.parse(message.value.toString())
          await handler(topic, data)
        } catch (err) {
          console.error('Error procesando mensaje Kafka:', err)
        }
      }
    })
    console.log(`✅ Kafka consumer [${groupId}] escuchando: ${topics.join(', ')}`)
  } catch (err) {
    console.log(`⚠️  Kafka consumer [${groupId}] en modo simulado`)
  }
}

module.exports = { createConsumer }