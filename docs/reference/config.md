---
title: Config
description: "mqtt.Config in Blood: everything a Client can be told."
parent: Reference
nav_order: 2
---

<!-- Written by .github/scripts/api_docs.py. Change the comments in the code instead. -->

{% raw %}

# Config

<a id="config"></a>

```rust
pub struct Config {
    /// A host name, or an IPv4 or IPv6 address without brackets.
    pub host: str,
    pub port: u16 = 1883,
    pub transport: Transport = .Tcp,
    /// The path and query of the WebSocket's URL.
    pub path: str = "/",
    pub version: Version = .V5,
    /// Names this client to the broker. A second client with the same id throws the first one out.
    /// Empty makes up a random one.
    pub client_id: str = "",
    pub username: Option<str> = .None,
    pub password: Option<Vec<u8>> = .None,
    /// Forget what the broker kept from an earlier run: subscriptions, and messages that arrived in
    /// the meantime.
    pub clean_start: bool = true,
    /// Seconds the broker keeps the session after the connection ends. `0xffff_ffff` is forever.
    /// MQTT 5 only: with 3.1.1, `clean_start: false` keeps it.
    pub session_expiry_interval: u32 = 0,
    /// Seconds without traffic after which the client pings the broker. 0 turns that off. The
    /// broker can overrule it.
    pub keep_alive: u16 = 60,
    pub will: Option<Will> = .None,
    /// Sent to the broker when connecting.
    pub user_properties: Vec<UserProperty> = [],
    /// Deadline for connecting, including TLS and login. Blocking DNS can overrun it.
    pub connect_timeout_ms: u64 = 10_000,
    /// Limit for each `publish`, `subscribe`, `unsubscribe` and `flush`. 0 means none.
    pub timeout_ms: u64 = 30_000,
    /// Connect again when the connection breaks.
    pub reconnect: bool = true,
    /// The first wait before connecting again. It doubles each time, with some randomness, up to
    /// `reconnect_max_ms`.
    pub reconnect_min_ms: u64 = 1_000,
    pub reconnect_max_ms: u64 = 60_000,
    /// Messages that may wait to be sent or acknowledged.
    pub send_queue: u64 = 1_000,
    /// Inbox capacity across sessions on both versions. Reliable deliveries pause when full.
    /// MQTT 5 also advertises this to the broker. Status.dropped counts excess QoS 0.
    pub receive_maximum: u16 = 1_000,
    /// The largest packet to accept from the broker, in bytes.
    pub max_packet_size: u32 = 1_048_576,
    /// How many topics the broker may shorten to a number. MQTT 5 only.
    pub topic_alias_maximum: u16 = 0,
    /// Shorten topics to numbers when publishing, as far as the broker allows. MQTT 5 only.
    pub auto_topic_alias: bool = false,
    /// Leave acknowledging messages to you: see Client.ack.
    pub manual_acks: bool = false,
    /// PEM file with the certificate authorities to trust instead of the system's.
    pub tls_ca_file: str = "",
}
```

Everything a [`Client`](client.html#client) can be told. Every field but `host` has a default.

<h2 id="config-from-url">Config.from_url</h2>

```rust
pub fn Config.from_url(url: str) -> Config from {} fails { Error }
```

Reads `mqtt://`, `mqtts://`, `ws://` or `wss://`, then `user:password@` if there is a login, and
`host:port`. Special characters in the login must be percent-encoded.

URLs hold passwords, and a typo can put one anywhere, so errors never quote the URL.

<h2 id="config-validate">Config.validate</h2>

```rust
pub fn Config.validate(c: Config) fails { Error }
```

Fails if the settings can't work together. Connecting does this first.

<h2 id="transport">Transport</h2>

```rust
@derive(Copy, Eq, Show)
pub enum Transport {
    /// `mqtt://`. Everything, passwords included, travels as plain text.
    Tcp,
    /// `mqtts://`.
    Tls,
    /// `ws://`. Plain text, like `Tcp`.
    WebSocket,
    /// `wss://`.
    WebSocketTls,
}
```

How to reach the broker.

{% endraw %}
