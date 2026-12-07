# docs/src/recipes.md#an-external-monitors-brightness, ddcutil standing in with printf and true.
.plugins.monitor = { type: "command", read: "printf '{\"text\": \"70%%\"}\\n'" }
| .menu.entries += [{ key: ["Left", "Right"], desc: "Monitor brightness", icon: "󰃟", status: "monitor", keepOpen: true, cmd: ["true", "true"] }]
