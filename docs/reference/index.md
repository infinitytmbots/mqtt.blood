---
title: Reference
description: "Every public function and type of mqtt for the Blood programming language."
nav_order: 90
has_children: true
has_toc: false
permalink: /reference/
---

<!-- Written by .github/scripts/api_docs.py. Change the comments in the code instead. -->

# Reference

Every public item of `mqtt`, from the comments in its code.

| Page | Items |
|---|---|
| [Client](client.html) | [`Client.connect`](client.html#client-connect), [`Client.connect_with`](client.html#client-connect-with), [`Client.run`](client.html#client-run), [`Client.publish`](client.html#client-publish), [`Client.publish_via_queue`](client.html#client-publish-via-queue), [`Client.try_publish`](client.html#client-try-publish), [`Client.flush`](client.html#client-flush), [`Client.subscribe`](client.html#client-subscribe), [`Client.subscribe_many`](client.html#client-subscribe-many), [`Client.unsubscribe`](client.html#client-unsubscribe), [`Client.recv`](client.html#client-recv), [`Client.recv_timeout`](client.html#client-recv-timeout), [`Client.ack`](client.html#client-ack), [`Client.status`](client.html#client-status), [`Client.close`](client.html#client-close), [`Client`](client.html#client), [`Status`](client.html#status) |
| [Config](config.html) | [`Config.from_url`](config.html#config-from-url), [`Config.validate`](config.html#config-validate), [`Transport`](config.html#transport), [`Config`](config.html#config) |
| [Error](error.html) | [`Error.is_outcome_unknown`](error.html#error-is-outcome-unknown), [`Error.reason`](error.html#error-reason), [`Error`](error.html#error) |
| [Fake](fake.html) | [`Fake.new`](fake.html#fake-new), [`Fake.with_config`](fake.html#fake-with-config), [`Fake.client`](fake.html#fake-client), [`Fake.publish`](fake.html#fake-publish), [`Fake.published`](fake.html#fake-published), [`Fake.subscriptions`](fake.html#fake-subscriptions), [`Fake.refuse`](fake.html#fake-refuse), [`Fake.disconnect`](fake.html#fake-disconnect), [`Fake.close`](fake.html#fake-close), [`Fake`](fake.html#fake) |
| [Message](message.html) | [`Message.text`](message.html#message-text), [`UserProperty`](message.html#userproperty), [`Properties`](message.html#properties), [`Message`](message.html#message), [`PublishOptions`](message.html#publishoptions), [`Will`](message.html#will), [`RetainHandling`](message.html#retainhandling), [`SubscribeOptions`](message.html#subscribeoptions), [`Subscription`](message.html#subscription), [`Version`](message.html#version), [`QoS.value`](message.html#qos-value), [`QoS.from_value`](message.html#qos-from-value), [`QoS`](message.html#qos) |
| [ReasonCode](reasoncode.html) | [`ReasonCode.from_value`](reasoncode.html#reasoncode-from-value), [`ReasonCode.value`](reasoncode.html#reasoncode-value), [`ReasonCode.is_error`](reasoncode.html#reasoncode-is-error), [`ReasonCode`](reasoncode.html#reasoncode) |
| [Package](package.html) | [`Io`](package.html#io) |
