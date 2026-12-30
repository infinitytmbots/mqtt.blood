---
title: Testing
description: "Test Blood code that uses MQTT without a broker: mqtt.Fake passes messages on, records what was published and breaks connections."
nav_order: 6
---

# Test your app without a broker

`mqtt.Fake` is a small broker inside the test. Your code gets a real `Client`, and no network is used.

```rust
fn alarm(client: mqtt.Client) needs { mqtt.Io } fails { mqtt.Error } {
    let _ = client.subscribe("home/+/temperature", .AtLeastOnce)?
    let message = client.recv()?
    if (std.num.parse_f64(message.text() ?? "") ?? 0.0) > 30.0 { client.publish("home/alarm", message.topic, mqtt.PublishOptions { qos: .AtLeastOnce })? }
}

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

- `fake.publish(topic, payload)` sends a message as another client would. It waits until somebody subscribes.
- `fake.published()` has every message your code published.
- `fake.subscriptions()` has what it is subscribed to.
- `fake.refuse(filter, reason)` turns messages and subscriptions away.

## A broken connection

```rust
test "a lost connection goes unnoticed" {
    provide { std.sys.Host, tls.Disabled } {
        let fake = mqtt.Fake.new()?
        defer fake.close()
        let _ = fake.client().subscribe("home/#", .AtLeastOnce)?
        fake.disconnect()
        switch_lamp(fake.client(), true)?
        assert fake.subscriptions()[0].filter == "home/#" && fake.client().status().reconnects == 1
    }
}
```

`mqtt.Fake.with_config(config)` uses your own settings.

{: .note }
> The fake keeps no retained messages and no sessions. Keep a few tests against a real broker for those.
