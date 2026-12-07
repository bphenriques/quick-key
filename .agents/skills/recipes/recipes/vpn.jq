# docs/src/recipes.md#a-vpn, tailscale standing in with echo and true.
.plugins.vpn = {
  type: "command",
  read: "echo up",
  show: { up: { glyph: "󰖂", text: "connected", active: true }, down: { glyph: "󰦞", text: "off" } },
  activate: "true"
}
| .menu.bar.right = ["vpn"] + .menu.bar.right
