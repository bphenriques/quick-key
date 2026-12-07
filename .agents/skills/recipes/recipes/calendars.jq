# docs/src/recipes.md#show-and-hide-calendars, over the preview's events, which name three calendars.
.menu.bar.left = [{
  key: "c", desc: "Calendar", status: "clock", view: "calendar", submenu: [{
    key: "l", desc: "Calendars...", icon: "󰃭", view: "calendar", layout: [{ level: "l" }, "body", "bar"],
    submenu: [{ key: "l", desc: "Calendars", list: "calendars", width: 320 }]
  }]
}]
