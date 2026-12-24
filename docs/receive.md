---
title: Receive
description: "Subscribe to MQTT topics from Blood: wildcards, shared subscriptions, retained messages, manual acknowledgements and flow control."
nav_order: 4
---

# Receive

```rust
fn watch(client: mqtt.Client) needs { mqtt.Io } fails { mqtt.Error } {
    let _ = client.subscribe("home/+/temperature", .AtLeastOnce)?
    let _ = client.subscribe("home/door", .ExactlyOnce)?
    while true {
        let message = client.recv()?
        if mqtt.matches("home/+/temperature", message.topic) { client.publish("log/temperature", message.payload)? }
        if message.topic == "home/door" { client.publish("log/door", message.payload)? }
    }
}
```

- `+` stands for one level of a topic, and `#` for all that follow.
- `subscribe` returns the QoS the broker granted, which can be lower than you asked for.
- `mqtt.matches(filter, topic)` tells the messages of several subscriptions apart.
- `recv_timeout(ms)` returns `.None` if no message comes in time.

## Share the work

Clients that subscribe to `$share/name/filter` with the same name form a group, and each message goes to one of them. In a Blood string, write `$$` for `$`: `"$$share/workers/jobs/#"`.

## Acknowledge

A message counts as acknowledged once `recv` returns it. If your program stops before it is done with a message, the message is gone. Set `manual_acks` to acknowledge it yourself:

```rust
fn store_all(client: mqtt.Client, store: (str) -> bool) needs { mqtt.Io } fails { mqtt.Error } {
    // The client was made with `manual_acks: true`.
    while client.recv_timeout(1_000)? is .Some(message) {
        if store(message.text() ?? "") { client.ack(message)? }
    }
}
```

Workers can finish in any order. The client sends PUBACKs in QoS 1 arrival order and PUBRECs in QoS 2 arrival order. A failed handler that skips `ack` holds up later acknowledgements at that QoS. Retry the work or stop processing and recover with a [kept session](connect.html#sessions). Stale, repeated and foreign acknowledgements have no effect.

## When messages come too fast

`receive_maximum` says how many messages may wait for `recv`, 1,000 by default.

The limit applies on MQTT 3.1.1 and 5, even when earlier sessions still have buffered messages. A full inbox pauses reading at the next QoS 1 or 2 delivery. This can delay later replies on the same connection, so keep a receiver running. MQTT 5 also advertises the limit to the broker. Excess QoS 0 messages can be dropped and are counted in `client.status().dropped`.
