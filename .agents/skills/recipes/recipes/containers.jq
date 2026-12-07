# docs/src/recipes.md#items-that-come-and-go, made-up containers in place of podman's, select standing in with true.
.plugins.containers = {
  type: "command",
  read: "printf '%s\\n' '{\"items\": [{\"id\": \"postgres\", \"label\": \"postgres\", \"icon\": \"󰆧\", \"detail\": \"Up 3 hours\"}, {\"id\": \"redis\", \"label\": \"redis\", \"icon\": \"󰆧\", \"detail\": \"Up 3 hours\"}, {\"id\": \"web\", \"label\": \"web\", \"icon\": \"󰆧\", \"detail\": \"Exited (1) 5 minutes ago\"}]}'",
  select: "true"
}
| .menu.entries += [{ key: "c", desc: "Containers", icon: "󰡨", list: "containers" }]
