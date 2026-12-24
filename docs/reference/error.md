---
title: Error
description: "mqtt.Error in Blood: every failure in this package."
parent: Reference
nav_order: 3
---

<!-- Written by .github/scripts/api_docs.py. Change the comments in the code instead. -->

{% raw %}

# Error

<a id="error"></a>

```rust
@derive(Eq)
pub enum Error {
    /// The URL or a setting is wrong. The text never quotes the URL.
    Config(str),
    /// An argument that MQTT doesn't allow, such as a topic with a wildcard in it.
    Argument(str),
    /// The connection couldn't be opened, or broke. `sent` is true if the packet may have reached
    /// the broker.
    Network { address: str, reason: str, sent: bool },
    /// TLS refused the broker, or the broker refused TLS.
    Tls { address: str, reason: str },
    /// Time ran out. `sent` is true if the packet may have reached the broker.
    Timeout { doing: str, sent: bool },
    /// The broker refused the connection.
    ConnectionRefused { reason: ReasonCode, message: str },
    /// The broker refused a publish, subscribe or unsubscribe.
    Refused { reason: ReasonCode, message: str },
    /// The broker ended the connection and said why.
    Disconnected { reason: ReasonCode, message: str },
    /// The broker sent something that isn't valid MQTT.
    Protocol(str),
    /// The packet is larger than the broker accepts.
    PacketTooLarge { size: u64, max: u64 },
    /// The publish queue or the subscription request queue is full.
    QueueFull,
    /// The task was cancelled while it waited.
    Cancelled,
}
```

Every failure in this package.

<h2 id="error-is-outcome-unknown">Error.is_outcome_unknown</h2>

```rust
pub fn Error.is_outcome_unknown(e: Error) -> bool
```

True if a message may have arrived although publishing it failed. Check before you repeat one
that must not arrive twice.

<h2 id="error-reason">Error.reason</h2>

```rust
pub fn Error.reason(e: Error) -> Option<ReasonCode>
```

The broker's reason code, if it gave one.

{% endraw %}
