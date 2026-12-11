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

For a fixed set of choices, `items` lists them, for an entry whose `list` is the plugin's name. The source's value names the one in use. `select` runs with the chosen `id`, and `run` with an item's `id` and the key of an action from its own menu.

```nix
plugins.displayLayout = {
  type = "command";
  read = "displayctl status";                # {"value": "extend", "enabled": ["laptop", "extend"]}
  select = "displayctl layout";
  items = [
    { id = "laptop"; desc = "Laptop only"; icon = "󰌢"; }
    { id = "extend"; desc = "Extend"; icon = "󰍺"; }
  ];
};
```

[Recipes](recipes.md#status-and-toggles) has more of both shapes.

## Sources

A plugin's state comes from one source:

- `watch`: a command that runs for as long as it lasts, each line the new state. It must flush each line (`stdbuf -oL`, `--line-buffered`), and is restarted when it exits.
- `file`: a file holding the state, read on every change. Replace it whole, by a rename: writes in place a moment apart can be missed.
- `read`: a command whose last line is the state, run as the menu opens and once `activate` ends. `qs -c quick-key ipc call <name> refresh` runs it now.

## The state line

A line is a plain value (`true`, `45`, `/walls/sunset.jpg`) or a JSON object. An empty line clears the state. A line that starts as an object and is not one is logged and skipped. The shell ignores fields it does not know, and a plugin may read its own (`recording`'s `since`).

An object's fields, each optional:

- `value`: what `show` and `items` look up. A plain line is its value, and `alt`, as Waybar names it, stands in while `value` is unset.
- `icon`, `text`, `detail`, `active`, `class`: the look, over what `show` gives the value. A class is `warning`, `critical`, `primary` or `dim`. A list, as Waybar allows, takes the first of those it holds, and other words are ignored. Unset, normal.
- `tooltip`: the hover text of its status, in a bar or on a row, in place of the one the shell gives it. Plain text, its line breaks kept.
- `percentage`: 0 to 100, drawn as a meter as brightness's is: beside its value on a level's row, and in its pop-up once `popups.show` lists it.
- `phase`: its work, as Rex's [Program Status Protocol](https://www.superlogical.com/rex/docs/build/program-status) names it. A word it does not know is `idle`. A `watch` that ends takes `working` and `blocked` with it and leaves `done` and `error` to be seen.
  - `idle`.
  - `working`: its icon spins, where a bar entry shows one.
  - `blocked`: on you, in warning.
  - `done`: lit, a result not seen yet.
  - `error`: in alert.
- `enabled`: the ids of `items` that can be picked. Unset, all.
- `items`: items that change, when the settings list none ([below](#an-items-fields)).
- `empty`: why `items` is empty, shown in its place (`No devices paired`). Without it, `No items`.

### An item's fields

Each item is `{ id, desc, icon, glyphs, detail, swatch, dot, active, enabled, done, hidden, busy, draft, selected, class, verb, closes, actions }`:

- `done` dims it, struck through. It can still be picked.
- `hidden` leaves the rows. Filtering (`/`) finds it.
- `class` (`warning`) marks one that needs attention, with `glyphs` before its detail so colour is not all that says so.
- `busy` shows a spinner for its icon while it is being made.
- `draft` is text not yet an item, above the digits on none (the tasks' new row). Not `busy`, it is typed into as an input: its `desc` the text, its `detail` shown while empty, its `glyphs` on its right, its text selected with `selected` (a failed add given back). Typing calls `edit(text)`, `RET` calls `submit(text)`, and `ESC` on an empty row calls `edit(null)`.
- `swatch`, a colour that is data (`#ff8c00`, a task's list, written as a theme colour is), is a dot at the end of its row.
- `dot`, a colour that names the item (a calendar's), is a dot between its icon and label, close to both.
- `verb` names what choosing it does in the picker's legend (`tick`), and `closes` hides the menu first.
- `actions`, `[{ key, desc, icon, closes }]`, are its own menu (`M-` and its digit, `M-RET` while filtering). Each runs `run` with the item's id and the action's key.

## Coming from Waybar

A Waybar custom module is a command plugin: its script's output works as the state line.

| Waybar | quick-key |
|---|---|
| `exec` with `interval` | `read`, run as the menu opens, as nothing runs while it is closed; `watch` or `file` for a change to show at once |
| `exec` printing a line per change | `watch` |
| `format-<state>`, `format-icons` | `show`, keyed by the line's `value` or `alt` |
| `states` thresholds | the script sets `class` |
| `tooltip`, `tooltip-format` | the line's `tooltip` |
| `percentage` | the meter |
| `on-click` | `activate`, or the entry's `cmd` or `action` |
| `on-click-right` | an item's own menu (`actions`), which a right click opens |
| `on-scroll-up`, `on-scroll-down` | a pair (`key = [ "Left" "Right" ]`), which the wheel steps |
| `signal` | `qs -c quick-key ipc call <name> refresh` |
| `hide-empty-text` | an empty line clears the state, and a status with nothing to show leaves the bar |

`format-alt`, a click switching the format, has no equivalent on purpose: a label holds still. Pango markup in the text shows as written, as quick-key renders none.

A Waybar weather script, as `read` unchanged:

```nix
plugins.weather = {
  type = "command";
  read = "~/.config/waybar/scripts/weather.sh";   # {"text": "12°", "alt": "rain", "tooltip": "Rain until 15:00"}
  show = {
    rain  = { icon = "󰖗"; };
    sunny = { icon = "󰖙"; };
  };
};
menu.bar.right = [ "weather" ];
```

## A pop-up for a command

The pop-up shows a change of state, never a command's run. The shell cannot tell what success means to a command, so a command reports its own success or failure (`notify-send`), and a key path to a plain `cmd` shows nothing.

For a confirmation, give a plugin the state the command changes and list it in `popups.show`. Each change of its text then pops up as the volume's does, from the menu or a binding (`menu press "s"`).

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

The newest file is the state, so each screenshot is a change and a failed one changes nothing. `popups.show` replaces the default list, so it names the built-ins again.

## Shipped

List one by name to use it: `plugins.niriMinimap = { };`.

- **`command`:** the state its source gives, as above, under any name.
- **`dunst`:** do-not-disturb for those who keep dunst as their notification daemon. A bell, struck and lit while dunst is paused. A click pauses or resumes it. Needs `dunstctl` and `dbus-monitor` on `PATH` (with Nix, add dunst to `extraPackages`).
- **`mako`:** the same for mako, through a mode named `do-not-disturb` that your mako config hides notifications in (`[mode=do-not-disturb]` with `invisible=1`). Needs `makoctl` and `dbus-monitor` on `PATH` (with Nix, add mako to `extraPackages`).
- **`recording`:** a pill on every screen while recording, and the elapsed time as a status. Its source gives `{"active": true, "since": <epoch seconds>}` while recording.
- **`dictation`:** a pill while dictating, a spinner while transcribing. Its source gives `recording`, `transcribing` or anything else for idle, as its value or as the `stage` its `show` gives (`show.streaming.stage = "recording"`).
- **`niriMinimap`:** a minimap of niri's workspaces as you move between them.
- **`tasks`:** tasks to tick off, from a tasks file (see [Tasks](tasks.md)).
- **`ask`:** a panel for quick turns with an agent (see [Ask](ask.md)). With Nix, listing one adds wl-clipboard, imagemagick and xdg-utils to the service's `PATH`, for its default `image` and `view` commands.
- **`colorScheme`:** light or dark, as GNOME's `color-scheme` setting says, which GTK and the desktop portal pass on to apps. A moon, lit, while dark, else a sun. A click, or an entry showing it with no `cmd`, switches it. Needs `gsettings` on `PATH` (with Nix, add glib to `extraPackages`).

`colorScheme` in the bar, `C-d` switching it:

```nix
plugins.colorScheme = { };
menu.bar.right = [ { key = "d"; desc = "Dark style"; status = "colorScheme"; } ];
```

## Writing one in QML

A plugin that needs behaviour (a timer, a surface, a protocol) is a folder, found in `$XDG_CONFIG_HOME/quick-key/plugins/` and then among the shipped ones. `type` names it, by default the plugin's own name, or gives a path to its file.

- `<Name>.qml`, rooted at `Plugin`: its state and actions. It never draws.
- `Settings.qml`, rooted at `PluginSettings`: every setting it takes, with its default and a one-line comment, which is its entry in the reference. It is read as the configuration builds, so it must stay declarative. The shell creates it once to check the config and once to run the plugin.
- One file per view it draws, listed in `views` (`["Minimap.qml"]`). Each is given the plugin as `plugin` and only reads it.
- A type of its own it uses by name (Ask's `Acp`), listed in a `qmldir` beside it (`Acp 1.0 Acp.qml`), since the shipped folders resolve no type without one.

`import qs` brings `Plugin`, `PluginSettings` and `Config`, `qs.ui` the kit and `qs.services` the services. The smallest to start from is [`plugins/dunst/`](https://github.com/bphenriques/quick-key/tree/main/packages/quick-key/plugins/dunst), all of it settings.

### What a plugin gets

- `name`, `settings` (its part of the config), and `state` (the state line, with `show` and `items` applied).
- Commands, each named by a setting. The check fails a command setting that ends in `;`, `&` or `|`.
  - `exec(setting, ...args)` runs one, its arguments as `$1`, `$2` after its text.
  - `call(setting, args, then, input)` runs one and always answers `then(code, output)` once done (127 when unset), so a second call never drops one still running. Given `input`, the command reads it on stdin. One that exits non-zero is logged with its last line on stderr.
  - `commandLine(setting, ...args)` builds one for a `Process`.
- The theme (`Config.theme`), the menu's settings (`Config.menu`) and the [kit](https://github.com/bphenriques/quick-key/blob/main/KIT.md).
- `Plugins.get(name)`, a loaded plugin by name, else null. Those of `Config.plugins` whose `folder` is its own are its siblings of one type (Ask's agents, which `C-t` steps through).
- The services: `Audio`, `Network`, `Bluez`, `Power`, `Brightness`, `Music`, `Tray`, `Compositor`, and `Niri` for niri's own events, read only while `Compositor.backend === "niri"`.
- `Picker`: `pick(list)` shows a list by name, filtered, on a menu level of its own over the plugin's panel, which `ESC` shows again.
- `Panels`, the stack of surfaces: `top` is the one showing, `open(owner)` shows a plugin's panel on top, `back()` closes it to show what it covered, and `close()` hides them all.
- `Kept`, what is kept by key over a reload or a restart: `set(key, value)` writes one, and a `KeptValue { key }` binds to its `value`.

### What a plugin gives

As a status:

- `icon`, `text`, `detail`, `glyphs` (before the detail, in its tone), `active` and `tone`, shown wherever its name is a `status`, and `fields` by name for an entry's `format`.
- `tooltip`: its status's hover text, by default its state's own `tooltip`.
- `fieldTones`: a tone per field, kept when a `format` shows it (`{ updated: "warning" }` on an old sync).
- `meter`: 0 to 1, below 0 for none. By default its state's `percentage` over 100.
- `error`: why its source or its last action failed, by default its state's own `error`. A level listing it shows it beside its keys, in `alert`.
- `activate()` for a click on it in a bar, and `refresh()`, called as the menu opens.
- `shortcut`, its compositor key.
- `words`: what only it says (its empty list, its failures). The words the surfaces share are `Words`'s, which a plugin never adds to.

As a list:

- `items`, `select(id)` and `run(id, key)` (an action from an item's own menu) for an entry whose `list` is its name, `edit(text)` and `submit(text)` for a `draft` item. An item may bring a `meter` (0 to 1).
- `empty`: why its list is empty, shown in its place. By default its state's own `empty`.
- `actions`: actions by name, as the built-in ones (`{ icon, detail, available, run }`), which an entry of a level listing it names in its `action` (the tasks' `sort`). Two states are a toggle that lights, and three or more are `choices` ([below](#choices)).

On a surface of its own:

- `keys`: its own surfaces' keys, each `{ key, what, shows, run }`. An input giving it text offers one marked `input` in its legend and on its key while it shows a turn and `shows()` holds, unless the bar holds that key.

For an input's text:

- `submit(text, after, context)` takes the text when the input sets no `cmd`, and runs `after` once done (a draft row gives only `text`). `context` is the input's, for an agent to be told beside the text. It answers false when it does not take the text, which the input then keeps.
- `busy`, while it takes no text, shows a spinner in the input. A plugin sets its `phase` to working or blocked rather than `busy`.
- `watched` is set while the menu shows an input giving it text, as a visit starts. `visitEnded` (through `endVisit()`) is sent as the visit ends: the menu leaves the level or closes. The keys moving between islands end none.
- `displayed` is set while it is watched and its input is the one on screen. It is false while the keys are on a docked level, whose input shows instead, or a panel covers the menu. Ask notifies an answer that comes then, and marks it read once its input shows it.
- `turn` is the conversation's turn as the menu draws it while watched, null before the first: `{ question, text, phase, kind, activity, table, steps, images, replyImages }`. `phase` is a state line's: `working` (with `activity`), `done`, `blocked` (`kind` `permission`), `error` (the input getting the text back), or `idle` once stopped. `steps` are what you answered on the way (an approval). `images` are the question's, each `{ path, width, height }` (a thumbnail and the image's pixels), which the menu counts in words. `replyImages` are the answer's, alike: with any, the menu calls `expand()` once the answer ends, as for a table.
- `recall()` shows its past conversations filtered in the menu, for `C-r` in `menu.input` giving it text, while `recalls`. The picker opens over what asked for it.
- `agents`, the names of it and its siblings in config order, and `nextAgent`, the plugin after it there: with two or more, `menu.input` offers `C-t`, asking `nextAgent` from then on, kept over a close and a reload.
- `expand()` shows the conversation in its own panel over the menu, when the answer over the input cannot fit it. Stepping back shows the menu again where it was, the visit going on. It answers false without a panel.

### Choices

An action with three or more states takes `choices`, `[{ id, desc, icon, active, brief }]` as items are, and `choose(id)` in place of `run`.

- Its key opens them beside the plugin's level, on digits in one column, following them while open ([Actions](menu.md#actions)). The level beneath shows each pick at once. The one in use is marked, and the first arrow moves from it.
- A digit runs `choose` and closes them, so `k s 2` picks the second every time.
- An optional `preview(id)` shows the choice the cursor lands on, by arrow or pointer, so the level beneath shows it before a pick. As they close without a pick (`ESC`, the menu closing), it is called with `null` to put back the one in use; on a pick, with `null` before `choose`. A key path only calls `choose`. Toggles never preview.
- They show nine at most, with no paging; the log warns once of the rest. One in use past them shows beside their title, as toggles' value does (`Lists... 2/3`).
- Its entry's label takes an ellipsis, and dims while there are none.
- A script picks one by id, whatever the keys: `qs -c quick-key ipc call tasks action "sort priority"`. A missing or unknown id is refused, the call answering with the ids there are.
- A choice's optional `brief` names what the action's `detail` returns while that choice is in use, when that is not its `desc` lowercased. The bar holds the widest from the start.

With `cycle: true` its key steps to the one after the one in use instead, as the built-in `powerProfile` does. An entry's `cycle` overrides either way.

```qml
readonly property var sorts: ({ due: "By due date", title: "By title" })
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

With `multiple: true` its choices are toggles, each `active` while on. A digit runs `choose` and stays, so another can flip, and each row shows a checkbox and its `dot`. `cycle` does not apply. Over IPC, `tasks action "lists personal"` flips one.

```qml
lists: {
  icon: () => "",
  available: () => true,
  multiple: true,
  choices: () => root.lists.map(list => ({ id: list.name, dot: list.color, active: !root.hidden.includes(list.name) })),
  choose: id => Kept.set(root.name + ".hidden", root.hidden.includes(id) ? root.hidden.filter(name => name !== id) : root.hidden.concat([id]))
}
```

### Over IPC

Every plugin answers `<name> activate`, `<name> refresh` and `<name> action <action>`. The last runs one of its `actions` as an entry naming it would. One with choices is given the id after its name, in the same argument.

Next: [Compositor](compositor.md), what a backend for another compositor answers.
