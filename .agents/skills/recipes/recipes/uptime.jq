# docs/src/recipes.md#text-of-your-own-in-the-bar, its glyph filled in, a made-up uptime in place of /proc/uptime's.
.plugins.uptime = {
  type: "command",
  read: "echo 25200 | awk '{ printf \"up %dd %dh\\n\", $1 / 86400, $1 % 86400 / 3600 }'",
  icon: "󰘚"
}
| .menu.bar.center = ["uptime"]
