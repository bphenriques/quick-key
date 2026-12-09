# docs/src/recipes.md#pending-updates, its file named apart and written by the steps in place of the timer, the upgrade standing in with true.
.plugins.updates = {
  type: "command",
  file: "quick-key-recipe-updates",
  show: { pending: { icon: "󰚰" } },
  activate: "true"
}
| .menu.bar.right = [{ key: "u", desc: "Updates", status: "updates" }] + .menu.bar.right
