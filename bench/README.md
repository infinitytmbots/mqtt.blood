# Benchmark

Compares mqtt.blood with [MQTT.js](https://github.com/mqttjs/MQTT.js) and [rumqttc](https://github.com/bytebeamio/rumqtt) on one local Mosquitto. Nothing in here is part of the package.

```sh
bash bench/run.sh 9
```

It needs Docker, Node.js, Rust and Python, uses port 38873 on 127.0.0.1, and works in a temporary folder.

- Messages have 100 bytes. All clients speak MQTT 5 and have at most 1,000 messages on their way.
- Publishing ends when the broker has acknowledged everything, or for QoS 0, a QoS 1 message sent after the rest.
- Receiving has a second connection of the same client publish 100,000 messages.
- Latency is one QoS 1 message at a time, from the call to its acknowledgement, 5,000 times.
- The programs run in a new random order each round, and the table has the median of all rounds.

## Results

Blood 0.0.20, MQTT.js 5.18.1 on Node.js 24.22.1, rumqttc 0.25.1 with Rust 1.97.1, Mosquitto 2.1.4 in Docker 29.4, macOS 27.2.1 on an Apple M4 Pro, 2026-12-24. Nine rounds, with other work running on the computer (load 12 to 15 on 10 cores).

| Median of 9 rounds | mqtt.blood | mqtt.blood, one task | MQTT.js | rumqttc |
|---|---:|---:|---:|---:|
| publish QoS 0, messages/s | 1,091,293 | 207,926 | 332,201 | 409,904 |
| publish QoS 1, messages/s | 160,675 | 110,971 | 119,472 | 149,492 |
| publish QoS 2, messages/s | 60,709 | 54,441 | 44,484 | 48,236 |
| receive QoS 1, messages/s | 65,634 |  | 54,760 | 64,291 |
| latency QoS 1, median, µs | 186 |  | 179 | 186 |
| latency QoS 1, 99th percentile, µs | 830 |  | 709 | 864 |

"One task" publishes with nobody in `recv`. Then each message is a write of its own. With a task in `recv`, which the documentation recommends, messages leave together.
