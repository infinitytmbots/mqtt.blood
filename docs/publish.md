---
title: Publish
description: "Publish MQTT messages from Blood: QoS 0, 1 and 2, retained messages, properties, request and response, and many messages at once."
nav_order: 3
---

# Publish

```rust
fn switch_lamp(client: mqtt.Client, on: bool) needs { mqtt.Io } fails { mqtt.Error } {
    client.publish("home/lamp", if on { "on" } else { "off" }, mqtt.PublishOptions { qos: .AtLeastOnce, retain: true })?
}
```

`retain` asks the broker to keep the message for everybody who subscribes later. An empty payload removes it.

| QoS | `publish` returns when | After a lost connection |
|---|---|---|
| `.AtMostOnce` | the message is written | it may be lost |
| `.AtLeastOnce` | the broker acknowledged it | it is sent again, and can arrive twice |
| `.ExactlyOnce` | the broker sent PUBCOMP | resumes with a [kept session](connect.html#sessions), otherwise the [outcome is unknown](errors.html#did-it-arrive) |

## Many messages

`publish_via_queue` waits for space. `flush` waits for earlier publishes to finish at their respective QoS and reports the first pending failure once. An interrupted QoS 0 write counts as a failure. A successful local write gives no guarantee of delivery to the broker. Use `publish` for a result per message.

```rust
fn send_readings(client: mqtt.Client, readings: Vec<str>) needs { mqtt.Io } fails { mqtt.Error } {
    for reading in readings { client.publish_via_queue("readings", reading, mqtt.PublishOptions { qos: .AtLeastOnce })? }
    client.flush()?
}
```

`send_queue` limits how many messages wait. `try_publish` never waits: it fails with `QueueFull` if there is no space.

MQTT 5 brokers can limit the entire outgoing packet. The client checks PUBLISH, SUBSCRIBE and UNSUBSCRIBE against the negotiated limit, including after reconnecting. If adding a topic alias would exceed the limit, it sends the plain topic.

## Next to a receiving task

Tasks can share a client. While one waits in `recv`, it also sends what the others publish, many messages at a time.

```rust
fn relay(client: mqtt.Client, readings: Vec<str>) needs { mqtt.Io, std.tasks.Tasks } fails { mqtt.Error } {
    let _ = client.subscribe("commands", .AtLeastOnce)?
    let _ = all {
        send_readings(client, readings)?,
        obey(client)?,
    }
}
```

## Properties

MQTT 5 can carry more than a payload: its type, how long it stays valid, and where to send an answer.

```rust
fn answer(client: mqtt.Client, request: mqtt.Message) needs { mqtt.Io } fails { mqtt.Error } {
    let .Some(topic) = request.properties.response_topic else { return }
    let properties = mqtt.Properties { correlation_data: request.properties.correlation_data.clone(), content_type: .Some("text/plain") }
    client.publish(topic, "done", mqtt.PublishOptions { qos: .AtLeastOnce, properties })?
}
```

Time that a message with `message_expiry_interval` spends waiting in the client counts too. If it expires there, it fails with `Timeout`.
