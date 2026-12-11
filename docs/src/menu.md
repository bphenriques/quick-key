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
- **Input:** a line of text a level sends to a command or a plugin ([Input](#input)).
- **Docked level:** a level drawn on an island of its own, beside the level that docks it ([Layout](#layout)).
- **List:** items found at runtime, on digits. An entry's **pins** keep chosen items on their digits.
- **Status:** live state, on the right of a row or in a bar.
- **Action:** something built in, or a plugin's, that an entry runs. Some offer **choices**.
- **Key path:** the keys that reach something from the top level (`a 2`).
- **Plugin:** what adds a status, a list or an action of its own ([Plugins](plugins.md)).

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

### A level with content

A level that shows a list or a view puts its own entries on its bar's left, then its legend, so a list that grows never moves them. On a layout without a bar they stay its rows.

Each of these entries holds the widest it gets on the level. Its value sits right after its label and the rest of its room stays empty, so a value that changes width (`running...`) never moves what follows. An action with choices holds the widest of them from the start, and one toggling several holds its widest count (`2/3`).

When the entries do not all fit beside the legend and every one has a glyph, each shows only its key and glyph, as above:

- It shows a spinner while its status works.
- It shows its value while it warns or counts a hidden list (`2/3`), in room held from the start.
- Its tip and `?` name it with its value.

While one has no glyph, all keep their labels and their text shortens instead, so a bar never mixes the two.

The fit counts what the cursor adds to the legend wherever the cursor is, so moving the cursor never changes them. Once folded on a visit, they stay folded until the level changes or the menu opens again, so rows that come and go never unfold them.

A level's `fold = "icons"` decides from the start instead, showing each entry by its key and glyph. Their keys act, and `?` names them. The check refuses `fold` where the bar shows none of the level's entries.

## Keys

Letters are actions and digits are list items.

- A letter runs its entry or opens its level.
- A digit picks from a level's list. `M-` (Alt) with the digit opens an item's own menu (a tray app's).
- `ESC` goes back.
- `?` lists the keys no row shows.

By convention, device levels put Power on `p` and Configure... on `c`, and what ends the session takes Shift on its own key (Reboot, Shut down).

### One key map

The islands on screen hold one key map, with no key on two of them. A key goes to the island that shows it, wherever the cursor is. Under `[ "input" { level = "t"; } "body" "bar" ]`, `2` ticks the second task and `a` opens Audio output as the menu opens.

The check refuses two things on one key on one screen:

- two lists (both docked, or one docked on a level that lists);
- a docked level's letter on one of the body's;
- a docked level's row on a bar key with Ctrl;
- a key the view takes, on a row or a docked level.

### The cursor

One island has the cursor: the body, or a docked level once its key (on the level that docks it) or a click gives it the cursor. The arrows, `RET` and `M-RET` act there, and the other islands show no cursor.

- A docked level with the cursor is outlined in the primary tone. The body never is, so nothing is outlined as the menu opens. The input and the bar mark the cursor themselves, with a caret and a lit stop.
- The input and the bar are those of the island with the cursor. The bar holds that island's actions and legend, then its level's slots, so a docked level's bar is its keys alone. `?` lists every key on screen.
- `/` filters a docked list and gives it the cursor, as the filter is typed in the input.
- What a docked level opens (an item's own menu, `0`) opens in the body. Stepping back puts the cursor back where it was.

On a level whose entries leave the arrows free, they move the cursor:

- On a list, `↑↓` move over the rows shown, the first press from the item in use.
- On a menu's rows, `↓↑` move a row and `←→` one entry, as laid out. The first press lands on the first row or the last, or, on an action's choices, moves from the one in use.
- Each pair of arrows moves only where the level binds neither of its keys.
- The cursor stops at the edges. `↑↓` past an island's first or last row move it onto the nearest row of the island above or below, or onto the bar, where that island leaves the arrow free too. It never enters an input or a view, and `←→` never cross islands.
- `RET` runs the cursor's row as its key would, a capital's too. On a pair it does nothing, as a click. `M-RET` opens an item's own menu.
- A list's legend names what `RET` does. On a menu's rows `?` does, so the bar holds still.
- A row cut to fit shows whole in a tip above it while the cursor is on it, as on hover.
- `ESC` back to a level finds the cursor on the row where it was.

Digits keep their items, and a key path never moves the cursor.

### The cursor on the bar

`↓` past the last row of the island above the bar lands on the bar's first stop, and `↑` leaves it. The bar stays the bar of the island the cursor came from.

- Its stops are what a click runs, left to right: the actions on its left, then each item drawn. A pair is no stop (the volume's, which a click never runs), nor is a status that only shows. A stop that cannot run now is dimmed.
- `←→` move across the stops. A row's `←→` pair yields while the cursor stands there, its key dimmed: on Audio output, the volume steps only while the cursor is on the rows.
- `RET` runs the item as a click does, and `M-RET` opens its own menu (a tray app's). `ESC` back from what it opened lands on it again.
- Digits, letters and `Ctrl` keep their targets.
- A click on an item gives it the cursor too.

### The bar's keys

`Ctrl` reaches the bar of the body's level, wherever the keys are: on a docked level too, and in an input or a filter where its text leaves the key. What the bar draws follows the cursor. Its keys never do.

- A bar entry with `key = "c"` runs on `C-c`.
- A list in the bar takes `C-1` to `C-9`, and `C-M-1` opens an item's own menu.
- Holding `Ctrl` for a second lists what it reaches in place of the body, as icons alone cannot say what they run: the bar's keys and each fine step (`C-←→ Volume, fine`).
- Holding `Super` for a second lists each bar entry's `shortcut`, the compositor key bound to it.

### Pairs

Two keys with a command or action each (`[ "Left" "Right" ]`) share a row, named for what it changes (`Volume`, `Track`).

- The first key steps down or back. `←→` is less then more, or back then forward. `↓↑` is less then more. `↑↓` is back then forward, up going back in time as on a scrolled page.
- A built-in pair that steps (volume, brightness) steps by 1 with `Ctrl` on its keys (`C-←→`), for fine control at quiet levels. `?` lists it, and the check refuses another row on that key.
- Held, a pair repeats on its level, never into the level it opens. A letter or digit acts once.

### Going back

`ESC` is the one way back, as in a launcher. Each press does the first of these that applies:

1. Clears what you typed.
2. Leaves an input or the bar for its island.
3. Closes the filter or a focused event.
4. Gives the cursor back to the body from a docked level.
5. Returns where you came from: the level above, or the panel or input that opened this one.
6. At the root, closes the menu.

It never stops or answers anything. `DEL` only deletes. A level opened on its own, by a shortcut or a key path, is a root.

### Modifiers and hints

`Ctrl` and `Alt` may prefix a key in the body (`Ctrl+Left`, as niri writes bindings) where its bar does not take it. A modifier never runs the plain key. Shift only picks the capital letter, and Super stays the compositor's.

Hints show keys Emacs-style: `C-` Ctrl, `M-` Alt, `s-` Super, Shift as the capital letter, symbols for the arrows, `DEL` for Backspace and `ESC` for Escape (`C-←→`, `s-k`).

### The keys no row shows

`?` lists the keys no row of any island shows, where they act:

- each hold, while it lists something;
- each docked level's key;
- the arrows, where they move a cursor;
- `RET`, on a menu's rows;
- `M-1`, while an item has its own menu;
- `ESC`: Clear while there is text to clear, else Back;
- `TAB` and `C-S-RET`, where an input shows and `TAB` reaches it.

Any key closes the list. Over open choices it lists only their keys, on their island, so the level beneath stays in sight. On a level of a bar alone, which has no body to list them in, they show on an island of their own right above the bar. Every bar but the filter's shows `? keys`, as every surface with such a list shows its key there. With `menu.keysHint` off the bars leave it out and the keys still act.

A level's `legend` names those of its keys to show in its bar too (`[ "Ctrl+Up" ]`), as which matter is yours to say. The check refuses one on a layout without a bar.

### From a binding or a script

The menu's IPC calls reach the same keys ([Bind a key](getting-started.md#bind-a-key)).

`menu press "<path>"` runs a key path as typing it would (`"a 2"`, `"Ctrl+x"`, keys named as entries declare them). It starts from the top level at rest, whatever the open menu shows, so a binding reaches anything the menu does.

- A key that closes the menu ends the path.
- A path that opened the menu closes it after the action it ends on, unless that entry sets `closes = false`.
- A digit is the same item only while it is in `pins`.
- A path runs the same through a docked level (`t 2`), and its keys need no path through it (`2`).

`menu keys` prints every path as Markdown.

`menu toggleEntry <key>` opens a top-level entry, in the body or the bar, for a compositor shortcut. It closes the menu while what it opened shows (its level, an action's choices), as `ESC` there does. A docked level it gives the cursor, closing the menu if the level has it.

`keepAwake toggle` switches keep awake without the menu, and `keepAwake enable` turns it on, for a script.

## What an entry does

One of:

- `cmd`: a shell command.
- `action`: a built-in action ([Built-in names](#built-in-names)), or one of the plugin its level lists (the tasks' `sort`).
- `submenu`, `list` or `view`: a level.

A command closes the menu, as it acts elsewhere; a pair, a toggle (`activeWhen`), every action and a plugin's `activate` keep it open, as they change what it shows. `closes` says otherwise, on an entry that runs a command, an action or a plugin's `activate`. A command that moves focus to another output closes the menu even so, as the keys follow the focus.

### Actions

An action brings its icon, which shows its state (Wi-Fi off), and what lights it. It dims while it has nothing to act on (no player, no adapter). What can never run on this machine is not declared.

An action with choices does one of two things on its key:

- It steps to the choice after the one in use, past the last to the first. `powerProfile` and `keyboardLayout` do. A step runs as any action does, keeping the menu open.
- It opens the choices on digits. A digit picks one and closes them, or the menu with `closes = true` on its entry. A plugin's do (the tasks' `sort`).

`cycle = true` or `cycle = false` on its entry picks the other. The check refuses `cycle` on an action without choices.

Some actions' choices are toggles (the tasks' `lists`). Each row is a checkbox, a digit flips one and the choices stay open. `cycle` does nothing on one, which the log says once.

Open choices are a list: rows on digits, drawn and picked as a list level's items. They open on an island of their own, beside the island of the level they act on, on its right, top edges level. They hang outside the stack, so opening them moves nothing. That level keeps drawing, so a pick shows there at once: a sort reorders the tasks, a hidden list's tasks leave.

- They take the cursor, the digits and the arrows. The keys beneath dim, and nothing beneath, a view included, takes a click or the wheel, so no key reaches two things. `Ctrl` still reaches the bar's keys.
- The input stays where it was, its key dimmed, and an answer shown above it stays.
- A plugin's choices may preview (the tasks' `sort`): the level beneath shows the one the cursor is on, moved by the arrows or the pointer, before a pick. Closing them without a pick puts back the one in use. A key path picks without previewing.
- `ESC` closes them and gives the cursor back to the level beneath, or closes the menu when a compositor shortcut opened them. A key path stays the same (`t s 2` sorts by priority and comes back).
- They are as wide as their entry's `width`, else as their longest label past their icons, at least twelve characters of label and at most a third of `menu.width`. Taller than that level, they run down beside the islands below it, to the screen's margin. The body keeps the rows it had as they opened, while others replace them too: a toggle that leaves fewer leaves space, and a preview that shows more (done tasks) keeps the rest out of sight behind a scroll hint until they close.
- Where the screen has no room on that level's right, they stack right above it instead, and the islands above them move up to make room.

### Levels

`list` adds items found at runtime, on digits. `pins` keeps chosen ones on their digits, dim while absent, their `desc` naming them wherever the menu shows them. The rest follow by name, internal audio first, never by signal or recency.

`view = "calendar"` shows the [calendar](calendar.md).

### Label, icon and status

The label is `desc`, and never changes. The icon is `icon`, or its `status`'s or `action`'s own. The starter gives every row one.

`status` shows live state on the right of the row, or beside the label for an action in its level (Brightness 55%). A status names its state in words only when it has no value to show, in lowercase but for a name (`off`, `muted`, `Wi-Fi off`), and never for a state its icon or tone already shows. A level's state sits on the row that changes it: power in Power's icon.

`format` picks a status's fields (`"{song}"`), and what follows a `|` stays whole on the right (`"{title}|{when}"`). A built-in status has a format of its own (the volume's is `"{device}|{volume}"`), which an entry's replaces.

`activeWhen` lights an entry of your own. A bar entry showing a plugin's status with no `cmd` or `action` activates the plugin, on a click or its key.

## Size

A level is as wide as its entry's `width`, else `menu.width`, except a level of a bar alone, which fits its bar ([A bar alone](#a-bar-alone)). It lays its actions out in its entry's `columns`, else `menu.columns` (`columns = 1` for a level of three, so none sits alone). Neither is measured from what a level with a body shows, so it holds still.

- Entries flow across, so order decides neighbours.
- At the top the columns are equal, so values line up. In a level the last column hugs its rows against the right edge.
- A level is never wider than the screen, whatever it asks. Short of room, text shortens, short values last and icons never.

Make the menu wider before adding columns or truncating.

A level's body fits what it shows. Its entry's `height`, else `menu.height`, gives it at least that many rows (`height = 5`): as tall as five of its rows, its far side left blank, and taller only for more. A body that fits moves what lies farther from the edge as levels change, and a height holds it still. A view fits, and a docked level fits its rows.

## Layout

The menu sits at the bottom of the screen, centred. `menu.layout` lists its islands top to bottom, the last against the edge. By default that is the input, the body, then the bar (`[ "input" "body" "bar" ]`). `[ "body" "input" "bar" ]` puts the input between the body and the bar.

- `menu.layout` has the body, once. A level's own layout may leave it out ([A bar alone](#a-bar-alone)).
- Leave out `input` and no level has an input or a filter. A picker still lists, its arrows moving, with no query to type.
- Leave out `bar` and no level shows its bar, though its keys still act.
- An island with nothing to show (a level without an input, a bar without content) shows empty and holds its place between two that show. At either end it stays out, since nothing lies beyond it (a level with no keys to show has no bar).

A plugin's panel sits where the menu does. Nothing else moves while a level is open.

### Docked levels

`{ level = "t"; }` makes the top-level entry on `t` a docked level, drawn on its island, its row leaving the body. `[ "input" { level = "t"; } "body" "bar" ]` keeps your tasks above the top level's rows.

- A docked level belongs to the level that docks it, as its row did. It shows there only, steps aside on every level opened from it, and comes back with `ESC`.
- It is as wide as its entry's `width`, else `menu.width`. It never shrinks while it shows, its rows staying at the top as a list shortens.
- A docked list shows up to its `limit` items on digits (nine unset). Past that, a thumb on its right shows the share its rows hold, and `0` lists them all in the body.
- Its `icon`, `activeWhen`, `status`, `format`, `bar`, `layout` and `height` would do nothing, so the check refuses them.

### A level's own layout

An entry's `layout` is its level's, as `menu.layout` is the top's. When `ESC` leaves that level, the layout before it comes back, and the cursor returns to the island that had it. An entry without one opens in the body of the layout showing, or of the nearest it was opened from with a body.

A docked level in an entry's `layout` names a key of that entry's level. So a docked level below the top is declared in its own level's `layout` (`layout = [ "input" { level = "e"; } "body" "bar" ];`).

### A bar alone

`layout = [ "bar" ]` leaves a level's body out, for a few keys that keep the screen free (resizing a window, the next wallpaper). Its bar leads with the level's name: its icon, its `desc` and its status's value (`Wallpaper sea-sunset`). Its entries follow as the bar's actions, where a list level's go, and their keys act as ever. No cursor stands on them; a click runs one.

- It is as wide as all its bar shows (its name, entries, legend and any `bar` items), at least twelve characters and at most `menu.width`, unless its entry's `width` says otherwise. The bar keeps the widest it has shown, and its status's value the room of the widest value, so a changing value never resizes the bar or moves what follows.
- A level, picker or item menu opened from it opens in the nearest layout it was opened from that has a body. An action's choices stack right above the bar.
- What only the body draws has nowhere to show, so the check refuses it: a `list`, a `view`, `height`, `columns`, a docked level, the input and an entry on a digit. It also refuses a level with no entries, whose bar would show only its name.

## Bars

`menu.bar.left`, `center` and `right` are the top level's bar, like Waybar's modules. An entry's `bar` is its level's, with the same slots. A slot holds entries and, by name, statuses and plugins (a click calls a plugin's `activate`). A bar holds content (a song, its modes), never a title, except a level of a bar alone, whose name leads it ([A bar alone](#a-bar-alone)).

```nix
menu.bar.left = [ { key = "c"; desc = "Calendar"; status = "clock"; view = "calendar"; } ];
menu.bar.right = [ "battery" "spacer" { desc = "Tray"; list = "tray"; limit = 5; } ];
```

The bar island shows the bar of the island with the cursor. A docked level has none of its own, so with the cursor on your tasks the bar holds their keys and legend alone, and the clock and the rest come back with the cursor. The bar shows empty only while no island the cursor may be on has anything for it, so moving the cursor never adds or removes it.

### A crowded bar

A bar never widens the menu. Short of room, it does these in order:

1. It shortens its text, the longest first and never the clock, so a short value stays whole beside a long one. A cut value shows whole on hover and under the cursor.
2. It shows actions by their glyphs alone, named with their value on hover, if every action has one; else they keep their labels, which shorten as text does. The value stays while it warns or counts a hidden list.
3. It runs past the menu. The log says how wide the bar needs the menu, the widest legend counted.

### An entry in a bar

In a bar, an entry shows its status, else its icon, else its `desc`, dimmed. It may do nothing but show its status.

A state its status's glyph already shows takes no text there (Bluetooth off), unless the entry has an `icon` or `format` of its own. With both, it shows its icon in the tone of what its `format` shows, with a spinner while the status is busy. Its value shows on hover, and beside the icon while that tone warns or where the value is the point (the keyboard layout). So a Sync button stays out of the way until its sync is under way or stale ([Calendar](calendar.md)).

### A list in a bar

An entry with a `list` shows each item. The tray shows each app's icon, up to its `limit` (nine at most). Past that, `+N` on `C-0` shows them all on a level of their own. Without a key it takes only `desc`, `list`, `limit`, `pins` and `hide`, and the check refuses the rest.

- With a `key` the entry shows as one item instead, opening its level (`{ key = "b"; desc = "Bluetooth"; status = "bluetooth"; list = "bluetooth"; }` on `C-b`).
- Its `hide` leaves out the apps it names by their tray id (`[ "blueman" ]`), for one whose state the bar already shows.
- An app's own menu has a bar of its own: the app's icon and name, and the submenus opened since (`blueman › Plugins`). Its rows show the icons the app gives its entries.

### Spacers

`"spacer"` in a slot adds an empty gap as wide as the one between two items, and `{ spacer = 24; }` one of that many pixels. It draws nothing, takes no key and no cursor, never changes width, and counts in the width the bar needs.

### Dates and times

Dates and times are said one way everywhere, in `clock.locale`:

- a time as the locale writes it (14:30, 2:30 PM);
- a day as yesterday, today or tomorrow, its weekday within the coming week, else its date (3 Nov), with its year when not this one.

Short names are cut to three letters where that still tells them apart (Sep, not Sept). Only dates and times follow the locale. The shell's own words, today and tomorrow among them, stay English.

## Input

An entry's `input` gives its level a line of text on the input island. A bar entry and a docked level take one too. `menu.input` gives the top level's, a catch-all for what belongs to no level (`menu.input = { desc = "Ask..."; plugin = "assistant"; }`).

```nix
{ key = "o"; desc = "Notes"; submenu = [ { key = "e"; desc = "Edit"; cmd = "xdg-open ~/notes.md"; } ];
  input = { desc = "Add a note..."; cmd = ''printf '%s\n' "$1" >> ~/notes.md''; }; }
```

The island shows the input of the island with the cursor. With none, it shows its prompt's glyph dimmed. Empty, an input shows its `desc`, which ends in `...`, as what waits on you does; `{title}` there names the plugin it gives the text to.

### Its keys

An input takes letters only while focused, so keys hold still.

- `TAB` goes to the input of the island with the cursor, then to each other input on screen top to bottom, then back to the rows it left. `S-TAB` goes the other way round. A click focuses an input too.
- `RET` sends and keeps the input focused. `C-S-RET` sends and closes the menu.
- `ESC` clears it, then gives the cursor to its island.
- Unsent text stays until sent or cleared, over closing the menu too.

Focused, the input shows its keys on its right. While it or a filter has the caret, every key it takes from the rows, the bar and the legend dims and takes no click, as any dimmed key. Those that still act (`ESC`, `TAB`, a filter's digits) stay lit.

### Where the text goes

The text goes to `cmd` as `$1`, else to `plugin`, else to the plugin the level lists. The config says where text goes. How the write is done (order, retries, reporting) is the command's, never a new field. Tasks take a new one in a row of their own ([A new task](tasks.md#a-new-task)).

- What a plugin makes of the text shows on the input island until done. The island never shrinks within the visit.
- `context` is what a plugin is told beside each message, on a line of its own. The conversation shows the text as typed. Word it as where the text comes from, not as an order, since a reply to the agent's question carries it too.
- `after` runs, given nothing, once the write is done: `cmd` exiting 0, Ask answering.
- A command reports its own failure (`notify-send`).

An input writes, never filters. Put an agent's input only on a level showing what it changes:

```nix
{
  key = "c"; desc = "Calendar"; status = "clock"; view = "calendar";
  input = {
    desc = "Add an event..."; plugin = "assistant"; after = "calendar-sync";
    context = "From the menu's Calendar input: an event to add, or an answer to your question";
  };
}
```

### An input given to Ask

Given to [Ask](ask.md), the input's island is the working area and the body the committed one.

- The turn shows above the prompt: what you sent as a bubble on the right, the answer as text on the left, with a spinner while it works. Then the level redraws with what happened.
- The island starts at a line each and grows away from the screen's edge. It never shrinks within the visit, until `C-l` starts a new conversation and takes it back to a line, as a level opening would.
- The prompt says what `RET` does next: "Reply...", nothing while it works, its own label after a failure.
- While you stay on the level, the next send continues the conversation, whichever island has the cursor. Leaving or closing ends it.
- An answer the island cannot hold (past three lines, a table, an image, an approval) opens the whole conversation in Ask, and `ESC` there comes back. A click on the turn opens it too, where `C-C` copies the answer.
- A failure shows in alert, what you sent faded and given back, selected: `RET` retries it, typing replaces it.
- `C-S-RET` leaves the answer to a notification.

## Mouse

The mouse reaches what the keys do.

- A click runs a row or a bar item. A click outside the menu closes it, but on a level of a bar alone it reaches the window behind, the menu staying open.
- A right click opens a tray app's menu or, beside the rows, goes back a level.
- A middle click on a row or bar item runs its built-in status's toggle, as the [reference](options.md#statuses) lists it: the volume mutes, Wi-Fi and Bluetooth power off or on, keep awake switches.
- The wheel steps a pair (volume, brightness), up as its second key, or the calendar's month. Over a row that opens a level, it steps the pair its status adjusts (Audio output's volume). A command pair there steps only on its own row.
- Resting on an icon in a bar names it.

## Built-in names

Each of `status`, `list`, `action` and `activeWhen` takes a built-in name or a plugin's, and `view` a built-in. The reference lists them, generated from the shell: [statuses](options.md#statuses) and their fields, [actions](options.md#actions), [lists](options.md#lists), [states](options.md#states) for `activeWhen`, and [views](options.md#views). A plugin's status gives `format` its `text`, `detail` and fields of its own.

What the reference's one line each leaves out:

- **Audio.** A digit on `streams` picks the app `streamVolume` and `streamMute` change, the first until you pick. The starter gives them Left and Right. The wheel over a device or an app changes its own volume. Where `audio.max` allows past 100%, a volume's meter is full at `audio.max`, and a step up never lowers a volume set past it elsewhere.
- **Network.** The Wi-Fi list scans for networks while it is open, and a network or device shows a spinner as it connects or disconnects. The network's glyph follows the signal. Behind a captive portal or with no internet it warns, `internet` saying so. The `wifi` action dims while a hardware switch blocks the radio.
- **Music.** It follows `music.player`, else the player playing, else the last that played. A stream that packs song and artist into its title (some radios send an XML document) is split by `music.titleMatch`, since MPRIS leaves no glue to do it in. The starter's Music level shows the song in its bar, `no song playing` while its rows dim with no player.
- **Power profiles.** Power saver, balanced, and performance where the machine has it, are offered only where their daemon, power-profiles-daemon or tuned-ppd, is on the system bus, which `daemons.list` reads as the menu opens. Without it the action dims, the list says so and the status shows nothing.
- **Load and memory.** `load` and `memory` are read from `/proc` as the menu opens, so they hold still while it is open and cost nothing while it is closed.

## Lists

A level lists up to nine items on fixed digits. A list holding more than it shows says so: by a range in the legend (`/ 1-9 of 14`), by its count on a docked list's `0` (`0 all 14`), or by a `+N` item in a slot of icons (the tray). An empty list says why: off, or nothing found.

### Filtering

`/` filters the list in place, as in a pager or a browser. The filter takes the level's input and keeps the items whose label holds every word typed, case and accents aside (`cafe` finds `Café`), hidden ones too. They show in the rows' place, as many as the level showed, so nothing moves.

While filtering:

- Digits pick from the rows shown and never type.
- A `/` typed first types nothing, so the habit of pressing it on a level that opens filtering (`0`) filters nothing out.
- `↑↓` move the cursor, starting where it was at rest.
- The rows show a page at a time, the one holding the cursor. `PgDn` shows the next page and `PgUp` the one before, the cursor on its first row.
- `RET` runs the cursor's item as its digit would, and `M-RET` opens its own menu.
- The legend names the digits by the verb their rows share (`1-4 tick`), else `pick`.
- While more match than show, the filter's range sits on its right, beside the key that pages to the rest (`PgDn 1-9 of 14`, then `PgUp 10-14 of 14`).
- `ESC` clears the filter, then closes it, and with it a level opened only to filter. The cursor stays on the row its arrows moved to.

Neither the legend nor `?` offers `/` where it cannot filter: the level binds `/` itself, the list is empty, or the layout has no input. A docked list's `0` still opens all of it.

A level's other pickers take any free key (`.` or a letter), their labels ending in `...`.

Next: [Calendar](calendar.md), [Tasks](tasks.md) and [Ask](ask.md), the levels that come with it, or [Plugins](plugins.md) to add your own.
