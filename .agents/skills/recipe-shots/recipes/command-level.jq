# docs/src/recipes.md#a-level-of-commands, in place of the base's Screenshot, its commands standing in with true.
.menu.entries |= map(select(.key != "s")) + [{ key: "s", desc: "Screenshot", icon: "󰹑", submenu: [
  { key: "s", desc: "Screen", icon: "󰍹", cmd: "true" },
  { key: "r", desc: "Region...", icon: "󰒉", cmd: "true" }
] }]
