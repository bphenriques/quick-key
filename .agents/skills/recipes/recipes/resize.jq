# docs/src/recipes.md#resize-mode, its commands standing in with true.
.menu.entries += [{ key: "d", desc: "Desktop", icon: "󰍹", submenu: [
  { key: "r", desc: "Resize", icon: "󰩨", layout: ["bar"], submenu: [
    { key: ["Left", "Right"], desc: "Width", icon: "󰤼", cmd: ["true", "true"] },
    { key: ["Down", "Up"], desc: "Height", icon: "󰤻", cmd: ["true", "true"] },
    { key: "f", desc: "Maximize", icon: "󰊓", cmd: "true", closes: false },
    { key: "=", desc: "Reset height", icon: "󰑓", cmd: "true", closes: false }
  ] }
] }]
