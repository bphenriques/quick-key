# Compositor

The core asks the compositor for three things, through `Compositor`, and nothing more:

- The outputs connected and the outputs on, each by connector name and by make, model and serial (what `brightness.panel` names).
- The keyboard layouts, the current one, and switching to one.
- The focused output, by connector name, which the menu opens on, and the pop-up unless its status concerns another (brightness, the panel's); when unknown, the first screen.

A backend per compositor answers them, under `services/compositor/`, picked at startup from the environment (`NIRI_SOCKET` today; another compositor would add its own, such as `HYPRLAND_INSTANCE_SIGNATURE`). Without one, the `Wayland` backend answers: the outputs Wayland knows, only those on and by connector name only, no keyboard layouts, and as the focused output the active window's, through the foreign-toplevel protocol (none active: the first screen). A backend ships once it is seen working ([seen working](https://github.com/bphenriques/quick-key/blob/main/ARCHITECTURE.md#rules-the-code-follows)): niri today.

What only one compositor has stays with its backend (`Niri`: workspaces, windows, every event), for plugins built on it; such a plugin names its compositor (the workspace map is niri's) and reaches its backend only while `Compositor.backend` names it (`"niri"`). What the compositor is told (keys, layer rules, outputs) lives in the Nix modules, never in the shell.


Each surface is a layer of its own namespace, for the compositor's layer rules (blur, a block on screen capture): `quick-key-menu`, a plugin's panel as `quick-key-<name>`, `quick-key-osd`, `quick-key-recording-indicator` and `quick-key-dictation-indicator`, `quick-key-minimap` and `quick-key-keep-awake`. The menu and a panel cover every screen while open, drawing only their cards, a click beside them dismissing them, so a rule over the whole surface (a shadow, blur without `ignorealpha`) acts on the screen. Closed, each stays a pixel on the overlay layer: one a window covers gets its frames late, and so opens late.

## Writing a backend

A backend is a singleton in `services/compositor/` with the members `Compositor` reads, and a line in its table: a name, the variable its compositor sets, and the singleton. The first whose variable is set is picked, else `Wayland`. What a compositor lacks reads as empty, never as a flag:

- `layouts`: the keyboard layouts' names, `[]` when it reports none.
- `layoutIndex`: the current one's index in `layouts`, `0` without any.
- `switchLayout(index)`: switches to the layout at `index` in `layouts`, doing nothing without any.
- `focusedOutput`: the connector name of the output with keyboard focus, `""` when unknown.
- `outputs(then)`: reads the outputs and calls `then(connected, enabled)`, `enabled` holding those on. Each is a flat list naming every output twice, by connector name (`eDP-1`) and by make, model and serial joined by spaces, `Unknown` for no serial (`BOE 0x095F Unknown`), as `brightness.panel` may name either. It runs at start, as the menu opens, and on `outputsMoved`.
- `outputsMoved`: a signal, sent when an output turns on or off.

Next: [niri](niri.md), what to add to niri's config.
