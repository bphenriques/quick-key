# docs/src/recipes.md#a-night-light, in place of the base's; it reads as active, its command standing in with true.
.plugins.nightLight = { type: "command", read: "echo active", show: { active: { active: true } } }
| .menu.entries |= map(select(.key != "n")) + [{ key: "N", desc: "Night light", icon: "󰖔", activeWhen: "nightLight", keepOpen: true, cmd: "true" }]
