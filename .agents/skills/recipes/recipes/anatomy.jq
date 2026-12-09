# docs/src/menu.md's opening image: an input, tasks pinned on their island, the body and the bar; made-up tasks, their commands standing in with true.
.plugins.tasks = { file: "quick-key-docs-anatomy", done: "true", reopen: "true", add: "true" }
| .menu.input = { desc: "Run...", cmd: "true" }
| .menu.layout = ["input", { level: "t" }, "body", "bar"]
| .menu.keysHint = true
| .menu.entries += [{ key: "t", desc: "Tasks", list: "tasks" }]
