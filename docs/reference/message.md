---
title: Message
description: "mqtt.Message in Blood: a message from the broker."
parent: Reference
nav_order: 5
---

<!-- Written by .github/scripts/api_docs.py. Change the comments in the code instead. -->

{% raw %}

# Message

<a id="message"></a>

```rust
@derive(Eq)
pub struct Message {
    pub topic: str,
    pub payload: Vec<u8>,
    pub qos: QoS = .AtMostOnce,
    /// The broker had kept this message, and sends it because you subscribed.
    pub retain: bool = false,
    /// The broker sent it before, but can't tell if it arrived.
    pub duplicate: bool = false,
    pub properties: Properties = Properties {},
    /// Names this delivery, for Client.ack. 0 if there is nothing to acknowledge.
    pub delivery: u64 = 0,
}
```

A message from the broker.

<h2 id="message-text">Message.text</h2>

```rust
pub fn Message.text(m: Message) -> str fails { std.Malformed }
```

The payload as text.

<h2 id="userproperty">UserProperty</h2>

```rust
@derive(Eq, Show)
pub struct UserProperty {
    pub name: str,
    pub value: str,
}
```

A name and a value of your own, carried along with a message. Names may repeat.

<h2 id="properties">Properties</h2>

```rust
@derive(Eq, Show)
pub struct Properties {
    /// The payload is UTF-8 text.
    pub payload_format_indicator: bool = false,
    /// Seconds after which the broker drops the message if it couldn't deliver it.
    pub message_expiry_interval: Option<u32> = .None,
    /// What the payload is, such as `application/json`.
    pub content_type: Option<str> = .None,
    /// Where to send an answer.
    pub response_topic: Option<str> = .None,
    /// Lets the sender of a request recognise the answer.
    pub correlation_data: Option<Vec<u8>> = .None,
    pub user_properties: Vec<UserProperty> = [],
    /// The identifiers of the subscriptions that matched. Only on messages you receive.
    pub subscription_identifiers: Vec<u32> = [],
}
```

What MQTT 5 can say about a message, with the specification's names.

Leave it empty with MQTT 3.1.1, which can't carry any of it.

<h2 id="publishoptions">PublishOptions</h2>

```rust
@derive(Eq, Show)
pub struct PublishOptions {
    pub qos: QoS = .AtMostOnce,
    /// Ask the broker to keep the message, and give it to everybody who subscribes later. An empty
    /// payload removes the one it kept.
    pub retain: bool = false,
    pub properties: Properties = Properties {},
}
```

Options for publishing.

<h2 id="will">Will</h2>

```rust
@derive(Eq)
pub struct Will {
    pub topic: str,
    pub payload: Vec<u8>,
    pub qos: QoS = .AtMostOnce,
    pub retain: bool = false,
    pub properties: Properties = Properties {},
    /// Seconds to wait before publishing it, in case the client comes back. MQTT 5 only.
    pub delay_interval: u32 = 0,
}
```

A message the broker publishes for you when the connection ends without a goodbye.

<h2 id="retainhandling">RetainHandling</h2>

```rust
@derive(Copy, Eq, Show)
pub enum RetainHandling {
    /// All that match.
    SendOnSubscribe,
    /// All that match, unless the subscription existed already.
    SendOnNewSubscribe,
    DoNotSend,
}
```

Which kept messages a new subscription brings.

<h2 id="subscribeoptions">SubscribeOptions</h2>

```rust
@derive(Copy, Eq, Show)
pub struct SubscribeOptions {
    /// Leave out messages this client published itself.
    pub no_local: bool = false,
    /// Keep the `retain` flag as the publisher set it.
    pub retain_as_published: bool = false,
    pub retain_handling: RetainHandling = .SendOnSubscribe,
    /// A number the broker puts on every message this subscription matches.
    pub subscription_identifier: Option<u32> = .None,
}
```

Options for subscribing that only MQTT 5 has.

<h2 id="subscription">Subscription</h2>

```rust
@derive(Eq, Show)
pub struct Subscription {
    /// A topic, or a pattern with `+` for one level and `#` for the rest.
    pub filter: str,
    pub qos: QoS = .AtMostOnce,
    pub options: SubscribeOptions = SubscribeOptions {},
}
```

One subscription.

<h2 id="version">Version</h2>

```rust
@derive(Copy, Eq, Show)
pub enum Version { V3_1_1, V5 }
```

The version of the protocol to speak.

<h2 id="qos-value">QoS.value</h2>

```rust
pub fn QoS.value(q: QoS) -> u8
```

<h2 id="qos-from-value">QoS.from_value</h2>

```rust
pub fn QoS.from_value(value: u8) -> Option<QoS>
```

`.None` for 3 and up, which don't exist.

<h2 id="qos">QoS</h2>

```rust
@derive(Copy, Eq, Ord, Show)
pub enum QoS {
    /// 0: sent once, and lost if the connection breaks.
    AtMostOnce,
    /// 1: repeated until acknowledged, so it can arrive twice.
    AtLeastOnce,
    /// 2: arrives once, for two round trips.
    ExactlyOnce,
}
```

How hard client and broker try to deliver a message.

{% endraw %}
