# docs/src/recipes.md#a-value-beside-a-label, its command standing in with true.
.plugins.load = { type: "command", read: "printf '{\"detail\": \"%s\"}' \"$(cut -d' ' -f1 /proc/loadavg)\"" }
| .menu.entries += [{ key: "p", desc: "Processes...", icon: "󰓅", status: "load", cmd: "true" }]
