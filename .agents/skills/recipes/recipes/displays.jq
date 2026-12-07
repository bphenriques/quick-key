# docs/src/recipes.md#pick-one-of-a-few, display-layout standing in with echo and true.
.plugins.displays = {
  type: "command",
  read: "echo extend",
  select: "true",
  items: [
    { id: "laptop", label: "Laptop only", icon: "󰌢" },
    { id: "external", label: "External only", icon: "󰍹" },
    { id: "extend", label: "Extend", icon: "󰎃" }
  ]
}
| .menu.entries += [{ key: "d", desc: "Display", icon: "󰍹", status: "displays", list: "displays" }]
