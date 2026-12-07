# docs/src/recipes.md#the-weather, its glyphs filled in.
.plugins.weather = {
  type: "command",
  read: "curl -sf 'https://wttr.in/Lisbon?format=%x+%t' | jq -Rc 'split(\" \") | {value: .[0], text: .[1]}'",
  icon: "󰖐",
  show: { "o": { icon: "󰖙" }, "m": { icon: "󰖕" }, "/": { icon: "󰖗" }, "//": { icon: "󰖖" }, ".": { icon: "󰖖" }, "*": { icon: "󰖘" } }
}
| .menu.bar.center = ["weather"]
