# Security

## Report a vulnerability

[Report it privately on GitHub](https://github.com/infinitytmbots/mqtt.blood/security/advisories/new). Please don't open an issue or a pull request for it, because everyone can read those.

Tell us the version of mqtt and of Blood, what someone could do with it, and the smallest code or input that shows it. Leave out real passwords and data.

## Which versions get fixes

The newest release. Fixes come as a new version, and [the changelog](CHANGELOG.md) says what was wrong.

## What counts

For example:

- a password ends up in a log, an error or a request to someone else
- a connection with `mqtts://` or `wss://` goes on without encryption, or with a certificate that isn't valid
- something that the broker or a message sends can crash the program, or make it use far more memory than the limits allow

Something in Blood itself goes to [the Blood team](https://github.com/anomalyco/blood). If you aren't sure, report it here.

## What you should know

Nobody has audited Blood's TLS and cryptography yet, nor its bindings to AWS-LC, so don't use this in production. [Security and limits](docs/security-and-limits.md) says what the client checks and what it leaves to you.
