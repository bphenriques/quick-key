# docs/src/recipes.md#a-bar-as-islands, over the weather and uptime recipes with made-up readings.
.plugins.uptime = {
  type: "command",
  read: "echo 25200 | awk '{ printf \"up %dd %dh\\n\", $1 / 86400, $1 % 86400 / 3600 }'",
  icon: "󰘚"
}
| .plugins.weather = { type: "command", read: "echo +17°C", icon: "󰖕" }
| .menu.bar.center = ["weather", "uptime"]
| .menu.splitBar = true
