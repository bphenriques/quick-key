# docs/src/recipes.md#clipboard-history, a made-up history in place of cliphist's, select and run standing in with true.
.plugins.clipboard = {
  type: "command",
  read: "printf '%s\\n' '{\"items\": [{\"id\": \"1\", \"label\": \"https://example.org/release-notes\", \"icon\": \"󰅍\", \"actions\": [{\"key\": \"d\", \"desc\": \"Delete\", \"icon\": \"󰆴\"}]}, {\"id\": \"2\", \"label\": \"git commit --amend --no-edit\", \"icon\": \"󰅍\", \"actions\": [{\"key\": \"d\", \"desc\": \"Delete\", \"icon\": \"󰆴\"}]}, {\"id\": \"3\", \"label\": \"Meeting moved to 15:00, room 2\", \"icon\": \"󰅍\", \"actions\": [{\"key\": \"d\", \"desc\": \"Delete\", \"icon\": \"󰆴\"}]}, {\"id\": \"4\", \"label\": \"nix flake check -L\", \"icon\": \"󰅍\", \"actions\": [{\"key\": \"d\", \"desc\": \"Delete\", \"icon\": \"󰆴\"}]}]}'",
  select: "true",
  run: "true"
}
| .menu.entries += [{ key: "v", desc: "Clipboard", icon: "󰅇", list: "clipboard" }]
