# Troubleshooting

Each case is a symptom, its cause and what to do. Most start in the shell's log.

## Reading the log

The shell logs the check's findings as it starts and every warning after: `journalctl --user -u quick-key` with the module, else `qs log -c quick-key`.

To check `config.json` without restarting, run `qs -p <the shell's folder>/check.qml`, with `QT_QPA_PLATFORM=offscreen` where there is no display (see [Checking a config](configuration.md#checking-a-config)).

## The check refuses the config

The message names the setting or entry and what is wrong with it: an unknown name, a value of another kind or out of range, two things on one key.

With Nix this fails the build, so the running session keeps its last good config.

## A key does nothing

- Another island holds it. A digit goes to the island that shows it, wherever the cursor is, so it picks from a docked list before the body's. A docked level's letters act only while it has the cursor (see [One key map](menu.md#one-key-map)).
- It is a bar key. A bar entry's key takes Ctrl (`C-c`), as do its list's digits (see [The bar's keys](menu.md#the-bars-keys)).
- The compositor never sends it. niri refuses a whole config that binds a key twice (`niri validate` names it), and without `allow-inhibiting=false` a fullscreen app that grabs shortcuts keeps the menu key ([niri](niri.md)).

To see what a key does, `?` lists the keys no row shows, and `menu keys` prints every key path. With `menu.keysHint` off the bars leave out `? keys`, but `?` still works.

## The menu opens slowly

The menu opens in about 20 ms on Quickshell 0.3 or later.

- Binding `qs ipc` adds about 50 ms for its own process. Bind the socket's client instead ([A faster client](getting-started.md#a-faster-client)).
- The closed menu stays on niri's overlay layer, so no window covering it can delay an open. `niri msg layers` should list `quick-key-menu` there. A layer rule that moves it to another layer brings the delay back (see [niri](niri.md#why-the-closed-menu-sits-on-the-overlay-layer)).

## The menu opens on the wrong screen

It opens on the output with keyboard focus, as the compositor reports it. Without a backend for your compositor (niri is the one today) it reads the active window's output, and opens on the first screen when no window is active (see [Compositor](compositor.md#backends)).

## The tray shows a checkerboard icon

The app gives its icon by name and no pixmap, and the tray fails to draw it. Solaar does this. The tray's `hide` leaves the app out by its tray id (see [A list in a bar](menu.md#a-list-in-a-bar)).

## A plugin's `file` source misses a write

A file rewritten in place (`>`) can be read while empty, and a second write right after is then missed. Write a temporary file and rename it over the old one (see [Sources](plugins.md#sources)).

## The calendar or tasks say "Not synced"

The day lies outside the range the events file covers (calendarSync writes 62 days back and a year ahead), or no sync has written it yet.

Tasks says it while the file `plugins.tasks.file` names does not exist; the log names the path.

Run calendarSync's sync (`exec.sync`) and read its service's log, `journalctl --user -u quick-key-calendar-sync`. A failed sync also says why under the events (see [calendarSync](calendar.md#calendarsync)).

Next: the [Reference](options.md), every setting, entry field and built-in name.
