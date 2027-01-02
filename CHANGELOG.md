# Changelog

Versions follow [Semantic Versioning](https://semver.org). Before 1.0, a minor version may contain breaking changes.

## 0.2.1

- Updated to Blood 0.0.30, where `std.sys.Poller` is move-only.

## 0.2.0

For Blood 0.0.28. Apps now choose who does TLS, because Blood 0.0.27 leaves that to them. This breaks code written for 0.1.2, which doesn't compile with Blood 0.0.26 or later.

- **`mqtt.Io` includes `tls.Tls`.** Add TLS layers where you provide `std.sys.Host`:

  ```rust
  provide { std.sys.Host, tls.awslc.Sys, tls.awslc.Live } { .. }
  ```

  Connect, use and close a client inside the same `provide`, or the broker publishes its will.
- In `package.blood`, set `toolchain: "0.0.28"`, add the dependencies `tls` and `tls.awslc`, remove the grant for `["mqtt", "tls"]`, and give the other grant a `source`. [Get started](README.md#get-started) has all of it.
- `mqtts://` and `wss://` now also work with [AWS-LC](https://github.com/aws/aws-lc), through Blood's `tls.awslc`. Blood's own TLS is `tls.Unaudited`.
- With `tls.Disabled`, encrypted connections fail with an `Error.Tls` that says why.

## 0.1.2

- Updated to Blood 0.0.25 and its TLS packages.
- Fixed lost messages on MQTT 3.1.1: with a full inbox and nobody in `recv`, the client took a missing ping answer for a dead broker and reconnected.
- Settings validation now checks the host and path without joining or copying them.

## 0.1.1

For Blood 0.0.23. Nothing in the library changed.

## 0.1.0

First release, for Blood 0.0.21.

- MQTT 5.0 and 3.1.1 over TCP, TLS and WebSocket, with QoS 0, 1 and 2, wills, retained messages, sessions, shared subscriptions, properties and topic aliases.
- Shared clients with automatic reconnects, ordered subscription recovery and `Client.run()` for idle publishers.
- Lost QoS 2 sessions before PUBCOMP report unknown outcomes. Queued QoS 0 writes participate in `flush()`.
- Bounded receive queues on both versions, ordered manual acknowledgements and receipts tied to individual deliveries.
- Negotiated packet limits cover topic aliases, subscription changes and retransmissions.
- `Fake`, a broker in memory for tests.
