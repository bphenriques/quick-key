# Design

## The idea

quick-key is a which-key style keyboard menu: a key path reaches each row, and its live value sits on its right. Summoned, it is also your bar, with tasks and the calendar one key away.

Its bar takes entries much as Waybar takes modules, so keeping Waybar is your choice. What it shows and does comes from your config.

## Principles

- **Keys hold still.** A key does what the screen shows. Letters act, digits pick; filtering is the one place digits follow the rows shown. A key path from the top (`a 2`) does the same every time, so a compositor binding never drifts. A docked level's letters act while it has the cursor, its digits always, so one list docks at a time. The cursor reaches the same things, never with a different meaning. `ESC` is the one way back.
- **Your config decides.** What the menu shows, in what order and running which command is configuration. Defaults name only standard tools, and a plugin named after a tool names that tool.
- **Layout is predictable.** The menu stacks at the bottom of the screen in the order you list its parts; an action's choices hang beside the part they act on, outside the stack, so opening them moves nothing. Sizes come from your config, never from what is showing, except a list's own level or a bar alone, which fit what they show; nothing moves or resizes while the menu is open, except a ticked task leaving its list and a docked list growing to ten rows while it filters. A bar's centre holds its middle; its sides give way first.
- **Labels hold.** Sentence case. A row's label never changes; what it reports sits on its right. Every row carries an icon. An ellipsis marks what opens choices, a list or an app, is under way, or waits on you. What ends the session takes Shift.
- **State is visible.** The menu shows state, the pop-up shows changes. A value sits on its row's right, in a column; an action's value follows its label. Colour is never the only sign. What cannot run now dims.
- **Plain text, one font, one size.** Emphasis comes from tone, weight and space. Text from apps is shown as written, never as markup. A picture shows only where it is the content (a tray icon, the workspace map), from a local file or drawn by a plugin's bar view, at a size counted in lines.
- **Fast and idle.** A key acts at once and nothing waits on an animation. A closed menu costs nothing.
- **A small core.** The core is what every desktop has. Anything tied to one tool or taste is a plugin, off until listed and held to these principles.

## Nice to have

- The mouse and the wheel reach what the keys do.
- A pop-up for changes made outside the menu (volume, brightness).
- Plugins for one tool: do-not-disturb for mako or dunst, tasks.
- Themes: presets, a theme file, stylix.
- Recipes that show a setup working.

## What we avoid

- Replacing what you already run (see the README's Scope).
- Polling, and anything that ticks while the menu is closed.
- A config check that enforces taste. It refuses only what cannot work: a wrong kind or range, a name that does not exist, two things on one key or a key the menu keeps, a field that does nothing, a command ending in an operator.
- A setting for every case. A new setting replaces or generalises one.
- Keys that change meaning, and layout that moves while open.
- Markup from untrusted text, and anything fetched from the network to draw.

## How the principles are held

They bind the starter menu and the defaults. Your config is yours: it may break a principle of look, layout, labels or order, and the menu draws it as written. No setting polls, moves a key from what it shows or `ESC` from going back, or renders markup. A principle bends for a deliberate choice whose cost is known, never to let an action fail silently.
