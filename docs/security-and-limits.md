---
title: Security and limits
description: "Security advice for the Blood MQTT client, and what it does not support yet: TLS 1.2, client certificates, messages on disk and more."
nav_order: 7
---

# Security and limits

{: .warning }
> Not for production yet. Blood is early pre-alpha, and nobody has audited its TLS and cryptography, nor its bindings to AWS-LC.

## Security

- `mqtt://` and `ws://` are **plain text**. Everybody on the way can read the password and every message. Use `mqtts://` or `wss://` for anything but a local broker.
- With TLS, the broker's certificate and host name are always checked. There is no option to skip that, and no fallback to plain text.
- Printing a `Config` hides the login and the path, and errors never quote a URL. Printing a `Message` leaves out its payload.
- What the broker sends is untrusted: sizes, lengths, text and topics are checked before use, and the parsers are fuzzed. At most 1,024 user properties of a packet are kept.
- Received topics and payloads come from whoever may publish. Check them like any other input.
- The inbox holds up to `receive_maximum` messages across reconnects. Budget for `max_packet_size` bytes per packet plus decoded properties, transport buffers, in-flight work and messages held by the application. Tune both limits.

Please report vulnerabilities [privately](https://github.com/infinitytmbots/mqtt.blood/security/advisories/new).

## Limits

- **Unacknowledged messages live in memory.** If the process ends, they are gone. MQTT.js and Paho can keep them on disk, `rumqttc` can't.
- **A lost session.** If the broker forgot the session, QoS 1 messages are sent again and can arrive twice. If the session disappears before PUBCOMP, a QoS 2 publish fails with `is_outcome_unknown()` even after PUBREC. The default session expires on disconnect. Reconcile with the consumer before retrying.
- **TLS 1.3 only, without client certificates.** Blood's TLS has neither TLS 1.2 nor client certificates yet. AWS IoT Core, for example, usually wants a certificate.
- **Very busy connections with `tls.awslc`.** It never renews the keys of a connection, and with AES-GCM, TLS 1.3 allows [about 24 million records](https://www.rfc-editor.org/rfc/rfc8446.html#section-5.5) per key. Open a new connection before you have sent that many. A record holds up to 16 KiB, so a small packet takes one and a message of 1 MiB takes 65. Acknowledgements and pings count, too. `tls.Unaudited` renews its keys by itself.
- **No enhanced authentication** (MQTT 5's `AUTH` packet), no proxies, no Unix sockets.
- With MQTT 3.1.1, at most 100 messages are on their way at once, because the broker can't say how many it takes.
- **One task that publishes to a topic it also receives** can take 40 ms per QoS 1 message with Mosquitto's default settings, because the broker holds small packets back. Keep another task in `recv`, or set `set_tcp_nodelay true` in Mosquitto.
- Blood's blocking DNS lookup can extend a connection attempt beyond its deadline.
- Tested on macOS with the two brokers above. Linux runs in CI once this is published. Windows and other brokers are untested.
