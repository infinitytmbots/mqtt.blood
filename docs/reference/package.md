---
title: Package
description: "Reference for mqtt in Blood: Io."
parent: Reference
nav_order: 7
---

<!-- Written by .github/scripts/api_docs.py. Change the comments in the code instead. -->

{% raw %}

# Package

<h2 id="io">Io</h2>

```rust
pub bundle Io = {
    std.sys.Net,
    tls.Tls,
    std.sys.Dns,
    std.sys.Poll,
    std.sys.Clock,
    std.sys.Random,
    std.sys.TlsRoots,
    std.sys.Fs,
}
```

Everything a client may use. Write `needs { mqtt.Io }` on functions that use one.

`std.sys.Host` provides all of it but `tls.Tls`. For that, add `tls.awslc.Sys, tls.awslc.Live`,
`tls.Unaudited`, or `tls.Disabled` if nothing uses TLS.

Connect, use and close a client inside the same `provide`. An encrypted connection only works
with the layer that opened it, and a second `provide` of `tls.awslc.Live` is another layer.

{% endraw %}
