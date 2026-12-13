# Kit

The kit is what the core's surfaces and the plugins are built from. A plugin that needs something new adds it here first.

Reach for the kit before writing anything that draws. Most of what reads as inconsistent (two words for one state, a gap that differs, a second spinner) is something drawn beside it.

| Need | Take |
|---|---|
| text, a word for a state or a key | `Label`, its words from `Words` |
| a colour, dimming | a `tone` (`Tone`) |
| a size in characters or lines | `Metrics` |
| a glyph, an image or a wait | `Icon` |
| a row to click | `ListItem`, `StatusLine` in it |
| a listed item (a task, a device) | `ListItem` |
| text an action takes (a new task) | the action's `prompt`, typed in the menu's input ([plugins.md](docs/src/plugins.md#prompt)) |
| keys: one, a legend | `KeyHint`, `KeyLegend` |
| arrows over rows, a list or a grid | `Cursor` |
| text to type or send | `TextArea`, `Prompt` |
| a surface the keyboard opens | a `Stack` of `Island`s |
| an outline | `Surface`, `Pill`, `Divider` |
| a drawn bar item (a plugin's `barView`) | shapes one line tall (`Metrics.line`) in `Tone`'s colours, no text but its `tooltip` |

A `Stack` places its islands against the screen's edge. Each `Island` is one surface, whose rows `Cursor` moves over.

## Tone

`alert` is only for what needs attention: critical battery, recording, a failed sync. A state you chose (keep awake, do-not-disturb) is `primary`.

Tone goes to what reports, never to a label beside it. Outlines stay calm in `border`, and tint is for state.

## Text and colour

- **`Label`:** all text, coloured by `tone`: `normal`, `dim`, `primary`, `warning` or `alert`. It is bold when `strong`, for the one to find first (a heading, the clock, the item in use).
- **`Tone`:** the colour of each tone, `dim` being the normal colour at reduced alpha. Also a panel's background, and a tone washed behind something (a track), and a row's highlight in `theme.highlight`'s tone.
- **`Phase`:** work as Rex's Program Status Protocol names it, one vocabulary for every surface: `idle`, `working`, `blocked` on you, `done`, `error`. `of` reads one a source gave, and `tone` draws it (blocked warns, error alerts, done is lit).
- **`Words`:** the words the surfaces share, one per meaning: the one ellipsis, what a key does in a legend, how many of a show-or-hide list show (`shownOf`: `2/3`, nothing while all do), and what an empty list giving no reason says (`emptyList`).
- **`Metrics`:** sizes given in characters, lines or rows.
  - The font's character width (`cell`) and line height (`line`).
  - A glyph's ink width (`glyphWidth`) and its font's line (`glyphLine`).
  - A row's height with its icon (`row`).
  - A one-line prompt's (`prompt`), so its island is as tall as a bar's.
  - The kit's fixed sizes: a row's padding, the gap between columns, a meter, a scroll hint, the pop-up's level.
- **`Glyphs`:** the icon set, Material Design from Nerd Fonts, each an escape (`"\u{F05A9}"`) named after its entry. `glyphs` in the config overrides any by that name (`wifi`, `audioDevices`, `batteryLevels`).
- **`Icon`:** a glyph or an image in the same square, so rows line up.
  - A glyph is centred by its font's line, where Nerd Fonts centre their icons, so it sits level with the text beside it.
  - With `square` off, where it stands in no column (a bar), a glyph is as wide as its ink and meets the padding as a letter does.
  - `recolour` draws an image as drawn, in greys, or as its shape in its tone's colour (`tint`, a symbolic icon only; any other goes grey).
  - `holdsPlace` keeps its square empty without either, where the rows beside it have icons (an app's menu).
  - `busy` puts a wait in its place: the braille dots terminals turn, at their own tempo, still when animations are off.
- **`Swatch`:** a dot, or a bar when stretched, in a colour that is data (a calendar's), dimmed by its tone like the rest.
- **`Clock`:** a date or a time said in `clock.locale`: `time`, `day`, `when`, `recent`, a day's `heading` and a month's `monthHeading` in sentence case, `stale` past `minutes`, a day `moved` by years, months and days, the files' `dayKey` and `minuteKey` and their `parse`. Pure, in `clock.js`, from a given now.

## Rows

- **`StatusLine`:** a row's content, left to right.
  - An icon, an optional title that never changes, then text (bold when `strong`).
  - A detail on the right. Glyphs before it are drawn as icons (a mode, a submenu). A `swatch` dot follows it, and a `dot` one sits between icon and label, close to both. An optional `meter` comes last.
  - With a title the text is a value, right-aligned unless `packed` beside the title, and `valueTone` colours what reports.
  - Squeezed, value and detail keep at least `keeps` (a crowded bar's share for each).
  - Its text names a state (`off`, `muted`) only when there is no value.
- **`ListItem`:** a row with hover, click, right click and wheel, highlighted while `current` (a selected day, an event in focus). It dims itself when disabled. It takes no click while `dim`, its key unable to run now. It shows its `tip` as `Tip` does, and while `current` too when `cut`.
- **`Meter`:** a thin level bar.
- **`ScrollHint`:** a thumb down its parent's side from the top, as long as the `fraction` of a list shown (a docked list past its `limit`), a line at least, in the dim tone. None while all of it shows.
- **`Divider`:** a line between two parts of one content (the calendar's month and events), in the theme's `border`. Never between content and its actions.
- **`Tip`:** names what the pointer rests on (an icon alone), or shows text cut to fit whole, above it, after a moment.
- **`WheelSteps`:** a pointer area that turns the wheel into one step per notch.

## Keys

- **`KeyHint`:** a key in its gutter, never narrower than the key. Primary, or dim while it cannot run now (`dim`: a pair the bar's cursor takes, a letter while an input has the caret).
- **`KeyLegend`:** keys a level takes beyond its rows, on one line on its bar, after a level's own actions.
  - It holds only the keys the state changes, each while it applies. The fixed ones are `?`'s, unless a `legend` names them.
  - Each key shows as `KeyHint` shows it, then what it does in a lowercase word or two (`today`, `terminal...`).
  - An entry with no key (a range nothing pages) shows only its words.
- **`MenuKeys`:** key names as entries declare them (`Ctrl+Left`) and their hints.
  - The gutter a key column takes (`gutter`, a character past a letter).
  - Keys for an app's own menu, keeping letters from the labels its app supplies.
  - `range`, the one legend entry for rows short of all (`/ 1-9 of 14`, `PgDn 1-9 of 14`), on the key that reaches the rest, if any.
- **`Cursor`:** the row the arrows are on, by id, over rows laid out row-major in `columns`. Pure, in `cursor.js`.
  - `↓↑` move a row and `←→` one, only those `free` names (what its owner leaves free).
  - The first press moves from `from` (the item in use), else onto the first row or the last. It stops at the edges.
  - `key` moves it, `atEdge` says whether `↑↓` would leave its rows, and `point` puts it on a row or none.
  - Its owner says what `RET` runs.

## Text to send

- **`TextArea`:** a line of text typed in, plain, with a dim `placeholder` while empty. It scrolls to the cursor. Its keys reach `keyPressed` first.
- **`Prompt`:** a line of text to send.
  - A column as wide as its `key`'s name holds the key, dim, while it waits (`TAB` for a level's input), else a glyph on the column's left edge.
  - Then a `TextArea`, `Metrics.prompt` tall. No key breaks its line.
  - `RET` sends its text (`sent`), in the background with `C-S-RET`, unless `sends` is off (a filter).
  - A click while waiting reaches `tapped`.
  - `keys` is a legend on its right (`picked`), a filter's range among them.
  - `glyphs` and a `swatch` follow it, for what the text says (a new task's priority and list).

## Surfaces

- **`Surface`, `Pill`:** a panel outlined in the theme's `border` and `borderWidth`, or in its `tone` for a state, and a capsule outlined the same (recording). A `raised` one draws in the theme's `raised` colour.
- **`Stack`:** a surface the keyboard opens, the menu or a plugin's.
  - Its `islands` are listed top to bottom, the last against the screen's bottom edge, centred and as wide as `width` lets the screen (`room`).
  - The island marked `cut` gives up what the screen cannot hold past the others. An `empty` one holds its place unless none farther from the edge shows (pure, in `places.js`).
  - One is open at a time, dismissed by a click anywhere else. With `passesClicks` such a click reaches the window beneath instead. The island `focus` names has the keys, and keys it leaves reach `keyPressed`.
  - It has a window per screen, made at start and kept ([A surface's life](#a-surfaces-life)). `screenHeight` is the height its islands stack within.
- **`Island`:** one surface of a `Stack`, `empty` when its content has nothing to show.
  - Its `content` is as wide as its `width` (else the `Stack`'s, or its own with `fits`), with `padding` above and below and the theme's padding plus `inset` on its sides (a row's, so key columns line up).
  - It is at least `minimumHeight` tall. While `holdKey` stays set it is the tallest it has been, its content against the screen's edge when shorter, or at its top with `fromTop`.
  - When `split`, a surface sits behind each item its content lists in `parts` instead (a bar as islands).
  - Its outline is in its `tone`, for a state (the island with the cursor). Whether it is `raised` follows what it is, never the cursor: the menu raises choices, never the body or a docked level.
  - With `beside` naming another island, it hangs on that island's right, top edges level, outside the stack, so nothing else moves, and runs down to the screen's margin. Where the screen has no room there, it stacks in its place in the list (pure, in `places.js`).
  - A click on it reaches `clicked`, a right click `secondaryClicked`.
- **`Panels`:** the surfaces the keyboard opens, as one stack of their owners. The top one shows, `open` covers or brings one back, `back` shows what it covered, and `close` hides them all.
- **`PlacedRegion`:** a blur or input region over an item at a place its holder gives, for an item that what holds it moves (a part of a split island). Empty while the item hides.
- **`Fade`:** fades a surface in and out over `theme.animationDuration`. `loaded` holds a `LazyLoader` until it has faded out. The menu appears and closes at once, since its background blur cannot fade with it and a fade-out would hold the keyboard.

## Pop-ups and pills

- **`OverlayWindow`:** a popup above everything, `edgeMargin` from its screen's edge (`theme.edgeMargin`, no more than a quarter of the screen).
- **`CornerPill`:** a pill in the top-right corner of every screen while `shown`, fading in and out, stacked under the pills already showing. `hovered` and `clicked` are for its pointer.
- **`CornerPills`:** the corner pills on screen, in the order they showed, which is the order they stack in, each as tall as it draws.
- **`Transient`:** shown for a moment on `show()`, held while `held`, ignoring startup's replayed state until `armed`.

## A surface's life

A surface is built once, as the shell starts, and kept, as an app's view loads once and then appears and disappears many times.

- Each `Stack` has a window per screen. Closed, the window is a pixel that takes no input and holds no islands.
- Opening resizes the window on the focused output (`screen`), moves the islands into it and gives it the keys. Nothing is built as it opens, on any screen.
- Closed, the islands sit in no window, so nothing in them draws or lays out, whatever changes.

A view hears its surface appear on its model's signal: `MenuModel.opened` for the menu's, a panel's `shown` turning true for a plugin's. A kit piece, which knows no model, follows its own `visible`. Either way, one pattern:

- What it keeps for itself, a scroll or a caret, it resets as its surface appears, never as it hides.
- What moves runs only while the view is `visible`, which a closed surface makes false: `running: visible` on a timer or an animation, `Behavior { enabled: visible }` on an ease, as the kit's eases and spinner do.
- State lives in a model or a service, fed by events whether anything shows or not. The view only reads it, so it is current the moment it appears.
