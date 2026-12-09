# docs/src/recipes.md#a-value-beside-a-label, df standing in with a made-up share and ncdu with true.
.plugins.disk = { type: "command", read: "printf '{\"detail\": \"%s\"}' 42%" }
| .menu.entries += [{ key: "d", desc: "Disk usage...", icon: "󰋊", status: "disk", cmd: "true" }]
