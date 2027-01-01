<div align="center">

# mqtt

**An MQTT client for Blood.**

[Documentation](https://mqtt.bloodpkgs.org/) · [Get started](#get-started) · [Examples](#examples) · [Settings](#settings) · [Speed](#speed) · [Security](#security) · [Limits](#limits) · [Changelog](CHANGELOG.md)

</div>

> [!WARNING]
> **Not for production yet.** Blood is early pre-alpha, and nobody has audited its TLS and cryptography, nor its bindings to AWS-LC.
> This version is built and tested with Blood 0.0.30, Mosquitto 2.1.4 and EMQX 6.2.4.

mqtt is a library for the [Blood](https://github.com/anomalyco/blood) programming language. It speaks MQTT 5.0 and 3.1.1 over TCP, TLS and WebSocket.

- **Delivers.** QoS 0, 1 and 2, both ways. Tested by losing each packet of a QoS 1 or 2 exchange together with the connection.
- **Comes back.** Reconnects automatically and restores subscriptions when the broker loses a session. Outstanding unsubscriptions take precedence.
- **Shares well.** Any number of tasks can publish and receive on one client.
- **Bounded.** Queues and packets have limits, and a full queue is an error you can see.
- **Easy to test.** [`mqtt.Fake`](#test-without-a-broker) is a small broker in memory, so your app's tests need no network.
- **Hard to leak.** Forgetting to close a client is a compile error.

## Get started

You need a broker. This starts one for trying things out:

```sh
docker run --rm -p 127.0.0.1:1883:1883 eclipse-mosquitto:2.1.4-alpine mosquitto -c /mosquitto-no-auth.conf
```

A client needs the network, so Blood asks you to allow that. Put this in your `package.blood`, then run `blood pkg lock`:

```rust
Package {
    name: "app"
    toolchain: "0.0.30"
    entry: "app.main"
    deps: [
        Dep {
            name: "mqtt"
            source: .Git { url: "https://github.com/infinitytmbots/mqtt.blood", tag: "v0.2.0" }
            caps: [.Clock, .Fs, .Net, .Random]
        }
        Dep { name: "tls", source: .Blood, caps: [.Fs] }
        Dep { name: "tls.awslc", source: .Blood, allow_ffi: true, caps: [.Fs, .Random] }
    ]
    grants: [Grant { source: .Blood, via: ["mqtt", "tls.io"], caps: [.Fs, .Net] }]
}
```

```rust
namespace app

pub fn main() fails { std.sys.IoError, mqtt.Error, std.Malformed } {
    provide { std.sys.Host, tls.awslc.Sys, tls.awslc.Live } {
        let client = mqtt.Client.connect("mqtt://localhost:1883")?
        defer client.close()
        let _ = client.subscribe("home/+/temperature", .AtLeastOnce)?
        client.publish("home/kitchen/temperature", "21.5", mqtt.PublishOptions { qos: .AtLeastOnce })?
        let message = client.recv()?
        std.sys.Stdio.write_out("${message.topic}: ${message.text()?}\n")?
    }
}
```

This prints `home/kitchen/temperature: 21.5`.

### Choose a TLS layer

Your app chooses who does TLS, even if it only uses `mqtt://`. The program above uses AWS-LC:

| Layers to provide | |
|---|---|
| `tls.awslc.Sys, tls.awslc.Live` | [AWS-LC](https://github.com/aws/aws-lc), Amazon's TLS library in C. Doesn't build for musl or Windows on ARM. |
| `tls.Unaudited` | Blood's own TLS. Leave out the dependency `tls.awslc`. |
| `tls.Disabled` | Refuses `mqtts://` and `wss://`. For tests, and apps that only use plain text. |

Put one `provide` around everything that uses the client, from connecting to closing. An encrypted connection only works with the layer that opened it, and a second `provide` of the same name is another layer. `close` can't say goodbye there, so the broker publishes the will.

## Examples

Functions that use the client declare `needs { mqtt.Io }`.

### Receive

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

`recv_timeout(ms)` stops waiting after a while. A message counts as acknowledged once `recv` returns it. To decide that yourself, set `manual_acks` and call `client.ack(message)?`.

### Publish

```rust
fn switch_lamp(client: mqtt.Client, on: bool) needs { mqtt.Io } fails { mqtt.Error } {
    client.publish("home/lamp", if on { "on" } else { "off" }, mqtt.PublishOptions { qos: .AtLeastOnce, retain: true })?
}
```

`publish` waits for a local write at QoS 0, PUBACK at QoS 1 and PUBCOMP at QoS 2. To send a batch, use `publish_via_queue` and call `flush` to wait for completion and check for errors. An interrupted QoS 0 write can fail the batch.

```rust
fn send_readings(client: mqtt.Client, readings: Vec<str>) needs { mqtt.Io } fails { mqtt.Error } {
    for reading in readings { client.publish_via_queue("readings", reading, mqtt.PublishOptions { qos: .AtLeastOnce })? }
    client.flush()?
}
```

### Do both at once

There is no hidden thread: the network is served while a call waits. So keep one task in `recv`, and publish from others.

```rust
fn relay(client: mqtt.Client, readings: Vec<str>) needs { mqtt.Io, std.tasks.Tasks } fails { mqtt.Error } {
    let _ = client.subscribe("commands", .AtLeastOnce)?
    let _ = all {
        send_readings(client, readings)?,
        obey(client)?,
    }
}
```

For an idle publisher, run `client.run()?` in a separate task to keep the connection alive. Cancel that task before closing the client. For subscriptions, keep draining `recv` so a full inbox cannot delay replies.

### Keep a session, and leave a will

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

The broker now keeps subscriptions and messages for an hour while the device is away. **QoS 2 needs this** to hold across a lost connection.

### Tell errors apart

```rust
fn pay(client: mqtt.Client, order: str) -> str needs { mqtt.Io } {
    match (try client.publish("orders/paid", order, mqtt.PublishOptions { qos: .ExactlyOnce })) {
        .Ok(_) => "sent",
        .Err(e) if e.is_outcome_unknown() => "unclear, check before you send it again",
        .Err(.Refused { reason: .NotAuthorized, .. }) => "this client may not publish orders",
        .Err(e) => "publish failed: $e",
    }
}
```

### Test without a broker

```rust
test "a hot room raises the alarm" {
    provide { std.sys.Host, tls.Disabled } {
        let fake = mqtt.Fake.new()?
        defer fake.close()
        fake.publish("home/kitchen/temperature", "31")
        alarm(fake.client())?
        assert fake.published()[0].topic == "home/alarm"
    }
}
```

`fake.disconnect()` breaks the connection, and `fake.refuse(filter, reason)` turns messages away.

## Settings

Change the fields of `mqtt.Config.from_url(url)?` and pass it to `mqtt.Client.connect_with`.

| Field | Default | |
|---|---|---|
| `version` | `.V5` | or `.V3_1_1` |
| `client_id` | random | a second client with the same id replaces the first |
| `username`, `password` | from the URL | |
| `clean_start`, `session_expiry_interval` | `true`, 0 s | keep a session on the broker |
| `keep_alive` | 60 s | |
| `will` | none | |
| `connect_timeout_ms`, `timeout_ms` | 10 s, 30 s | for connecting and for publish, subscription and flush calls |
| `reconnect`, `reconnect_min_ms`, `reconnect_max_ms` | `true`, 1 s, 60 s | the wait doubles each time, with some randomness |
| `send_queue` | 1,000 | messages waiting to be sent or acknowledged. Beyond it, publishing waits, and `try_publish` fails |
| `receive_maximum` | 1,000 | messages waiting for `recv` on either version. Reliable deliveries pause and excess QoS 0 is counted in `status().dropped` |
| `max_packet_size` | 1 MiB | the largest packet to accept |
| `topic_alias_maximum`, `auto_topic_alias` | 0, `false` | shorten repeated topics |
| `manual_acks` | `false` | |
| `tls_ca_file` | the system's | trust this PEM file instead |

`client.status()` tells whether it is connected, how often it reconnected, and why it last lost the connection.

## Speed

Compared with MQTT.js 5.18.1 on Node.js 24.22 and `rumqttc` 0.25.1, on one local Mosquitto 2.1.4 in Docker on an Apple M4 Pro. Median of nine rounds, 100-byte messages. More is better, except for latency.

| | mqtt.blood | MQTT.js | rumqttc |
|---|---:|---:|---:|
| publish QoS 0, messages/s | **1,091,293** | 332,201 | 409,904 |
| publish QoS 1, messages/s | **160,675** | 119,472 | 149,492 |
| publish QoS 2, messages/s | **60,709** | 44,484 | 48,236 |
| receive QoS 1, messages/s | **65,634** | 54,760 | 64,291 |
| latency QoS 1, median, µs | 186 | **179** | 186 |

These numbers need another task in `recv`, as in [Do both at once](#do-both-at-once). Without one, each message is a write of its own: 207,926 at QoS 0, 110,971 at QoS 1 and 54,441 at QoS 2. Other work was running on the computer and single runs vary a lot, so treat differences of 10% or so as a tie. [`bench/`](bench/README.md) has the programs.

## Security

- `mqtt://` and `ws://` are **plain text**. Everybody on the way can read the password and every message. Use `mqtts://` or `wss://` for anything but a local broker.
- With TLS, the broker's certificate and host name are always checked. There is no option to skip that, and no fallback to plain text.
- Printing a `Config` hides the login and the path, and errors never quote a URL. Printing a `Message` leaves out its payload.
- What the broker sends is untrusted: sizes, lengths, text and topics are checked before use, and the parsers are fuzzed. At most 1,024 user properties of a packet are kept.
- Received topics and payloads come from whoever may publish. Check them like any other input.
- The inbox holds up to `receive_maximum` messages across reconnects. Budget for `max_packet_size` bytes per packet plus decoded properties, transport buffers, in-flight work and messages held by the application. Tune both limits.

Please report vulnerabilities [privately](https://github.com/infinitytmbots/mqtt.blood/security/advisories/new).

## Limits

- **Unacknowledged messages live in memory.** If the process ends, they are gone. MQTT.js and Paho can keep them on disk, `rumqttc` can't.
- **A lost session.** If the broker forgot the session, QoS 1 messages are sent again and can arrive twice. If the session disappears before PUBCOMP, a QoS 2 publish fails with `is_outcome_unknown()` even after PUBREC. The default session expires on disconnect. Reconcile with the consumer before retrying.
- **TLS 1.3 only, without client certificates.** Blood's TLS has neither TLS 1.2 nor client certificates yet. AWS IoT Core, for example, usually wants a certificate.
- **No enhanced authentication** (MQTT 5's `AUTH` packet), no proxies, no Unix sockets.
- With MQTT 3.1.1, at most 100 messages are on their way at once, because the broker can't say how many it takes.
- **One task that publishes to a topic it also receives** can take 40 ms per QoS 1 message with Mosquitto's default settings, because the broker holds small packets back. Keep another task in `recv`, or set `set_tcp_nodelay true` in Mosquitto.
- Blood's blocking DNS lookup can extend a connection attempt beyond its deadline.
- Tested on macOS with the two brokers above. Linux runs in CI once this is published. Windows and other brokers are untested.

## Coming from MQTT.js or rumqttc

| MQTT.js | rumqttc | This library |
|---|---|---|
| `mqtt.connectAsync(url)` | `AsyncClient::new(options, cap)` | `mqtt.Client.connect(url)?` |
| `client.on("message", ..)` | `eventloop.poll().await` | `client.recv()?` for subscribers, `client.run()?` for idle publishers |
| `publishAsync(topic, payload, { qos })` | | `client.publish(topic, payload, options)?` |
| `publish(topic, payload)` | `client.publish(..)`, `client.try_publish(..)` | `client.publish_via_queue(topic, payload, options)?`, `client.try_publish(..)?` |
| `subscribeAsync(topic, { qos })` | `client.subscribe(topic, qos)` | `client.subscribe(topic, qos)?` |
| `clean`, `reconnectPeriod` | `set_clean_start`, your own loop | `clean_start`, `reconnect_min_ms` |
| | `set_manual_acks`, `client.ack(&publish)` | `manual_acks`, `client.ack(message)?` |

## Testing

Run `blood pkg lock` once, then `blood check`, `blood lint *.blood internal/*.blood` and `blood test`. With Docker, OpenSSL and Python, this tests real brokers:

```sh
bash .github/scripts/integration.sh mosquitto
bash .github/scripts/integration.sh emqx
```

They use ports 38883 to 38898 on 127.0.0.1, and stop the broker at the end.

## Issues and license

Bug reports and ideas are welcome in [issues](https://github.com/infinitytmbots/mqtt.blood/issues). This is an independent project, not made by the Blood team, OASIS or Eclipse.

mqtt is [MIT licensed](LICENSE), and operates solely on a non-profit basis. The license lets you use it for anything, also commercially.
