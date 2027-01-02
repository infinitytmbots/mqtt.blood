---
title: Get started
description: "Install the MQTT client for the Blood programming language, connect to a broker, and publish and receive your first message."
nav_order: 1
permalink: /
---

# mqtt

An MQTT client for the [Blood](https://github.com/anomalyco/blood) programming language. It speaks MQTT 5.0 and 3.1.1 over TCP, TLS and WebSocket.

{: .warning }
> Not for production yet. Blood is early pre-alpha, and nobody has audited its TLS and cryptography, nor its bindings to AWS-LC.
> This version is built and tested with Blood 0.0.30, Mosquitto 2.1.4 and EMQX 6.2.4.

## Install

Start a broker to try things out:

```sh
docker run --rm -p 127.0.0.1:1883:1883 eclipse-mosquitto:2.1.4-alpine mosquitto -c /mosquitto-no-auth.conf
```

Put this in your `package.blood`, then run `blood pkg lock`. The `caps` and `grants` let the client use the network.

```rust
Package {
    name: "app"
    toolchain: "0.0.30"
    entry: "app.main"
    deps: [
        Dep {
            name: "mqtt"
            source: .Git { url: "https://github.com/infinitytmbots/mqtt.blood", tag: "v0.2.1" }
            caps: [.Clock, .Fs, .Net, .Random]
        }
        Dep { name: "tls", source: .Blood, caps: [.Fs] }
        Dep { name: "tls.awslc", source: .Blood, allow_ffi: true, caps: [.Fs, .Random] }
    ]
    grants: [Grant { source: .Blood, via: ["mqtt", "tls.io"], caps: [.Fs, .Net] }]
}
```

## First program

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

It prints `home/kitchen/temperature: 21.5`.

## Choose a TLS layer

Your app chooses who does TLS, even if it only uses `mqtt://`. The program above uses AWS-LC:

| Layers to provide | |
|---|---|
| `tls.awslc.Sys, tls.awslc.Live` | [AWS-LC](https://github.com/aws/aws-lc), Amazon's TLS library in C. Doesn't build for musl or Windows on ARM. |
| `tls.Unaudited` | Blood's own TLS. Leave out the dependency `tls.awslc`. |
| `tls.Disabled` | Refuses `mqtts://` and `wss://`. For tests, and apps that only use plain text. |

Put one `provide` around everything that uses the client, from connecting to closing. An encrypted connection only works with the layer that opened it, and a second `provide` of the same name is another layer. `close` can't say goodbye there, so the broker publishes the will.

## Three things to know

- Functions that use the client declare `needs { mqtt.Io }`.
- The network is served while a call waits. Keep one task in `recv`, and publish from others.
- A client must be closed. Forgetting is a compile error, and `defer client.close()` takes care of it.

## Where next

- [Connect](connect.html): URLs, TLS, logins, sessions, wills and reconnecting
- [Publish](publish.html): QoS, retained messages, many messages at once
- [Receive](receive.html): wildcards, shared subscriptions, acknowledging
- [Errors](errors.html)
- [Testing](testing.html): test your app without a broker
- [Security and limits](security-and-limits.html): read this before you deploy
- [Reference](reference/): every public function and type
