# docs/src/recipes.md#niris-windows, its glyphs filled in.
.plugins.niriWindows = {
  type: "command",
  read: "{ niri msg --json workspaces; niri msg --json windows; } | jq -sc '\n  (.[0] | map({key: (.id | tostring), value: .}) | from_entries) as $ws\n  | {items: .[1] | map(. + {ws: $ws[.workspace_id | tostring]})\n    | sort_by(.ws.output, .ws.idx, .layout.pos_in_scrolling_layout)\n    | map({id: (.id | tostring), label: (.title // .app_id), icon: \"󰖯\", detail: \"\\(.ws.name // .ws.idx) on \\(.ws.output)\", closes: true,\n        actions: [{key: \"c\", desc: \"Close\", icon: \"󰅖\"}, {key: \"m\", desc: \"To the next monitor\", icon: \"󰍹\", closes: true}]})}' ",
  select: "niri msg action focus-window --id",
  run: "act() { case \"$2\" in c) niri msg action close-window --id \"$1\" ;; m) niri msg action focus-window --id \"$1\" && niri msg action move-window-to-monitor-next ;; esac; }; act"
}
| .menu.entries += [{ key: "w", desc: "Windows", icon: "󰖲", list: "niriWindows" }]
