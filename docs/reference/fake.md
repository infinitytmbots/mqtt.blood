---
title: Fake
description: "mqtt.Fake in Blood: a small broker inside the test."
parent: Reference
nav_order: 4
---

<!-- Written by .github/scripts/api_docs.py. Change the comments in the code instead. -->

{% raw %}

# Fake

<a id="fake"></a>

```rust
pub struct Fake {
    // private fields
}
```

A small broker inside the test. It needs no network and no other program.

Your code gets a real [`Client`](client.html#client), so acknowledgements, queues and reconnecting behave as they do
in production. The fake passes messages on to matching subscriptions, but doesn't keep retained
messages or sessions.

```rust
let fake = mqtt.Fake.new()?
defer fake.close()
fake.publish("home/kitchen/temperature", "31")
watch_temperature(fake.client())?
assert fake.published()[0].topic == "home/alarm"
```

<h2 id="fake-new">Fake.new</h2>

```rust
pub fn Fake.new() -> Fake needs { Io } fails { Error }
```

Starts a fake broker, with a client that is connected to it.

<h2 id="fake-with-config">Fake.with_config</h2>

```rust
pub fn Fake.with_config(config: Config) -> Fake needs { Io } fails { Error }
```

Like [`Fake.new`](fake.html#fake-new), with your own settings. Where they say to connect to is ignored.

<h2 id="fake-client">Fake.client</h2>

```rust
pub fn Fake.client(f: Fake) -> view Client from { f }
```

The client to hand to the code under test.

<h2 id="fake-publish">Fake.publish</h2>

```rust
pub fn Fake.publish(f: Fake, topic: str, payload: [u8], options: PublishOptions = PublishOptions {})
```

Publishes a message as another client would. It waits if nobody has subscribed to it yet.

<h2 id="fake-published">Fake.published</h2>

```rust
pub fn Fake.published(f: Fake) -> Vec<Message>
```

Every message the client published so far, oldest first.

<h2 id="fake-subscriptions">Fake.subscriptions</h2>

```rust
pub fn Fake.subscriptions(f: Fake) -> Vec<Subscription>
```

What the client is subscribed to now.

<h2 id="fake-refuse">Fake.refuse</h2>

```rust
pub fn Fake.refuse(f: Fake, filter: str, reason: ReasonCode)
```

Refuses messages to topics that match `filter`, and subscriptions to `filter`, from now on.
MQTT 3.1.1 can't refuse messages, so there it only does the second.

<h2 id="fake-disconnect">Fake.disconnect</h2>

```rust
pub fn Fake.disconnect(f: Fake)
```

Breaks the connection. The client comes back as it would in production.

<h2 id="fake-close">Fake.close</h2>

```rust
pub fn Fake.close(move f: Fake) needs { Io }
```

{% endraw %}
