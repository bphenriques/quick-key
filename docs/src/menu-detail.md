# Menu in detail

The rules behind [Menu](menu.md)'s edge cases, one each, for when the menu does something you did not expect.

## Keys

- `Ctrl` reaches the bar's keys in an input or a filter too, where its text leaves the key. A list in the bar opens an item's menu on `C-M-1`.
- Holding `Ctrl` for a second lists what it reaches in place of the body, as icons alone cannot say what they run: the bar's keys and each fine step (`C-←→ Volume, fine`).
- Holding `Super` for a second lists each bar entry's `shortcut`, the compositor key bound to it.
- A built-in pair that steps (volume, brightness) steps by 1 with `Ctrl` on its keys (`C-←→`). `?` lists it, and [the check](configuration.md#checking-a-config) refuses another row on that key.
- `Ctrl` and `Alt` may prefix a key in the body (`Ctrl+Left`, as niri writes bindings) where its bar does not take it. A modifier never runs the plain key. Shift only picks the capital letter, and Super stays the compositor's.
- Hints write Shift as the capital letter, symbols for the arrows, `DEL` for Backspace and `ESC` for Escape (`C-←→`, `s-k`).
- `menu toggleEntry <key>` opens the entry in the body or the bar. It closes the menu while what it opened shows (its level, an action's choices), as `ESC` there does. A docked level it gives the cursor, closing the menu if the level has it.
- `menu keys` prints every key path as Markdown.

### One key map

The check refuses two things on one key on one screen:

- two lists (both docked, or one docked on a level that lists);
- a docked level's letter on one of the body's;
- a docked level's row on a bar key with Ctrl;
- a key the view takes, on a row or a docked level.

### The keys no row shows

`?` lists the keys no row of any island shows, where they act:

- holding `Ctrl` or `Super`, while it lists something;
- each docked level's key;
- the arrows, where they move a cursor;
- `RET`, on a menu's rows;
- `M-1`, while an item has a menu;
- `ESC`: Clear while there is text to clear, else Back;
- `TAB` and `C-S-RET`, where an input shows and `TAB` reaches it.

Over open choices it lists only their keys, on their island, so the level beneath stays in sight. On a level of a bar alone, which has no body, they show on an island of their own right above the bar.

A level's `legend` names those of its keys to show in its bar too (`[ "Ctrl+Up" ]`), as which matter is yours to say. The check refuses one on a layout without a bar.

## The cursor

- A docked level takes the cursor by its key on the level that docks it, a click, or an action of its own taking text (`+` from the body). It is then outlined in the primary colour. The body never is, so nothing is outlined as the menu opens.
- The bar holds the actions and legend of the island with the cursor, then its level's left, center and right, so a docked level's bar is its keys alone. `?` lists every key on screen.
- `/` filters a docked list and gives it the cursor, as the filter is typed in the input.
- What a docked level opens (an app's menu) opens in the body. Stepping back puts the cursor back where it was.
- The arrows move the cursor only where the level binds neither key of the pair: on Audio output `←→` step the volume.
- On a list, `↑↓` move over the rows shown, the first press from the item in use. On a menu's rows, `↓↑` move a row and `←→` one entry, as laid out. The first press lands on the first row or the last, or, on an action's choices, moves from the one in use.
- `↑↓` past an island's first or last row move onto the nearest row of the island above or below, or onto the bar, where that island leaves the arrow free too. The cursor never enters an input or a view, and `←→` never cross islands.
- `RET` runs the cursor's row as its key would, a capital's too. On a pair it does nothing, as a click.
- A list's legend names what `RET` does. On a menu's rows `?` does, so the bar holds still.
- A row cut to fit shows whole in hover text above it while the cursor is on it.
- `ESC` back to a level finds the cursor on the row where it was. After a level's own layout, the cursor returns to the island that had it.

### On the bar

- `↓` past the last row of the island above the bar lands on the bar's first item, and `↑` leaves it. The bar stays the bar of the island the cursor came from.
- The cursor lands on what a click runs, left to right: the actions, then each item drawn. It skips a pair (the volume's, which a click never runs) and a status that only shows. An item that cannot run now is dimmed.
- `←→` move along the bar. A row's `←→` pair does nothing while the cursor is there, its key dimmed: on Audio output, the volume steps only while the cursor is on the rows.
- `RET` runs the item as a click does, and `M-RET` opens its menu (a tray app's). `ESC` back from what it opened lands on it again.
- Digits, letters and `Ctrl` keep their targets. A click on an item gives it the cursor too.

## Actions and choices

- What can never run on this machine is not declared. An action's icon shows its state (Wi-Fi off).
- A step through choices runs as any action does, keeping the menu open. A digit in open choices picks one and closes them, or the menu with `closes = true` on its entry.
- `cycle` does nothing on toggles, which the log says once.
- Open choices are a list: rows on digits, drawn and picked as a list level's items.
- They open beside the island of the level they act on, on its right, top edges level, outside the stack, so opening them moves nothing. Where the screen has no room on that side, they stack right above it instead, and the islands above them move up.
- Taller than that level, they run down beside the islands below it, to the screen's margin.
- They are as wide as their entry's `width`, else as their longest label.
- While they are open, nothing beneath, a view included, takes a click or the wheel, so no key reaches two things. `Ctrl` still reaches the bar's keys, and the input stays where it was, its key dimmed.
- A preview follows the cursor, moved by the arrows or the pointer. A key path picks without previewing.
- `ESC` gives the cursor back to the level beneath, or closes the menu when a compositor shortcut opened them. A key path comes back the same way (`t s 2` sorts by priority and comes back).

## Statuses

- A status names its state in words only when it has no value to show, in lowercase but for a name (`off`, `muted`, `Wi-Fi off`), and never for a state its icon or colour already shows.
- A level's state sits on the row that changes it: power in Power's icon.
- A bar entry showing a plugin's status with no `cmd` or `action` activates the plugin, on a click or its key.

## Sizes

- A level's width and columns are never measured from what a level with a body shows, so it holds still.
- Entries flow across, so order decides neighbours. At the top the columns are equal, so values line up. In a level the last column hugs its rows against the right edge.
- `columns = 1` suits a level of three, so none sits alone. Make the menu wider before adding columns or truncating.
- A level is never wider than the screen, whatever it asks. Short of room, text shortens, short values last and icons never.
- A body fits what it shows. `height = 5` makes it as tall as five of its rows, its far side left blank, and taller only for more. A view fits, and a docked level fits its rows.
- A docked level is as wide as its entry's `width`, else `menu.width`. It never shrinks while it shows, its rows staying at the top as a list shortens, save as your own action takes rows out (a ticked task leaving).
- An island with nothing to show (a level without an input, a bar without content) shows empty and holds its place between two that show. At either end it stays out (a level with no keys to show has no bar).

## Layout

- Leave out `input` and a list still shows, its arrows moving, with no query to type.
- An entry without a `layout` opens in the body of the layout showing, or of the nearest it was opened from with a body.
- A docked level in an entry's `layout` names a key of that entry's level (`layout = [ "input" { level = "e"; } "body" "bar" ];`).
- A docked level's `icon`, `activeWhen`, `status`, `format`, `bar`, `layout` and `height` would do nothing, so the check refuses them.

### A bar alone

- Its bar leads with the level's icon, its `desc` and its status's value. Its entries take the place a list level's entries take. No cursor stands on them, a click included.
- It is as wide as its bar, at most `menu.width`, unless its entry's `width` says otherwise, and keeps the widest it has shown.
- A level or an app's menu opened from it opens in the nearest layout it was opened from that has a body. An action's choices stack right above the bar.
- What only the body draws has nowhere to show, so the check refuses it: a `list`, a `view`, `height`, `columns`, a docked level, the input and an entry on a digit. It also refuses a level with no entries, whose bar would show only its name.

## Bars

- A bar holds content (a song, its modes), never a title, except a level of a bar alone, whose name leads it.
- A level with content keeps its entries as rows on a layout without a bar.
- An action with choices keeps the room of its widest from the start, and one toggling several its widest count (`2/3`).
- In a bar, an entry with no status or icon shows its `desc` dimmed. It may do nothing but show its status.
- An entry with both an `icon` and a `format` shows its icon in the colour of what its `format` shows, with a spinner while the status is busy. Its value shows on hover, and beside the icon while that colour warns or where the value is the point (the keyboard layout). So a Sync button stays out of the way until its sync is under way or stale ([Calendar](calendar.md)).
- A state its status's icon already shows takes no text unless the entry has an `icon` or `format` of its own.
- A `showWhen` entry appearing moves what follows it in its slot, so a right slot lists such entries first, and nothing moves.
- A `!` before the state `activeWhen` or `showWhen` names reads its opposite: `!bluetooth` is on while Bluetooth is off.

### A crowded bar

A bar never widens the menu. Short of room, it does these in order:

1. It shortens its text, the longest first and never the clock, so a short value stays whole beside a long one. A cut value shows whole on hover and under the cursor.
2. It shows actions by their icons alone, named with their value on hover, if every action has one; else they keep their labels, which shorten only once the values are short. The value stays while it warns or counts a hidden list.
3. It runs past the menu. The log says how wide the bar needs the menu, the widest legend counted.

With a center, each side does steps 1 and 2 within its half. The center moves aside only when a side's shortest does not fit, and stays aside until the level changes.

Folded to icons, an entry shows a spinner while its status works, and its hover text and `?` name it with its value. A level's `fold = "icons"` folds from the start; its keys act, and `?` names them. The check refuses `fold` where the bar shows none of the level's entries.

### A list in a bar

- The tray shows nine at most.
- Without a key, the entry takes only `desc`, `list`, `limit`, `pins` and `hide`, and the check refuses the rest.
- `hide` suits an app whose state the bar already shows.
- An app's menu has a bar of its own: the app's icon and name, and the submenus opened since (`blueman › Plugins`). Its rows show the icons the app gives its entries.

## Input

- A bar entry and a docked level take an `input` too.
- With no input to show, the island shows its prompt's icon dimmed between two islands that show, and stays out at the layout's end.
- Empty, an entry's `input` shows its `desc`, which ends in `...`, as what waits on you does. An action's prompt shows its syntax instead.
- `S-TAB` goes round the inputs the other way.
- Focused, the input shows its keys on its right.
- The config says where text goes. How the write is done (order, retries, reporting) is the command's, never a new field. A command runs what follows it (`&&`).
- An input writes, never filters.

## Filtering

- The filter takes the level's input, and finds hidden items too, case and accents aside. They show in the rows' place, as many as the level showed, so nothing moves as you type. A docked list grows once to ten rows, or all it has, and back as the filter closes.
- Digits pick from the rows shown and never type.
- A `/` typed first types nothing, so pressing it on a level that opens filtering (the tray's `+N`) filters nothing out.
- `↑↓` move the cursor, starting where it was before the filter opened.
- The rows show a page at a time, the one holding the cursor. `PgDn` shows the next page and `PgUp` the one before, the cursor on its first row.
- `RET` runs the cursor's item as its digit would, and `M-RET` opens its menu.
- While more match than show, the filter's range sits on its right, beside the key that pages to the rest (`PgDn 1-9 of 14`, then `PgUp 10-14 of 14`).
- `ESC` clears the filter, then closes it, and with it a level opened only to filter. The cursor stays on the row its arrows moved to.
- Neither the legend nor `?` offers `/` where it cannot filter: the level binds `/` itself, the list is empty, or the layout has no input.

## What dims

A dimmed key takes no click. Beyond open choices and the bar (above), these dim:

- While an input or a filter takes the text, every key it takes from the rows, the bar and the legend. Those that still act (`ESC`, `TAB`, a filter's digits) stay lit.
- An entry that opens choices while there are none.

## The mouse

- A click outside a level of a bar alone reaches the window behind, the menu staying open.
- A middle click on a row or bar item runs its built-in status's toggle, as the [reference](options.md#statuses) lists it: the volume mutes, Wi-Fi and Bluetooth power off or on, keep awake switches.
- The wheel steps up as a pair's second key. Over a row that opens a level, it steps the pair its status adjusts (Audio output's volume). A command pair there steps only on its own row.
- Resting on an icon in a bar names it.

Next: [Calendar](calendar.md) and [Tasks](tasks.md), the levels that come with the menu.
