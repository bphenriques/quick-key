# Menu

![The menu as four islands, top to bottom: an input, a docked tasks level, the body and the bar](images/anatomy.png)

From the top: the input, a docked level (the tasks), the body and the bar, as `menu.layout = [ "input" { level = "t"; } "body" "bar" ]` lists them. In the body, each row has its key on its left and its status on its right. The bar has its legend on its left and statuses on its right.

## The parts

The chapters use these words one way:

- **Level:** one screen of the menu. The top level shows as the menu opens, and an entry may open a level of its own.
- **Entry:** a key and a label that does something or opens a level.
- **Island:** one panel of the menu. The islands stack up from the screen's edge: an optional input, the body, an optional bar.
- **Body:** the island that draws the level. It holds one thing: the level's entries, or its content, which is a list or a view such as the calendar.
- **Bar:** the island with a level's actions and legend on its left and what you glance at on its right.
- **Legend:** the keys a level takes beyond its rows, named on its bar.
- **Input:** a line of text a level sends to a command, or an action takes ([Input](#input)).
- **Docked level:** a level drawn on an island of its own, beside the level that docks it ([Layout](#layout)).
- **List:** items found at runtime, on digits. An entry's **pins** keep chosen items on their digits.
- **Status:** live state, on the right of a row or in a bar.
- **Action:** something built in, or a plugin's, that an entry runs. Some offer **choices**.
- **Key path:** the keys that reach something from the top level (`a 2`).
- **Plugin:** what adds a status, a list or an action of its own ([Plugins](plugins.md)).
- **Cursor:** the row the arrows are on. `RET` runs it ([The cursor](#the-cursor)).
- **Pair:** two keys on one row that step a value down and up ([Pairs](#pairs)).

An entry that uses most of them:

```nix
{
  key = "a";
  desc = "Audio output";
  status = "sink";    # on the right of its row: the output in use and its volume
  list = "sinks";     # its level lists the outputs, on digits, each with its volume
  submenu = [         # and its actions, on letters
    { key = [ "Left" "Right" ]; desc = "Volume"; action = "sinkVolume"; }
    { key = "m"; desc = "Mute"; action = "sinkMute"; }
    { key = "c"; desc = "Configure..."; icon = "󰘮"; cmd = "pavucontrol"; }
  ];
}
```

![The Audio output level: the outputs on digits, each with its volume, and the level's actions on its bar](images/speakers.png)

This chapter is the model. [Menu in detail](menu-detail.md) has the rules for the edge cases.

## Keys

Letters are actions and digits are list items.

- A letter runs its entry or opens its level.
- A digit picks from a level's list. `M-` (Alt) with the digit opens the item's menu (a tray app's).
- `ESC` goes back.
- `?` lists the keys no row shows. Hints write them Emacs-style (`C-` Ctrl, `M-` Alt, `s-` Super).

By convention, device levels put Power on `p` and Configure... on `c`, and what ends the session takes Shift on its own key (Reboot, Shut down). An entry that opens choices takes any free key (`.` or a letter), its label ending in `...`.

### One key map

The islands on screen hold one key map, with no key on two of them. A key goes to the island that shows it, wherever the cursor is. Under `[ "input" { level = "t"; } "body" "bar" ]`, `2` ticks the second task and `a` opens Audio output as the menu opens. [The check](configuration.md#checking-a-config) refuses [two things on one key](menu-detail.md#one-key-map) on one screen.

### The bar's keys

`Ctrl` reaches the bar of the body's level, wherever the cursor is. What the bar draws follows the cursor. Its keys never do. A bar entry with `key = "c"` runs on `C-c`, and a list in the bar takes `C-1` to `C-9`.

### Pairs

Two keys with a command or action each (`[ "Left" "Right" ]`) share a row, named for what it changes (`Volume`, `Track`). The first key steps down or back: `←→` and `↓↑` go less then more, `↑↓` back then forward, as on a scrolled page. Held, a pair repeats on its level, never into the level it opens. A letter or digit acts once.

### Going back

`ESC` is the one way back, as in a launcher. Each press does the first of these that applies:

1. Clears what you typed.
2. Leaves an input or the bar for its island.
3. Closes the filter or a focused event.
4. Gives the cursor back to the body from a docked level.
5. Returns to the level above.
6. On the top level, closes the menu.

`DEL` only deletes. A level opened on its own, by a shortcut or a key path, counts as the top level.

### From a binding or a script

`menu press "<path>"` runs a key path as typing it would (`"a 2"`, `"Ctrl+x"`), from the top level as the menu opens, whatever the open menu shows ([Bind a key](getting-started.md#bind-a-key)).

- A key that closes the menu ends the path.
- A path that opened the menu closes it after the action it ends on, unless that entry sets `closes = false`.
- A digit is the same item only while it is in `pins`.
- A path runs the same through a docked level (`t 2`), and its keys need no path through it (`2`).

`menu toggleEntry <key>` opens a top-level entry, for a compositor shortcut. The reference lists every [IPC call](options.md#ipc-calls).

## The cursor

The arrows move a cursor over the rows, and past an island's edge onto the next island or the bar. `RET` runs the row under it, and `M-RET` opens an item's menu. Letters and digits act wherever the cursor is, and a key path never moves it.

One island has the cursor: the body as the menu opens, or a docked level once its key or a click gives it the cursor, outlined in the primary colour. The input and the bar are those of the island with the cursor. On the bar, `←→` move across what a click would run ([more](menu-detail.md#the-cursor)).

## What an entry does

One of:

- `cmd`: a shell command.
- `action`: a built-in action, or one of the plugin its level lists (the tasks' `sort`).
- `submenu`, `list` or `view`: a level.

A command closes the menu, as it acts elsewhere; a pair, a toggle (`activeWhen`), every action and a plugin's `activate` keep it open, as they change what it shows. `closes` says otherwise, on an entry that runs a command, an action or a plugin's `activate`. A command that moves focus to another output closes the menu even so, as the keys follow the focus.

### Actions

An action brings its icon and what lights it, and dims while it has nothing to act on (no player).

An action with choices either steps to the next one on its key (`powerProfile`), or opens them on digits (the tasks' `sort`). `cycle = true` or `cycle = false` on its entry picks the other, and the check refuses it on an action without choices. Some choices are toggles (the tasks' `lists`): a digit flips one and they stay open.

Open choices hang beside the level they act on, which keeps drawing, so a pick shows there at once: a sort reorders the tasks. They take the cursor, the digits and the arrows, and the keys beneath dim. A plugin's may preview the one under the cursor, and `ESC` closes them, putting back the one in use. A key path picks the same every time (`t s 2` sorts by priority).

### Levels

`list` adds items found at runtime, on digits. `pins` keeps chosen ones on their digits, dim while absent, their `desc` naming them wherever the menu shows them. The rest follow by name, internal audio first, never by signal or recency. `view = "calendar"` shows the [calendar](calendar.md).

Each of `status`, `list`, `action`, `activeWhen` and `showWhen` takes a built-in name or a plugin's, and `view` a built-in. The reference lists them: [statuses](options.md#statuses) and their fields, [actions](options.md#actions), [lists](options.md#lists), [states](options.md#states) and [views](options.md#views).

## Label, icon, status and format

The label is `desc`, and never changes. The icon is `icon`, or its `status`'s or `action`'s own.

`status` shows live state on the right of the row, or beside the label for an action in its level (Brightness 55%).

`format` picks a status's fields (`"{song}"`), and what follows a `|` stays whole on the right (`"{title}|{when}"`). A built-in status has a format of its own (the volume's is `"{device}|{volume}"`), which an entry's replaces. In a bar, `"{icon}"` shows its icon alone, as it changes, and its value on hover. A plugin's status gives `format` its `text`, `detail` and fields of its own.

`activeWhen` lights an entry of your own. `showWhen` shows a bar entry only while its state is on, its key acting either way: Bluetooth while on, the keyboard layout off the first (`keyboardLayoutOther`).

## Layout

The menu sits at the bottom of the screen, centred. `menu.layout` lists its islands top to bottom, the last against the edge, by default `[ "input" "body" "bar" ]`. It has the body once. Leave out `input` and no level has an input or a filter; leave out `bar` and no level shows its bar, though its keys still act. Nothing moves while a level is open, save a ticked task leaving and a docked list growing as it filters.

An entry's `width`, `columns` and `height` (else `menu.width`, `menu.columns` and `menu.height`) size its level, a height holding the islands above it still as levels change ([Sizes](menu-detail.md#sizes)).

An entry's `layout` is its level's, until `ESC` leaves it. An entry without one opens in the body of the layout showing.

### Docked levels

`{ level = "t"; }` makes the top-level entry on `t` a docked level, drawn on its island, its row leaving the body. `[ "input" { level = "t"; } "body" "bar" ]` keeps your tasks above the top level's rows.

![Seven tasks docked with a limit of five, the cursor on them and the bar reading / 1-5 of 7](images/docked.png)

- It shows only on the level that docks it, and comes back with `ESC` to it.
- A docked list shows up to its `limit` items (nine unset). `/` filters it on up to ten rows, the tenth on `0`, paging to the rest: its legend reads `/ 1-5 of 7`.
- A docked level below the top goes in its own level's `layout` (`layout = [ "input" { level = "e"; } "body" "bar" ];`).

### A bar alone

`layout = [ "bar" ]` leaves a level's body out, for a few keys that keep the screen free (resizing a window, the next wallpaper). Its bar leads with the level's name and status (`Wallpaper sea-sunset`), then its entries, whose keys act as ever. A click runs one, and a click outside the menu reaches the window behind. What it opens goes to the nearest layout with a body ([A bar alone](menu-detail.md#a-bar-alone)).

## Bars

`menu.bar.left`, `center` and `right` are the top level's bar, like Waybar's modules. An entry's `bar` is its level's. Each holds entries and, by name, statuses and plugins (a click calls a plugin's `activate`).

```nix
menu.bar.left = [ { key = "c"; desc = "Calendar"; status = "clock"; view = "calendar"; } ];
menu.bar.right = [ "battery" "spacer" { desc = "Tray"; list = "tray"; limit = 5; } ];
```

The bar shows the bar of the island with the cursor. A docked level has none of its own, so with the cursor on your tasks the bar holds their keys and legend alone.

In a bar, an entry shows its status, else its icon, else its `desc`. A level that shows a list or a view puts its own entries on its bar's left, then its legend, so a list that grows never moves them. Each keeps the room of its widest value, so a changing value never moves what follows. A bar never widens the menu: short of room, it shortens its text, then shows actions by their icons ([A crowded bar](menu-detail.md#a-crowded-bar)).

### A list in a bar

An entry with a `list` shows each item: the tray shows each app's icon, up to its `limit`, and `+N` on `C-0` shows them all. Its `hide` leaves out the apps it names by their tray id (`[ "blueman" ]`). With a `key`, the entry shows as one item instead, opening its level (`{ key = "b"; desc = "Bluetooth"; status = "bluetooth"; list = "bluetooth"; }` on `C-b`).

`"spacer"` adds an empty gap as wide as the one between two items, and `{ spacer = 24; }` one of that many pixels.
`{ group = [ ... ]; }` holds entries and names as a slot does, on an island of its own: that bar alone splits, its actions and the entries between groups on islands too. A group showing nothing leaves none.

## Input

An entry's `input` gives its level a line of text on the input island, sent to its `cmd` as `$1`. `menu.input` gives the top level's, a catch-all.

```nix
{ key = "o"; desc = "Notes"; submenu = [ { key = "e"; desc = "Edit"; cmd = "xdg-open ~/notes.md"; } ];
  input = { desc = "Add a note..."; cmd = ''printf '%s\n' "$1" >> ~/notes.md''; }; }
```

The island shows the input of the island with the cursor. The command reports its own failure (`notify-send`).

An input takes letters only while focused, so keys hold still.

- `TAB` goes to the input of the island with the cursor, then to each other input on screen, then back to the rows. A click focuses an input too.
- `RET` sends and keeps the input focused. `C-S-RET` sends and closes the menu.
- `ESC` clears it, then gives the cursor to its island.
- Unsent text stays until sent or cleared, over closing the menu too.

A plugin's action may take new text in the input too, as Tasks' `add` does ([A new task](tasks.md#a-new-task)).

## Lists and filtering

A level lists up to nine items on fixed digits. A list holding more says so: by a range in the legend (`/ 1-9 of 14`) or by a `+N` item (the tray). An empty list says why.

`/` filters the list in place, as in a pager, keeping the items whose label holds every word typed (`cafe` finds `Café`). Digits pick from the rows shown, `PgDn` and `PgUp` page, and `ESC` clears the filter, then closes it ([Filtering](menu-detail.md#filtering)).

## Mouse

The mouse reaches what the keys do.

- A click runs a row or a bar item. A click outside the menu closes it.
- A right click opens a tray app's menu or, beside the rows, goes back a level.
- A middle click runs a built-in status's toggle (the volume mutes).
- The wheel steps a pair, or the calendar's month ([The mouse](menu-detail.md#the-mouse)).

Next: [Menu in detail](menu-detail.md) for the edge cases, [Calendar](calendar.md) and [Tasks](tasks.md), or [Plugins](plugins.md) to add your own.
