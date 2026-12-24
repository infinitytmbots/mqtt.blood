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
    std.sys.Dns,
    std.sys.Poll,
    std.sys.Clock,
    std.sys.Random,
    std.sys.TlsRoots,
    std.sys.Fs,
}
```

Everything a client may use. Write `needs { mqtt.Io }` on functions that use one.

`std.sys.Host` provides all of it.

{% endraw %}
