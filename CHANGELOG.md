# Changelog

Versions follow [Semantic Versioning](https://semver.org). Before 1.0, a minor version may contain breaking changes.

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
