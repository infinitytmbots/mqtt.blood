// The MQTT.js side of the benchmark: the same workloads as ../blood/main.blood.
import mqtt from 'mqtt'

const url = process.env.MQTT_BENCH_URL
const options = { protocolVersion: 5, properties: { receiveMaximum: 1000 } }
const payload = Buffer.alloc(100, 'x')
const now = () => Number(process.hrtime.bigint())
const report = (workload, count, ns) => console.log(JSON.stringify({ client: 'MQTT.js', workload, per_second: Math.floor((count * 1e9) / ns) }))

// At most 1,000 messages on their way, like the others.
function publishAll(client, topic, count, qos) {
  return new Promise((resolve, reject) => {
    let sent = 0
    let done = 0
    const next = () => {
      while (sent < count && sent - done < 1000) {
        sent++
        client.publish(topic, payload, { qos }, (e) => {
          if (e) return reject(e)
          if (++done === count) client.publishAsync('bench/end', 'x', { qos: 1 }).then(resolve, reject)
          else next()
        })
      }
    }
    next()
  })
}

const client = await mqtt.connectAsync(url, options)
for (const [name, count, qos] of [['publish QoS 0', 200000, 0], ['publish QoS 1', 100000, 1], ['publish QoS 2', 50000, 2]]) {
  const started = now()
  await publishAll(client, 'bench/none', count, qos)
  report(name, count, now() - started)
}
const source = await mqtt.connectAsync(url, options)
await client.subscribeAsync('bench/in', { qos: 1 })
{
  const count = 100000
  const started = now()
  let got = 0
  const all = new Promise((resolve) => client.on('message', () => { if (++got === count) resolve() }))
  await Promise.all([publishAll(source, 'bench/in', count, 1), all])
  report('receive QoS 1', count, now() - started)
}
const times = []
for (let i = 0; i < 5000; i++) {
  const at = now()
  await client.publishAsync('bench/none', 'x', { qos: 1 })
  times.push(now() - at)
}
times.sort((a, b) => a - b)
console.log(JSON.stringify({ client: 'MQTT.js', workload: 'latency QoS 1', p50_us: Math.floor(times[2500] / 1e3), p99_us: Math.floor(times[4950] / 1e3) }))
await client.endAsync()
await source.endAsync()
