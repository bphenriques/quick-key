# docs/src/recipes.md#run-a-command, in place of the base's own Lock, its command standing in with true.
.menu.entries |= map(select(.key != "l")) + [{ key: "l", desc: "Lock", icon: "󰌾", cmd: "true" }]
