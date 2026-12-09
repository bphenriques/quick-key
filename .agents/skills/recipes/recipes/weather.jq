# docs/src/recipes.md#the-weather, its glyphs filled in, a made-up reading in place of wttr.in's.
.plugins.weather = {
  type: "command",
  read: "echo 'm +17°C' | jq -Rc 'split(\" \") | {value: .[0], text: .[1]}'",
  icon: "󰖐",
  show: { "o": { icon: "󰖙" }, "m": { icon: "󰖕" }, "/": { icon: "󰖗" }, "//": { icon: "󰖖" }, ".": { icon: "󰖖" }, "*": { icon: "󰖘" } }
}
| .menu.bar.center = ["weather"]
