# docs/src/recipes.md#failed-systemd-units, made-up units through the recipe's jq in place of systemctl's, select and run standing in with true.
.plugins.failedUnits = {
  type: "command",
  read: "printf '%s' '[{\"unit\": \"mail-sync.service\", \"description\": \"Sync mail\"}, {\"unit\": \"photo-backup.service\", \"description\": \"Back up photos\"}]' | jq -c '{items: map({id: .unit, desc: .unit, icon: \"󰒓\", detail: .description, actions: [{key: \"j\", desc: \"Journal\", icon: \"󰈙\", closes: true}]}), empty: \"No failed units\"} + if length > 0 then {value: \"failed\", text: \"\\(length) failed\"} else {} end'",
  show: { failed: { icon: "󰀨", class: "critical" } },
  select: "true",
  run: "true"
}
| .menu.entries += [{ key: "f", desc: "Failed units", icon: "󰀨", list: "failedUnits" }]
| .menu.bar.right = ["failedUnits"] + .menu.bar.right
