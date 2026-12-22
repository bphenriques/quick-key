# Decisions

The rules that stand, settled with the owner up to v0.46.1 (2026-12-14); git keeps how they got here. A review round reads this first. An item reopens only on new evidence from daily use (a bug, a measured cost), never on a new opinion; a finding that repeats one is dropped.

## Scope

- Personal use, 0.x, no stability promise. Major features are closed (README's Scope): a round looks for bugs, cuts and simplifications, never features. A round starts from a dated bug log from daily use.
- A fix goes in only when measured and either common or a broken contract, or when it is a line or two; rare, low-impact or unmeasured findings are parked below.
- The rules guide, but bend where the user's deliberate choice and its acknowledged cost say so; a rule that makes a deliberate action fail silently is revisited, not defended.

## Settled

### Outside quick-key

- **Notifications are a daemon's.** mako shows them and fuzzel (`makoctl menu`) their actions; quick-key ships only do-not-disturb bells (`mako`, `dunst`). The script that sends a notification owns its actions (`notify-send --action ... --wait`). `notify` bodies are not escaped: the command is the config's.
- **Agents run outside quick-key**, in a pop-up terminal in the owner's dotfiles; `input.cmd` can hand one the typed text.
- **The calendar is read in quick-key, never written from it.** Events change in the calendar app or through an agent.
- **No published schema.** The check is the one validator and the `check` app stays; a `$schema` key is an unknown setting.
- **Kept:** Daemons (Quickshell's PowerProfiles cannot tell a daemon is running); calendar-sync over home-manager's calendar accounts (whose vdirsyncer never runs `discover`, names no failed calendar, needs a rebuild per edit); Qt's GPU renderer (the software one may drop the tray's tint).

### Config

- **One name per concept.** Entries, kept items and plugin items take `desc` and `icon`; old names fail as unknown keys.
- **A Waybar custom module's output is a state line**, with Waybar's names (`class`, `alt`, `tooltip`, `percentage`), so its scripts work unchanged. No `format-alt`: labels hold still. The kit's `tone` stays.
- **Places deny by default.** Each field in `contract.js` lists the places it works and the check refuses it elsewhere, naming them; only what spans fields is written out in `MenuValidation.qml`.
- **A plugin may not take a name the shell uses** (`menu`, `drafts`, the built-ins); no prefix, which would break every binding.
- **`theme.fontSize` stays whole**; stylix's size is rounded.
- **`theme.raised` is a colour**, defaulting to the background (presets their next shade, stylix base01). Only an action's choices are raised; a docked level shares the body's background.
- **Theme looks:** `theme.highlight` (`"normal"` grey, `"primary"`), `theme.islandGap` 6, `theme.dividerOpacity` 0.64, `itemRadius` 8. One font, opaque bordered islands; no blur, badges, footer, shadows or two-line rows.
- **A bar spacer has two spellings:** `"spacer"` for one item gap, `{ spacer = N; }` for N pixels.
- **What acts elsewhere closes the menu**; what changes what the menu shows keeps it open; a key path that opened the menu closes it at its end. The entry field `closes` overrides either way. `RET` in an `input.cmd` stays open. A shown menu or panel closes when the compositor focuses another output (with focus-follows-mouse, a pointer onto another monitor).
- **The minimalism round's defaults:** `menu.keysHint`, an entry's `legend`, no year, no single-layout status. Medium priority (5) has its glyph after all, so a watch's `!!` shows (2026-12-22).

### Layout of islands

- **A level has a layout** (`menu.layout`, an entry's `layout`), listed top to bottom, the last against the edge. An entry without one opens in the nearest layout with a body; one with it replaces the layout until `ESC`. One `bar`, one `input`; the input shows the cursor island's, its visit ending on hide or a layout change, never on focus.
- **An island the layout lists holds its place between two that show**, empty if it has nothing; an empty one at either end stays out, the body then meeting the edge.
- **A docked level** (`{ level = "t"; }`) shows only on the level that docks it, stepping aside on levels opened from it; one below the top is declared in that level's own `layout`. Its `bar`, `layout`, `status` and `format` are refused; `height` (rows held at least) is for body levels. A docked list's height is its `limit`, no paging; it shares the body's background.
- **A docked list's rest is reached by `/` alone:** the filter grows it once to ten rows (or all, if fewer), the tenth on `0`, `PgDn`/`PgUp` paging by that count; `ESC` gives its own size back. Body levels filter on the rows they showed. A layout without an input leaves a docked list at its limit. The tray's `+N` on `C-0` stays.
- **A docked list's range shows in the bar only while it has the cursor**; the scroll thumb says there is more at rest.
- **A bar alone** (`layout = [ "bar" ]`) acts on what is behind the menu: its entries are the bar's actions, no cursor stands on them, `?` lists its keys right above the bar, and what it opens goes to the nearest layout with a body. The check refuses what needs a body: a `list`, a `view`, `height`, `columns`, a docked level, the input, a row on a digit, no entries. A click past its islands reaches the window behind, the menu staying open. It is as wide as it shows, twelve characters to `menu.width`, only growing once drawn.
- **Actions sit where a bar shows**; a level without a bar keeps them as rows.

### Keys and cursor

- **Keys are data.** `keymap.js` builds one table per mode for the islands on screen, no key on two of them; `dispatch` is a lookup plus one handler per kind; `?`, the legends, `toggleEntry` and the check read it.
- **A key goes to the island that shows it**, except a docked level's letters. Focus is only the cursor's island: arrows, `RET`, its input and legend. A docked level's key, a click, `TAB` (the inputs on screen, then the rows) or `↑↓` past an island's edge move it.
- **A docked level's letters act while it or its bar has the cursor** (which-key), before the body's, which take a letter it leaves (`a` reaches Audio from Tasks). Its key gives it the cursor from anywhere, then runs its own row on that key (`t t`). Its digits, `/`, the bar's Ctrl keys, `ESC` and the mouse act from anywhere, so one list docks at a time. `?` leaves out its letters without the cursor; the check sets them only against each other. Key paths start from the top (`t t`, `t s`, `t 2`, `2`).
- **The bar follows the cursor:** the cursor island's actions and legend, then its level's slots; `?` lists the actions of an island without it. Its keys never follow: Ctrl reaches the body level's bar from anywhere. It is empty only while every island the cursor may reach has nothing for it.
- **The cursor may stand on the bar** (`cursorOnBar`; QML takes `onBar` for a signal handler). Its stops are what a click runs and the bar draws (`Statuses.shown`), actions first. There `←→` move along it, a row's pair yielding, its key dimmed; on rows they step the volume. `RET` clicks, `M-RET` opens the item's menu, `ESC` returns to its island, and from a level it opened, onto its stop.
- **`RET` runs the cursor's row, Shift rows included:** moving the cursor there is the deliberate step; Shift guards the single keypress (`P`). No warning for open windows.
- **`?` names the bar's keys as one hint, "Hold: Ctrl"**, rather than widening its list.
- **`keyPaths()` stays in `MenuModel`**, apart from `keymap.js`'s bindings: moving it would pass two singletons for no line saved.

### Actions and choices

- **An action's choices hang beside the level they act on**, on its right, top edges level, outside the stack; without the room, right above it (`Island.beside`, `places.js`). One island, `choices`, for every choices level, raised. Unless their entry's `width`, they fit their longest label, twelve characters to a third of `menu.width`.
- **While choices show, only their keys act** (and Ctrl's bar keys): keys beneath dim and take no click. `ESC` gives the cursor back, but first closes the menu when `toggleEntry` or a key path opened them. A pick-one digit closes them, `multiple` stays. Another's choices replace them. The input island stays, its key dimmed; the level beneath holds its height.
- **Calendars are an action's choices:** the built-in `calendars` action (`multiple`, each with its `dot`, on while shown, detail `2/3`), one entry `{ action = "calendars"; }` on the calendar's level. The `calendars` status stays for a bar.
- **A pick-one action has no `preview(id)`** until a real user needs one.
- **`every` and `pick` are cut:** `/` filters every list.

### Bar

- **A crowded bar holds still:** it folds its actions to glyphs from the start of a visit and stays so, only when every action has one, else the text gives way. The filter's range shows only while more match than show. A dimmed key takes no click anywhere.
- **`fold`:** a level's actions labelled till crowded, or `"icons"`, by key and glyph; their keys act and `?` names them either way.
- **A bar entry shows by a state, `showWhen`**, the twin of `activeWhen`; `keyboardLayoutOther` is on off the first layout; its key acts while hidden; `!state` reads the opposite. A right slot listing such entries first keeps the rest still. The display layout is a `command` plugin, not a built-in state.
- **Bar groups:** `{ group = [ ... ]; }` in a slot holds entries and names, never nested or empty, a pill of its own; the bar holding one splits into pills (its actions, each run outside groups). Only that bar; `menu.splitBar` splits every bar. A group all hidden leaves no pill. The centre holds the middle: each side folds within its half first, the centre pushed only when a side's least does not fit, held for the visit. No `group/name`, per-group style, drawers, nesting or per-pill fitting.
- **A plugin may draw its bar item (`barView`)**, an exception for a picture that is the content: one line tall, the kit's tones, no text but its tooltip.
- **niriMinimap is a bar item**, no pop-up: the active workspace's columns as blocks a line tall, proportional, the focused one lit, at most five around it, the next edge fading where more lie; dim strips for the workspaces above and below; the tip "Workspace 2, column 2 of 4". One width (six lines, a peek at each end), columns left-aligned and scaled alike. It folds niri's events while closed and builds the map only while a surface shows. No setting.

### Levels and plugins

- **Inputs stay on the levels they change**, plus the top catch-all; an input runs its `cmd` with the text.
- **A level never dims; an empty one says why** ("No app playing sound"); only actions dim. A paused app stays listed. Loopbacks and filters are not apps (no `application.name`).
- **Status values are lowercase** ("off", "no song playing").
- **The do-not-disturb pop-up is its glyph alone.** Text only where a toggle's glyph does not change (keep awake); no card on a toggle.
- **Tasks adds through the input**, an approved exception: `add` opens the input island, a sent task shows busy at slot 1 within the limit; a leading `!` is high, the text after the last ` @` its due, shown on the input's right as typed. quick-key splits the line and never reads a date; the task tool interprets it. Editing, rescheduling or prioritising stays out.
- **Tasks keeps two switches:** `sort` (`due`, `priority`) and `completed` (`hidden`, `shown`), each switching on a press (`cycle`), the value beside its label. `{updated}` reads compact: today's time, else the day.
- **Ticked tasks leave about two seconds after the last press**, dim and struck through meanwhile so the same key unticks; one timer restarted by every press. Under `hidden` the rows then close up and a docked island shrinks (`pruned`); a list whose items change alone (a Wi-Fi scan) holds its height for the visit. Adding holds no height.
- **A task's id is its title**, todoman's number only between two of one title. A tick acts on the task of its title: of two alike, the one todoman numbers so, else the first. Only todoman's CLI and porcelain output. One tick running and one queued per task, a press taking back the queued one.
- **A repeat ticks as wristlist ticks one** (2026-12-22, an approved exception to the freeze): the day's done copy under wristlist's UID, the series stepped in its file, the copy's untick undoing both. A repeat wristlist cannot step, and another app's copy, stay refused.

### Performance

- **A closed surface stays on the overlay layer.** Covered on another layer, niri throttles its frame callbacks to about one a second and Qt waits on one before drawing an open (up to ~300 ms); on the overlay, ~20 ms. The root is Qt's, upstream; `QT_WAYLAND_FRAME_CALLBACK_TIMEOUT` was rejected. To check on a scale-1 output: a fullscreen window still scans out with the closed pixel present (`niri msg action toggle-debug-tint`).
- **The resource budget** (2026-11-24): start +81 ms over bare Quickshell, idle CPU 0, no leak over 400 opens; 35-38 MB anon before the first surface, 65-80 MB after, Mesa's GL context most of the step.

## Not doing

- An own notification server, in any form: actions rules, inline reply, history, a Notifications level, a menu over mako.
- Recordings: "Copy smaller".
- calendar-sync: `SEQUENCE`, an in-progress percentage on reopen, cancelled tasks.
- Search across every entry: about 45 entries, two keys deep, keys on screen; `/` filters long lists, `menu keys` lists every path.
- D5, fields' `opens`/`does` flags (kept as `refs/archive/trim-d5-opens`).
- Mode hints on entering a mode: `?` teaches a mode's keys on demand.
- A `last` property; a recipe for the menu in the README's pictures.
- Until the owner asks: battery time left, week numbers, per-event reminders, muting an app, a device-switch pill, mic in use, every backlight as a list, letters by scan code. For good: grouping notifications by app, frecency, diff-based reload, async thumbnails.

## Parked

Real but rare or low impact; reopen on a sighting in daily use.

- Should a task filter search every task, done ones and hidden lists' included? It finds the done ones, never a hidden list's (the owner's question).
- Hover taking the cursor: Qt re-delivers a hover under a still pointer, stealing the row `ESC` restored; it needs a position compare.
- The pop-up's tone ignores a plugin's `phase` (Osd.qml:73); folding it into `Statuses.of` would add pop-ups on error.
- `themes.<name>` colours typed `str` in the module (warns at runtime); a misspelt colour name in a theme file is ignored.
- Calendar steps cost more CPU with hundreds of events (854: 42 ms a day, 88 ms a month); nothing lags after release.
- A task titled with a bare number can share its id with one of two same-titled tasks.
- Text-only rows start their label in the icon column.
- `times()` in CalendarEvents decides in a view; CalendarMonth's Repeater takes the array (no visible effect).
- A bar tip cut at the screen's edge when the menu spans the screen.
- Suite's timeout counts polls, not time; no positive control for the "never runs" cases; no guard on two `.js` libraries of one name.
- A `width` on a row that is no level passes the check and does nothing.
- `notify-send` bodies carry untrusted text into mako's Pango markup (cosmetic).
- Qt's `textinput` warning, twice per close.
- The tasks lists case (now `qml-plugins-tasks`) failed once, then passed twice (2026-12-11).
- A config reload drops about one socket call in flight; a second shell never takes over a held socket if the first exits; a silent connection is held till its client leaves; an answer past 64 KB is cut.
- Two-screen focus switching while opening is untested in the preview; live it held.
- `TAB` while filtering types a tab into the query.
- Holding Ctrl listed no bar keys under wtype in the preview; unconfirmed on a keyboard.
- The body never shows the cursor ring; a docked level with the cursor is outlined in primary (a key label on it overlapped the island above).
- Bluetooth says off twice, glyph and text; English day names beside a localised date.
- Null-default settings show kind "any" in the reference.
- The owner's Tasks key one modifier from `C-c` Calendar is their config's; the docs put Done on `d`.

## Open

- The owner, at the desk: paste a copied recording into WhatsApp; add from the real menu.
- A plugin's `file` source can miss a write: a file rewritten in place is read truncated and the next write is never read, as FileView skips a reload while a read runs (fileview.cpp:302); about 1 in 50 menu-suite runs. calendar-sync renames, and plugins.md tells a writer to rename.
- todoman 4.7 logs a traceback on two CATEGORIES lines (todoman's).
- Reminders are plain notifications; a script with Snooze and Open link if the owner wants it.
- The tray draws Solaar's icon (`battery-090`, no pixmap) as a checkerboard; not traced.
- Audio output's Apps: two streams of one app show alike; `media.name` would tell them apart, the owner's call. Moving an app stays with pavucontrol.
