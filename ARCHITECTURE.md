# Architecture

Where things live, and the rules the code follows to hold [DESIGN.md](DESIGN.md)'s principles.

## Rules the code follows

- **Data, not code.** A built-in (status, list, state, action, view) is one entry in its table in `builtins/`; a key is one binding in `keymap.js`. No widget tests an entry's, tool's or device's name; a new need becomes a setting, with a check when a wrong value would conflict, name nothing, or break.
- **Tools.** QML runs nothing by name: commands come from the config, run with `sh -c`. The shell reads only the state line it defines, never a tool's own output, and reaches the compositor only through `Compositor`.
- **Idle.** State comes from events; what has none is read on `refresh()` as the menu opens. A closed surface's islands sit in no window, so nothing draws or lays out; timers and eases run only while visible, and a view resets what it keeps for itself as its surface appears (see [Kit](KIT.md#a-surfaces-life)).
- **The kit draws.** Colour and dimming come from a tone, glyphs from `Icon` and `Glyphs`, sizes from `Metrics`, emphasis from `Label`'s `strong`, shared words from `Words`, dates and times from `Clock`. A widget never sets opacity to dim, picks a theme colour or size itself, or draws a glyph as text. `check.sh` fails what breaks these.
- **Plain text.** Everything renders through `Label`, which never interprets markup.
- **Plugins.** A plugin is a folder holding all of it, reaching the shell only through its API.
- **Seen working.** A change is tested where it runs: the suites, then the preview (see [DEVELOPMENT.md](DEVELOPMENT.md)).

## The shell

Under `packages/quick-key/`:

- `services/`: state read from its source (D-Bus, Pipewire, niri, commands), pushed by events. What a service declares at its top level is its API, read-only where it is state; what it keeps for itself sits in an object under an `id`, which no other file can reach. Sources without events (the outputs, plugins' `read` commands) are read on `refresh()`, which the menu calls as it opens. Decisions a service makes given the time sit in a pure `.js` library beside it (`clock.js`, `calendar.js`). `Compositor` is the one way to the compositor, its backends under `services/compositor/` (niri's decisions in `niri.js`). `Plugin` holds each plugin's one source (`watch`, `read`, `file`, through `CommandState`) and its IPC target. `SocketTrigger` takes the menu's calls on `$XDG_RUNTIME_DIR/quick-key-$WAYLAND_DISPLAY.sock`, a line each (`trigger.js`).
- `ui/`: the kit ([Kit](KIT.md)). Widgets use it and the theme from `Config`, never raw colours or sizes, and follow a surface's life (built once, reset on appearing, moving only while visible; see [Kit](KIT.md#a-surfaces-life)). Colour and dimming come from a `tone`, glyphs from `Icon`, the wheel from `WheelSteps`, sizes from `Metrics`, outlines and dividers from `Surface`, `Pill` and `Divider`, emphasis from `Label`'s `strong`, keyboard surfaces from `Stack` and `Island`, shared words (the ellipsis among them) from `Words`, dates and times from `Clock`, and motion from `Fade`, `Label` and `Icon`. Text renders through `Label`, which never interprets markup.
- `builtins/`: the built-in names, one table each (`Statuses`, `Lists`, `States`, `Actions`, `Views`): what a status shows and its fields, what a list holds and does, what lights a toggle, what an entry's `action` runs (else the action of that name of the plugin its level lists), what a level's `view` shows and the keys it takes. Names are camelCase in every table.
- `widgets/`: the surfaces. `menu/` splits into `MenuModel` (levels, the layout and which island has the cursor, the one input, and the key map `keymap.js` builds per mode, which `dispatch` routes; a key is a binding in that table, never a `case` in the router), a `LevelModel` per island (what a level shows and does: items, rows, cursor, filter, legend; an action's open choices are one, on the island `choices` beside the one they act on, outside the stack, which draws on while only their keys act), with `InputModel` for the input and `BarModel` for the bar (its slots, stops and cursor), and its view (`Menu`, `MenuBody` for a level's rows, `MenuHints` for a held key's list there or on an island of its own, `MenuInput` for the input, `MenuBar` with its `BarSlot`s and `BarItem`s for a bar, `ActionWidths` measuring its actions never drawn, labelled and folded, `fit.js` deciding what a crowded bar folds and cuts, `MenuRow`, `MenuStatus`); `menu/calendar/` holds a calendar level (`CalendarModel`, `CalendarMonth`, `CalendarEvents`), drawn by `CalendarView` beside `Menu`, as `Views` names them. `ListFilter` filters a level's list in place. The menu and each plugin panel are a kit `Stack`, and `Panels` keeps one open at a time. A surface with state of its own keeps it in a `*Model`, the view only reading it and calling its functions: state is written in one place, the model or the plugin that owns it (`check.sh` fails a view that writes it). A view resets what it keeps for itself on its model's open signal (`MenuModel.opened`, a panel's `shown`).
- `plugins/`: the plugins the shell ships; `Plugin.qml` is their root, `PluginSettings.qml` their settings' root, `services/Plugins.qml` loads them. A plugin is a folder holding all of it: `<Name>.qml` (its state and actions, never drawing), `Settings.qml` (every setting it takes), and its views, listed in `views` and created with it, since a plugin folder is not a module the shell imports; a type of its own it uses by name is listed in a `qmldir` beside it, and its pure decisions sit in a `.js` library beside it (`tasks.js`).
- `themes/`: the shipped colour presets, read through `ThemeFile.qml`.
- `menu.json`: the starter menu, shaped as a `config.json` so users can copy it.
- `check.sh`: the design rules a text search can hold, run on every build.

## The schema and its check

`Config.qml` is the schema of `config.json`: each key, its kind and its default. What a schema cannot say (an entry's fields, a name that must exist) is a check in `Validation.qml`, which the shell logs as it starts and `check.qml` fails on; an entry's fields are a table in `contract.js` (`fields`), each listing the places it works and refused elsewhere, which the check and the reference read, only what spans fields written out in the check. A check is for a conflict or an error, never taste. A renamed key adds its line to `Config.renamed`, a renamed plugin setting to `Config.renamedPluginSettings`, a renamed entry field to `Validation.renamedFields`, a built-in name gone to `Validation.renamedNames`, so a config from before says what to write instead, until the next release that is not a beta. A hint those tables cannot hold (a field inside a list, a state line's, logged once per plugin) goes with them. Nothing else lists the settings or the built-in names. `docs/schema.qml` writes `config.schema.json` from the same tables (`docs/schema.js`), which `docs.nix` publishes with the site: a JSON Schema of the structure alone for editors and other packagers; the check stays the complete one, and `packages/check` runs it on a file.

## The rest

- `packages/calendar-sync/`: writes `calendar.file` from a list of calendars (vdirsyncer, khal); the shell never runs it.
- `packages/send/`: `quick-key-send`, the socket's client for compositor bindings (`exec.send`).
- `packages/check/`: `quick-key-check`, the shell's check on any `config.json` off the session (`nix run .#check`).
- `packages/preview/`: runs a working tree in a nested niri (see [DEVELOPMENT.md](DEVELOPMENT.md)).
- `tests/`: the flake checks beyond the builds (see [DEVELOPMENT.md](DEVELOPMENT.md)).
- `modules/home-manager/quick-key/`: the module. `default.nix` runs the shell and writes `settings` as given to `config.json`, which must pass the shell's check as the configuration builds; `calendar-sync.nix` runs calendar-sync.
- `docs/`: the mdBook; `docs.nix` generates its reference from the shell.
