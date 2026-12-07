# docs/src/recipes.md#in-the-bar, dunst standing in as paused (a watch that ends drops its state), its toggle with true.
.plugins.dunst = { watch: "echo true; exec sleep 60", activate: "true" }
| .menu.bar.right = ["dunst"] + .menu.bar.right
