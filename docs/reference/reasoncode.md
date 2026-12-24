---
title: ReasonCode
description: "mqtt.ReasonCode in Blood: why a broker accepted or refused something, with the names of the MQTT 5 specification."
parent: Reference
nav_order: 6
---

<!-- Written by .github/scripts/api_docs.py. Change the comments in the code instead. -->

{% raw %}

# ReasonCode

<a id="reasoncode"></a>

```rust
@derive(Copy, Eq)
pub enum ReasonCode {
    Success,
    GrantedQos1,
    GrantedQos2,
    DisconnectWithWill,
    NoMatchingSubscribers,
    NoSubscriptionExisted,
    ContinueAuthentication,
    ReAuthenticate,
    UnspecifiedError,
    MalformedPacket,
    ProtocolError,
    ImplementationSpecificError,
    UnsupportedProtocolVersion,
    ClientIdentifierNotValid,
    BadUserNameOrPassword,
    NotAuthorized,
    ServerUnavailable,
    ServerBusy,
    Banned,
    ServerShuttingDown,
    BadAuthenticationMethod,
    KeepAliveTimeout,
    SessionTakenOver,
    TopicFilterInvalid,
    TopicNameInvalid,
    PacketIdentifierInUse,
    PacketIdentifierNotFound,
    ReceiveMaximumExceeded,
    TopicAliasInvalid,
    PacketTooLarge,
    MessageRateTooHigh,
    QuotaExceeded,
    AdministrativeAction,
    PayloadFormatInvalid,
    RetainNotSupported,
    QosNotSupported,
    UseAnotherServer,
    ServerMoved,
    SharedSubscriptionsNotSupported,
    ConnectionRateExceeded,
    MaximumConnectTime,
    SubscriptionIdentifiersNotSupported,
    WildcardSubscriptionsNotSupported,
    /// A code the specification doesn't define.
    Other(u8),
}
```

Why a broker accepted or refused something, with the names of the MQTT 5 specification.

MQTT 3.1.1 has fewer codes. They are translated to the closest one here.

<h2 id="reasoncode-from-value">ReasonCode.from_value</h2>

```rust
pub fn ReasonCode.from_value(value: u8) -> ReasonCode
```

The code for a byte from the network.

<h2 id="reasoncode-value">ReasonCode.value</h2>

```rust
pub fn ReasonCode.value(r: ReasonCode) -> u8
```

The number the specification gives it, such as 0x87 for `NotAuthorized`.

<h2 id="reasoncode-is-error">ReasonCode.is_error</h2>

```rust
pub fn ReasonCode.is_error(r: ReasonCode) -> bool
```

True for 0x80 and up, which the specification keeps for failures.

{% endraw %}
