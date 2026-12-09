---
name: recipes
description: Write or change a docs recipe of quick-key (docs/src/recipes.md) and take its image in the preview for docs/src/images. Use when adding or editing a recipe, or when a visible change makes a recipe's image stale.
---

# Recipes

A recipe is a short config for a common shape, written for `programs.quick-key.settings`, each to adapt.

## Writing one

Each takes one shape, under the group it belongs to (The menu, Status and toggles, The bar, The look):

1. A `###` heading named after what it makes: "A night light", not "Toggle wlsunset".
2. One line on what you get.
3. Its image (below).
4. The config, a `nix` block, `<glyph>` standing for a Nerd Font glyph.
5. `**Needs:**` the tools it runs, which go in `extraPackages`, when it runs any.
6. At most one sentence of notes.

The page's "Where next?" line stays last.

The config keeps to DESIGN.md as the shell does:

- Every row carries an icon: an entry's `icon`, and on each item a plugin lists, in its settings or its state line's `items`.
- A command is named in the config; a plugin named after a tool may name it.
- Nothing polls: a source is read as the menu opens (`read`) or follows an event stream or file (`watch`, `file`); a command that changes it asks for a read once done (`qs -c quick-key ipc call <plugin> refresh`).
- It passes `tests/recipes.nix` as pasted, which puts each `nix` block over the starter through the shell's check (`nix flake check -L`).

## Its image

The image proves it runs. Each recipe is a fixture pair in `.agents/skills/recipes/recipes/`: `<name>.jq`, its settings over `scripts/base.jq` (the starter without audio devices, network, Bluetooth or battery, English dates, the preview's events), and `<name>.sh`, the steps that drive the preview (`ipc`, `key`, `shot <image>`, see `packages/preview/script.sh`). The preview runs on its own session bus, so no tray app or player of the user's shows.

1. Write the fixture: the recipe's settings as JSON, each `<glyph>` a real Nerd Font glyph. Fixture data only: a command of the real system stands in as `true`, or `echo`/`printf` of made-up output, never a reading of the network or the machine (weather, uptime). `shot.sh` starts the shell's clock at Sunday 8 November 2026, 10:00 (`PREVIEW_TIME`), amid the preview's events; date a fixture from that day.
2. Take it from the repo's root; the nested niri opens as a window and only draws while it is visible, so keep its workspace on screen:
   ```bash
   bash .agents/skills/recipes/scripts/shot.sh <name>...
   ```
   Each `shot` lands in `docs/src/images/<image>.png`, cropped to what differs from the empty output. Any warning the shell logs (a setting the check rejects) is printed.
3. Look at each image: nothing personal shows, and the recipe's part is there. Reference it from the recipe: `![What it shows](images/<image>.png)`. A recipe this machine cannot show truthfully (power profiles without their daemon) goes without one rather than faked.

`nix run .#recipe-shots` (`scripts/all.sh`) retakes them all, before a release or after a visible change: every fixture through `shot.sh`, then each image compared with the committed one (5% fuzz), restored when the same, named when changed or new. It exits 1 on any warning the shell logs. With the clock pinned and the data made up, a changed image is a real change.

The steps run commands for real: never press a session action, change volume or brightness, and undo what a recipe starts (`focus.sh` stops its timer and removes its file). Never write outside the preview's folder (`$work`); it copies your config folder's entries, so writing there stays in the preview (`matugen.sh`). Stop a process by a pattern anchored to its command's start (`pkill -f '^[^ ]*sh -c for m'`, as sh runs by its full path), as a loose one matches the shell that runs the script.
