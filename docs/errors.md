---
title: Errors
description: "What each mqtt.Error means in Blood, how to tell whether a message arrived, and which errors end the client."
nav_order: 5
---

# Errors

Everything fails with `mqtt.Error`. Printing one gives a sentence for people.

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

| Error | What it means |
|---|---|
| `Config`, `Argument` | Something in your code or URL needs fixing. Nothing was sent. |
| `Network`, `Timeout` | The connection failed or time ran out. If `sent` is true, the message may have arrived. |
| `Tls` | The broker's certificate was refused. |
| `ConnectionRefused` | The broker refused the client. `e.reason()` says why. |
| `Refused` | The broker refused a message or subscription, or doesn't support what it asks for. |
| `Disconnected` | The broker ended the connection and said why. |
| `PacketTooLarge` | A packet exceeds the broker's limit, including its headers and properties. |
| `QueueFull` | `try_publish` has no space, or the packet IDs reserved for subscription changes are in use. |
| `Protocol` | The broker sent something that isn't valid. |
| `Cancelled` | The task was cancelled while it waited. |

## Did it arrive?

Check `is_outcome_unknown()` before retrying. A QoS 2 message can be delivered before or after PUBREL, depending on the broker. If the session disappears after PUBREC but before PUBCOMP, the client reports an unknown outcome and does not publish the message again. Check a stable order ID against the consumer's records.

A timeout with `sent: true` can leave a publish in progress. Retrying it can produce duplicates. Cancellation alone also gives no delivery guarantee.

## Lost connections

With `reconnect` on, recoverable operations continue on the next connection, subject to their deadline. An interrupted QoS 0 write or the loss of an in-progress QoS 2 session can still fail. `client.status().last_error` tells what happened.
