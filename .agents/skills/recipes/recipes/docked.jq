# docs/src/menu.md's docked levels image: seven made-up tasks docked past a limit of five, their commands standing in with true.
.plugins.tasks = { file: "quick-key-docs-docked", done: "true", reopen: "true", add: "true" }
| .menu.input = { desc: "Run...", cmd: "true" }
| .menu.layout = ["input", { level: "t" }, "body", "bar"]
| .menu.keysHint = true
| .menu.entries += [{ key: "t", desc: "Tasks", list: "tasks", limit: 5 }]
