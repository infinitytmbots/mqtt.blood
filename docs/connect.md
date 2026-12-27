---
title: Connect
description: "Connect Blood to an MQTT broker: URLs, TLS, WebSocket, logins, sessions, wills, keep-alive and automatic reconnecting."
nav_order: 2
---

# Connect

`mqtt.Client.connect(url)` takes a URL. It fails if the broker can't be reached or refuses the login.

| URL | Default port | |
|---|---|---|
| `mqtt://` | 1883 | plain text |
| `mqtts://` | 8883 | TLS |
| `ws://` | 80 | WebSocket, plain text. The path is often `/mqtt` |
| `wss://` | 443 | WebSocket with TLS |

A login goes in front of the host: `mqtts://user:password@broker.example.com`. Write special characters percent-encoded, such as `%40` for `@`. All other settings are fields of [`Config`](reference/config.html):

```rust
fn connect_device(url: str, id: str) -> mqtt.Client needs { mqtt.Io } fails { mqtt.Error } {
    let config = mqtt.Config.from_url(url)?
    config.client_id = id.clone()
    config.clean_start = false
    config.session_expiry_interval = 3_600
    config.will = .Some(mqtt.Will { topic: "status/$id", payload: std.bytes.of_str("offline"), qos: .AtLeastOnce, retain: true })
    let client = mqtt.Client.connect_with(config)?
    errdefer client.close()
    client.publish("status/$id", "online", mqtt.PublishOptions { qos: .AtLeastOnce, retain: true })?
    client
}
```

## Sessions

By default, a broker forgets a client when its connection ends. This example asks it to keep the session for an hour, so that messages for the device wait until it is back.

- Use a fixed `client_id`: the broker finds the session by it.
- `clean_start: false` picks up a session that is there.
- With MQTT 3.1.1 there is no `session_expiry_interval`, and `clean_start: false` keeps the session for as long as the broker likes.

{: .note }
> QoS 2 promises to deliver a message exactly once. Across a lost connection, that only works with a session.

## Reconnecting

The client reconnects automatically. When the session is lost it restores active subscriptions, respecting pending changes such as an unsubscribe. It retries QoS 1 and reports an unknown outcome for unfinished QoS 2 publishes. It waits a second first, then twice as long after each failure, up to a minute. `reconnect: false` turns this off, and then every call fails with the reason.

It doesn't come back if that would fail the same way or do harm:

- The broker refuses the login or the client id.
- Another client connected with the same `client_id`. Two clients would otherwise keep throwing each other out. Only MQTT 5 brokers tell.

## Keep-alive

Calls drive network progress. Keep one task in `recv` for subscriptions. A publisher that can sit idle can use `client.run()?` in a separate task for keep-alive and reconnects. Cancel the task before closing the client. If no call serves the connection, the broker can disconnect an idle client and publish its will.

While a [full inbox](receive.html#when-messages-come-too-fast) pauses reading, pings still go out, but a silent broker is only noticed once reading goes on or a write fails.
