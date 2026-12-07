# docs/src/recipes.md#state-a-script-writes, its file named apart so a real backup's is never touched.
.plugins.backup = {
  type: "command",
  file: "quick-key-recipe-backup",
  show: { running: { text: "Backing up", phase: "working" }, failed: { text: "Backup failed", phase: "error" } }
}
| .menu.bar.right = ["backup"] + .menu.bar.right
