# docs/src/recipes.md#an-external-monitors-brightness, ddcutil standing in with printf and true.
.plugins.monitor = { type: "command", read: "printf '{\"text\": \"70%%\", \"percentage\": 70}\\n'" }
| .popups.show = ["sink", "source", "brightness", "keyboardLayout", "keepAwake", "monitor"]
| .menu.entries += [{ key: "d", desc: "Monitor", icon: "󰍹", status: "monitor", submenu: [
    { key: ["Left", "Right"], desc: "Brightness", icon: "󰃟", status: "monitor", keepOpen: true, cmd: ["true", "true"] }
  ] }]
