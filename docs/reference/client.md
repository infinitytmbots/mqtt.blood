---
title: Client
description: "mqtt.Client in Blood: a connection to a broker, which comes back by itself when it breaks."
parent: Reference
nav_order: 1
---

<!-- Written by .github/scripts/api_docs.py. Change the comments in the code instead. -->

{% raw %}

# Client

<a id="client"></a>

```rust
pub struct Client {
    // private fields
}
```

A connection to a broker, which comes back by itself when it breaks.

Make one and share it: tasks can use the same client at the same time. Close it when done.

```rust
let client = mqtt.Client.connect("mqtt://localhost")?
defer client.close()
client.subscribe("home/+/temperature", .AtLeastOnce)?
while true {
    let message = client.recv()?
    handle(message.topic, message.text()?)
}
```

There is no hidden thread. The network is served while a call waits, for all tasks at once, so
some task should be in [`Client.recv`](client.html#client-recv) most of the time. A client that nobody calls for longer
than `keep_alive` loses its connection, and opens a new one at the next call.

<h2 id="client-connect">Client.connect</h2>

```rust
pub fn Client.connect(url: str) -> Client needs { Io } fails { Error }
```

Connects with a URL such as `mqtt://localhost:1883`. See [`Client.connect_with`](client.html#client-connect-with).

<h2 id="client-connect-with">Client.connect_with</h2>

```rust
pub fn Client.connect_with(config: Config) -> Client needs { Io } fails { Error }
```

Connects, and checks that the broker accepts the client. Fails if the first attempt does.
Later on, lost connections are replaced unless `reconnect` is off.

<h2 id="client-run">Client.run</h2>

```rust
pub fn Client.run(c: Client) needs { Io } fails { Error }
```

Keeps the connection alive and handles reconnects without taking messages. Useful in a
separate task for a publisher that can sit idle. Cancel that task before closing the client.
For a subscriber, keep calling [`Client.recv`](client.html#client-recv) to drain the bounded inbox.

<h2 id="client-publish">Client.publish</h2>

```rust
pub fn Client.publish(c: Client, topic: str, payload: [u8], options: PublishOptions = PublishOptions {}) needs { Io } fails { Error }
```

Waits for a local write for QoS 0, PUBACK for QoS 1 or PUBCOMP for QoS 2.
`payload` can be text or bytes.

A lost session before PUBCOMP leaves a QoS 2 publish with an unknown outcome, even after
PUBREC. Check [`Error.is_outcome_unknown`](error.html#error-is-outcome-unknown) before retrying.

```rust
client.publish("home/lamp", "on")?
client.publish("home/lamp", "on", mqtt.PublishOptions { qos: .AtLeastOnce, retain: true })?
```

<h2 id="client-publish-via-queue">Client.publish_via_queue</h2>

```rust
pub fn Client.publish_via_queue(c: Client, topic: str, payload: [u8], options: PublishOptions = PublishOptions {}) needs { Io } fails { Error }
```

Queues a message, and waits only if `send_queue` messages are waiting already.

Call [`Client.flush`](client.html#client-flush) to wait for completion and check for failures.

```rust
for reading in readings { client.publish_via_queue("readings", reading, options)? }
client.flush()?
```

<h2 id="client-try-publish">Client.try_publish</h2>

```rust
pub fn Client.try_publish(c: Client, topic: str, payload: [u8], options: PublishOptions = PublishOptions {}) needs { Io } fails { Error }
```

Like [`Client.publish_via_queue`](client.html#client-publish-via-queue), but fails with `Error.QueueFull` instead of waiting.

<h2 id="client-flush">Client.flush</h2>

```rust
pub fn Client.flush(c: Client) needs { Io } fails { Error }
```

Waits for earlier messages to finish with the same guarantees as [`Client.publish`](client.html#client-publish).
Reports the first pending queue failure once, including an interrupted QoS 0 write.

<h2 id="client-subscribe">Client.subscribe</h2>

```rust
pub fn Client.subscribe(c: Client, filter: str, qos: QoS, options: SubscribeOptions = SubscribeOptions {}) -> QoS needs { Io } fails { Error }
```

Subscribes to a topic, or a pattern with `+` for one level and `#` for the rest. Returns the
QoS the broker granted, which can be lower than `qos`.

The subscription comes back by itself after a lost connection. `$share/name/filter` shares
the messages between all clients that use the same name.

<h2 id="client-subscribe-many">Client.subscribe_many</h2>

```rust
pub fn Client.subscribe_many(c: Client, subscriptions: Vec<Subscription>) -> Vec<Result<QoS, ReasonCode>> needs { Io } fails { Error }
```

Subscribes to several filters in one request. The result has, for each, the QoS the broker
granted or why it refused.

<h2 id="client-unsubscribe">Client.unsubscribe</h2>

```rust
pub fn Client.unsubscribe(c: Client, filter: str) needs { Io } fails { Error }
```

Ends a subscription. `filter` must be the same text that was subscribed to.

<h2 id="client-recv">Client.recv</h2>

```rust
pub fn Client.recv(c: Client) -> Message needs { Io } fails { Error }
```

The next message, waiting for it as long as it takes.

It counts as acknowledged from here on, unless `manual_acks` is set. Several tasks can wait,
and each message goes to one of them.

<h2 id="client-recv-timeout">Client.recv_timeout</h2>

```rust
pub fn Client.recv_timeout(c: Client, timeout_ms: u64) -> Option<Message> needs { Io } fails { Error }
```

The next message, or `.None` if none comes within `timeout_ms`. 0 only looks.

<h2 id="client-ack">Client.ack</h2>

```rust
pub fn Client.ack(c: Client, message: Message) needs { Io } fails { Error }
```

Acknowledges a message, if `manual_acks` is set. Until then the broker keeps it, and sends it
again to the next connection of the session. Workers can finish in any order. Each QoS sends
acknowledgements in arrival order, so an unfinished message holds up later ones.

Ignores QoS 0, stale receipts and receipts from other clients.

<h2 id="client-status">Client.status</h2>

```rust
pub fn Client.status(c: Client) -> Status
```

<h2 id="client-close">Client.close</h2>

```rust
pub fn Client.close(move c: Client) needs { Io }
```

Says goodbye to the broker and closes the connection. The broker doesn't publish the will.

Messages that weren't acknowledged are given up: call [`Client.flush`](client.html#client-flush) first if they matter.

With TLS, close it inside the `provide` that it connected in. Anywhere else the goodbye can't be
encrypted, so the connection just ends and the broker publishes the will. See [`Io`](package.html#io).

<h2 id="status">Status</h2>

```rust
@derive(Eq, Show)
pub struct Status {
    pub connected: bool,
    /// How often a connection was lost and replaced.
    pub reconnects: u64,
    /// Messages that wait to be sent or acknowledged.
    pub unacknowledged: u64,
    /// QoS 0 messages dropped because nobody received them in time.
    pub dropped: u64,
    /// Why the last connection, or attempt at one, ended.
    pub last_error: Option<Error>,
}
```

How the client is doing.

{% endraw %}
