# Plugins

A plugin adds a status, a list or a surface. List it by name under `plugins`, with its settings beside it. Nothing loads unlisted, and one that fails to load is logged and left out. Every setting is in the [reference](options.md#plugin-settings).

## Without QML

Most plugins need no QML: `type = "command"`, under any name the shell does not take itself (a built-in status, list or state, `menu`, `drafts`, `spacer`). A source gives a value, and `show` says how each value looks.

```nix
plugins.doNotDisturb = {
  type = "command";
  watch = "dnd-status --follow";             # prints true or false on every change
  activate = "dnd-toggle";                   # a click on it in a bar
  show = {
    "true"  = { icon = "󰂛"; class = "critical"; active = true; };
    "false" = { icon = "󰂚"; };
  };
};
```

For a fixed set of choices, `items` lists them, for an entry whose `list` is the plugin's name. The source's value names the one in use. `select` runs with the chosen `id`, and `run` with an item's `id` and the key of an action from its menu ([Pick one of a few](recipes.md#pick-one-of-a-few)). [Recipes](recipes.md#status-and-toggles) has more of both shapes.

## Sources

A plugin's state comes from one source:

- `watch`: a command that runs for as long as it lasts, each line the new state. It must flush each line (`stdbuf -oL`, `--line-buffered`), and is restarted when it exits.
- `file`: a file holding the state, read on every change. Replace it whole, by a rename: writes in place a moment apart can be missed.
- `read`: a command whose last line is the state, run as the menu opens and once `activate` ends. `qs -c quick-key ipc call <name> refresh` runs it now.

## The state line

A line is a plain value (`true`, `45`, `/walls/sunset.jpg`) or a JSON object. An empty line clears the state. A line that starts as an object and is not one is logged and skipped. The shell ignores fields it does not know, and a plugin may read its own (`recording`'s `since`).

An object's fields, each optional:

- `value`: what `show` and `items` look up. A plain line is its value, and `alt`, as Waybar names it, stands in while `value` is unset.
- `icon`, `text`, `detail`, `active`, `class`: the look, over what `show` gives the value. A class is `warning`, `critical`, `primary` or `dim`; a list takes the first of those it holds.
- `tooltip`: its status's hover text, in place of the shell's. Plain text, its line breaks kept.
- `percentage`: 0 to 100, drawn as a meter beside its value on a row and in its pop-up.
- `phase`: its work, as Rex's [Program Status Protocol](https://www.superlogical.com/rex/docs/build/program-status) names it: `idle`, `working` (its icon spins), `blocked` (on you, in warning), `done` (lit, a result not seen yet) or `error` (in alert). Another word is `idle`. A `watch` that ends takes `working` and `blocked` with it.
- `enabled`: the ids of `items` that can be picked. Unset, all.
- `items`: items that change, when the settings list none ([below](#an-items-fields)).
- `empty`: why `items` is empty, shown in its place (`No devices paired`). Without it, `No items`.

### An item's fields

Each item is `{ id, desc, icon, glyphs, detail, swatch, dot, active, enabled, done, hidden, busy, sent, class, verb, closes, actions }`:

- `done` dims it, struck through. It can still be picked.
- `hidden` leaves the rows. Filtering (`/`) finds it.
- `class` (`warning`) marks one that needs attention, with `glyphs` before its detail so colour is not all that says so.
- `busy` shows a spinner for its icon while it is being made.
- `sent` marks one not yet listed (a task being added), above the digits on none, taking a row of the list's limit.
- `swatch`, a colour that is data (a task's list, `#ff8c00`), is a dot at the end of its row.
- `dot`, a colour that names the item (a calendar's), is a dot between its icon and label, close to both.
- `verb` names what choosing it does, on `RET` in the legend (`tick`), and `closes` hides the menu first.
- `actions`, `[{ key, desc, icon, closes }]`, are its menu (`M-` and its digit, `M-RET` while filtering). Each runs `run` with the item's id and the action's key.

## Coming from Waybar

A Waybar custom module is a command plugin: its script's output works as the state line.

| Waybar | quick-key |
|---|---|
| `exec` with `interval` | `read`, run as the menu opens; `watch` or `file` to show a change at once |
| `exec` printing a line per change | `watch` |
| `format-<state>`, `format-icons` | `show`, keyed by the line's `value` or `alt` |
| `states` thresholds | the script sets `class` |
| `tooltip`, `tooltip-format` | the line's `tooltip` |
| `percentage` | the meter |
| `on-click` | `activate`, or the entry's `cmd` or `action` |
| `on-click-right` | an item's menu (`actions`), which a right click opens |
| `on-scroll-up`, `on-scroll-down` | a pair (`key = [ "Left" "Right" ]`), which the wheel steps |
| `signal` | `qs -c quick-key ipc call <name> refresh` |
| `hide-empty-text` | an empty line clears the state, and a status with nothing to show leaves the bar |

`format-alt`, a click switching the format, has no equivalent on purpose: a label holds still. Pango markup in the text shows as written, as quick-key renders none.

## A pop-up for a command

The pop-up shows a change of state, never a command's run, so a command reports its own failure (`notify-send`). For a confirmation, give a plugin the state the command changes and list it in `popups.show`. Each change of its text then pops up, from the menu or a binding (`menu press "s"`).

```nix
plugins.screenshot = {
  type = "command";
  read = ''printf '{"text": "%s"}' "$(ls -t ~/Pictures/Screenshots | head -n 1)"'';
  icon = "󰹑";
};
popups.show = [ "sink" "source" "brightness" "keyboardLayout" "keepAwake" "screenshot" ];
menu.entries = [
  { key = "s"; desc = "Screenshot"; icon = "󰹑";
    cmd = ''grim ~/Pictures/Screenshots/"$(date +%F-%H%M%S)".png && qs -c quick-key ipc call screenshot refresh || notify-send "Screenshot failed"''; }
];
```

The newest file is the state, so a failed screenshot changes nothing. `popups.show` replaces the default list, so it names the built-ins again.

## Shipped

List one by name to use it: `plugins.dunst = { };`.

- **`dunst`:** dunst's do-not-disturb: a bell, struck and lit while paused, a click pausing or resuming it. Needs `dunstctl` and `dbus-monitor` (with Nix, dunst in `extraPackages`).
- **`mako`:** the same for mako, through a mode named `do-not-disturb` that your mako config hides notifications in (`[mode=do-not-disturb]` with `invisible=1`). Needs `makoctl` and `dbus-monitor`.
- **`recording`:** a pill on every screen while recording, and the elapsed time as a status. Its source gives `{"active": true, "since": <epoch seconds>}` while recording.
- **`tasks`:** tasks to tick off, from a tasks file (see [Tasks](tasks.md)).
- **`niriMinimap`:** niri's workspaces on a bar, a line tall, one width: the active one's columns in view and one each side, the focused one lit, the next one's edge fading out where more lie, between faint strips for those above and below, after a dot a workspace (at most five, the active one lit, an end dot fainter where more lie). Its tip names the workspace and column. On the bar: `{ desc = "Workspaces"; status = "niriMinimap"; }`.
- **`colorScheme`:** light or dark, as GNOME's `color-scheme` setting says, which GTK and the desktop portal pass on to apps. A moon, lit, while dark, else a sun; a click switches it. Needs `gsettings` (with Nix, glib in `extraPackages`).

In the bar, on `C-d`:

```nix
plugins.colorScheme = { };
menu.bar.right = [ { key = "d"; desc = "Dark style"; status = "colorScheme"; } ];
```

## Writing one in QML

A plugin that needs behaviour (a timer, a surface, a protocol) is a folder, found in `$XDG_CONFIG_HOME/quick-key/plugins/` and then among the shipped ones. `type` names it, by default the plugin's own name, or gives a path to its file.

- `<Name>.qml`, rooted at `Plugin`: its state and actions. It never draws.
- `Settings.qml`, rooted at `PluginSettings`: every setting it takes, with its default and a one-line comment, which is its entry in the reference. The configuration build reads it, so it stays declarative.
- One file per view it draws, listed in `views` (`["RecordingPill.qml"]`). Each is given the plugin as `plugin` and only reads it.
- A type of its own it uses by name, listed in a `qmldir` beside it (`Piece 1.0 Piece.qml`), since the shipped folders resolve no type without one.

`import qs` brings `Plugin`, `PluginSettings` and `Config`, `qs.ui` the kit and `qs.services` the services. The smallest to start from is [`plugins/dunst/`](https://github.com/bphenriques/quick-key/tree/main/packages/quick-key/plugins/dunst), all of it settings.

### What a plugin gets

- `name`, `settings` (its part of the config), and `state` (the state line, with `show` and `items` applied).
- Commands, each named by a setting. [The check](configuration.md#checking-a-config) fails a command setting that ends in `;`, `&` or `|`.
  - `exec(setting, ...args)` runs one, its arguments as `$1`, `$2` after its text.
  - `call(setting, args, then)` runs one and always answers `then(code, output)` once done (127 when unset). One that exits non-zero is logged with its last line on stderr.
  - `commandLine(setting, ...args)` builds one for a `Process`.
- The theme (`Config.theme`), the menu's settings (`Config.menu`) and the [kit](https://github.com/bphenriques/quick-key/blob/main/KIT.md).
- `Plugins.get(name)`, a loaded plugin by name, else null.
- The services: `Audio`, `Network`, `Bluez`, `Power`, `Brightness`, `Music`, `Tray`, `Compositor`, and `Niri` for niri's own events, read only while `Compositor.backend === "niri"`.
- `Panels`, the stack of surfaces: `top` is the one showing, `open(owner)` shows a plugin's panel on top, `back()` closes it to show what it covered, and `close()` hides them all.
- `Kept`, what is kept by key over a reload or a restart: `set(key, value)` writes one, and a `KeptValue { key }` binds to its `value`.

### What a plugin gives

As a status:

- `icon`, `text`, `detail`, `glyphs` (before the detail, in its colour), `active` and `tone`, shown wherever its name is a `status`, and `fields` by name for an entry's `format`.
- `tooltip`: its status's hover text, by default its state's.
- `barView`: a file in its folder drawn on a bar in place of its status, given the plugin as `plugin`: a line tall, in the kit's tones, with no text but its `tooltip`.
- `fieldTones`: a colour per field, kept when a `format` shows it (`{ updated: "warning" }` on an old sync).
- `meter`: 0 to 1, below 0 for none. By default its state's `percentage` over 100.
- `error`: why its source or its last action failed, by default its state's `error`, shown in alert beside the keys of a level listing it.
- `activate()` for a click on it in a bar, and `refresh()`, called as the menu opens.
- `shortcut`, its compositor key.
- `words`: what only it says (its empty list, its failures), beside the shared `Words`.

As a list:

- `items`, `select(id)` and `run(id, key)` (an action from an item's menu) for an entry whose `list` is its name. An item may bring a `meter` (0 to 1).
- `empty`: why its list is empty, by default its state's.
- `pruned`: a count to bump as the user's own action takes items out of its list (a ticked task leaving), so a docked one shrinks to what is left. Items changing alone hold its height.
- `actions`: actions by name, as the built-in ones (`{ icon, detail, available, run }`), which an entry of a level listing it names in its `action` (the tasks' `sort`). On and off are a toggle that lights, named states `choices` ([below](#choices)), and one taking text has `prompt` ([below](#prompt)).

### Choices

An action with named states takes `choices`, `[{ id, desc, icon, active, brief }]` as items are, and `choose(id)` in place of `run`.

- Its key opens them as [choices](menu.md#actions), the one marked `active` in use. A digit runs `choose` and closes them.
- An optional `preview(id)` shows the choice the cursor lands on, so the level beneath shows it before a pick. As they close without a pick, it is called with `null` to put back the one in use; on a pick, with `null` before `choose`. A key path only calls `choose`.
- They show nine at most; the log warns once of the rest.
- Its entry's label takes an ellipsis unless it cycles, and dims while there are none.
- A choice's optional `brief` names what the action's `detail` returns while that choice is in use, when that is not its `desc` lowercased.

With `cycle: true` its key steps to the one after the one in use instead, as the built-in `powerProfile` does. An entry's `cycle` overrides either way.

```qml
readonly property var sorts: ({ due: "By due date", priority: "By priority" })
actions: ({
  sort: {
    icon: () => root.settings.sortIcons[root.sort],
    detail: () => root.sorts[root.sort].toLowerCase(),
    available: () => true,
    choices: () => Object.keys(root.sorts).map(id => ({ id, desc: root.sorts[id], active: id === root.sort })),
    choose: id => Kept.set(root.name + ".sort", id)
  }
})
```

With `multiple: true` its choices are toggles, each `active` while on, a checkbox and its `dot` on each row. A digit runs `choose` and they stay open. They never preview, and `cycle` does not apply.

### Prompt

An action that takes text has `prompt(typed)` and `send(text)` in place of `run`, the twin of one with choices (the tasks' `add`).

- Its key opens the menu's [input](menu.md#input) for it, with an input's keys and draft.
- `prompt` returns `{ desc, glyphs, swatch, given }` for what is typed: the placeholder, icons and a colour on the input's right, and text given back (a failed add), which fills the empty input selected until cleared.
- `send` returning `false` keeps the text in the input.
- It dims where the layout shows no input.

```qml
add: {
  icon: () => "",
  available: () => true,
  prompt: typed => ({ desc: "Title, ! first for high", glyphs: typed.startsWith("!") ? [Glyphs.priorities.high] : [] }),
  send: text => root.add(text)
}
```

### Over IPC

Every plugin answers `<name> activate`, `<name> refresh` and `<name> action <action>`. The last runs one of its `actions` as an entry naming it would. One with choices is given the id after its name, in the same argument (`tasks action "sort priority"`); an unknown id is refused, the call answering with the ids there are. One taking text is given it the same way (`tasks action "add Buy milk"`).

Next: [Compositor](compositor.md), what a backend for another compositor answers.
