# Protected test mini-loader

The protected test entry point is `miniloader_protected_test.lua`. It requires an active Paporotnic access key and downloads the published Hub version from the Paporotnic server.

Run it in your supported executor:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/paporotnicsir/PaporotnicHub/refs/heads/main/miniloader_protected_test.lua"))()
```

This build is awaiting verification in the owner's real executor. The associated server publication is `0.4.2-protected-test`.

## Build tools

Based on Prometheus by Elias Oelschner, https://github.com/prometheus-lua/Prometheus

The build uses Prometheus 0.3.1 and darklua 0.19.0. Licenses and attribution requirements are available in the respective projects:

- https://github.com/prometheus-lua/Prometheus/blob/v0.3.1/LICENSE
- https://github.com/seaofvoices/darklua/blob/v0.19.0/LICENSE.txt
