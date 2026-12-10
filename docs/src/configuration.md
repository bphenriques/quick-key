# Configuration

Everything is optional. `$XDG_CONFIG_HOME/quick-key/config.json` holds what you change. Settings are grouped by feature, like Waybar's modules (`clock`, `audio`, `battery`, ...), and a plugin's sit under `plugins.<name>`. With Nix, `programs.quick-key.settings` writes the file as given. The [reference](options.md) lists every setting and its default.

```json
{
  "theme": { "name": "nord", "monospaceFont": "JetBrainsMono Nerd Font" },
  "clock": { "format": "%A, %-d%o %B %H:%M" },
  "plugins": { "vpn": { "type": "command", "watch": "my-vpn-status", "activate": "my-vpn-toggle", "show": { "up": { "active": true } } } }
}
```

The shell reloads the file on save. A save that is not JSON (a typo, a write caught halfway) leaves the running config in place, and the menu's top level says so.

What you choose while logged in is kept over a reload or a restart: keep awake, unsent drafts, a list's order, an open conversation.

The clock takes strftime's `%a %A %b %B %d %m %y %Y %H %I %M %p %%`, `%-d` unpadded, and `%o` for the English ordinal (`1st`). It ticks by the minute, so it has no `%S`. The check refuses a code it does not take.

## Sizes

The defaults are a suggested setup. A size in pixels that you leave unset follows `theme.fontSize` (`theme.iconSize`, `menu.width`), so a larger font keeps the proportions. A size you set stays in pixels as given, an entry's `width` included (the starter's too).

The check bounds each value, and the layout keeps every surface within its screen: no margin past a quarter of it, no menu taller, no more columns than its width holds. So no setting breaks the menu or its keys.

`menu.splitBar` draws each bar slot on its own island. The gaps take width, so a crowded bar needs a wider menu.

## Checking a config

`qs -p <the shell's folder>/check.qml` checks `config.json`. A config with nothing wrong prints nothing. Otherwise the check prints every problem at once and exits 1: a setting that does not exist, a value of another kind, a menu entry or plugin that cannot work, a field where it does nothing. Past such a value, it checks the rest as if the value were unset. The shell logs the same findings as it starts.

With Nix, the module runs this check as the configuration builds, so a wrong setting fails the build, not the session. The shell's folder is the package's `share/quick-key`. A plugin linked out of the store (`mkOutOfStoreSymlink`) is beyond the build's reach, so its own settings go unchecked.

Without a display, as in CI or over SSH, run the check with `QT_QPA_PLATFORM=offscreen`.

For a config written by hand or a package of your own, `nix run github:bphenriques/quick-key#check -- config.json` runs the same check on any file, with the `plugins` and `themes` folders beside it, printing each problem. The module does not need it: its build runs the check.

[`config.schema.json`](https://bphenriques.github.io/quick-key/config.schema.json), a JSON Schema published with these docs, suits an editor or a validator such as `check-jsonschema`. The schema holds the structure alone: each setting's kind and bounds, and which fields an entry takes where its place shows in the file. What it cannot see, such as a name that must exist, two things on one key, or a pinned level, only the check finds, so the check is the one to trust. An editor reads the schema for completion and inline errors when the file names it:

```json
{ "$schema": "https://bphenriques.github.io/quick-key/config.schema.json", "theme": { "name": "nord" } }
```

The shell ignores `$schema`.

## Themes

`theme.name` picks a theme: a file of yours, else a shipped preset. A theme holds five colours, and optionally `border`, `bubble`, `bubbleText` and `raised`:

```json
{ "background": "#2e3440", "foreground": "#d8dee9", "primary": "#88c0d0", "alert": "#bf616a", "warning": "#ebcb8b" }
```

- A colour set in `theme` itself wins over the theme's.
- Colours are `#rgb`, `#rrggbb` or `#rrggbbaa`, alpha last as CSS and Waybar write it. One that is not is skipped with a warning.
- Anything that writes the file works: your editor, a matugen or pywal template for colours from the wallpaper ([recipe](recipes.md#colours-from-the-wallpaper)), or, with Nix, `programs.quick-key.themes.<name>`. Saving the file applies it at once.
- A misspelt name logs a warning naming the presets, and fails the build on Nix.

`catppuccin-latte` is the one light preset. Nothing follows the desktop's light or dark preference. To switch, change `theme.name`, or have a script rewrite a theme file, which applies on save.

`raised` sets an action's choices, such as a filter or a sort, apart from the menu beneath: it is their background, where the body and pinned levels keep `background`. Unset, it is the background; the presets set their palette's next shade. Only the background changes, so the outline stays the one sign of the cursor.

`glyphs` overrides any icon by its name in the kit's `Glyphs`, in the shape of its default: one glyph, a list (`batteryLevels`, one per 10%), or a map (`{ "audioDevices": { "headset": "󰋎" } }`).

### stylix

With [stylix](https://github.com/nix-community/stylix), the module themes the shell like one of stylix's own targets. It is on whenever stylix themes every target (`stylix.autoEnable`), else with `stylix.targets.quick-key.enable = true`.

The module writes stylix's colours as a theme named `stylix` (`border` from `base03`), picked unless you name another. It also sets the monospace font and the popups' font size and opacity. Each is a default your own `theme` settings override.

Stylix's popups are opaque by default, which hides the background blur. `stylix.opacity.popups = 0.92` keeps it.

The menu takes stylix's scheme, so a light scheme makes it light, as does `stylix.polarity = "light"` when stylix derives the scheme from the wallpaper.

## Defaults

Unset, the menu is a starter one (audio, network, Bluetooth, music), with the calendar on the clock, and the tray and the session in its bar. Setting `menu.entries` replaces it ([Extend the starter](recipes.md#extend-the-starter)).

Volume, mute, Wi-Fi and Bluetooth power, and playback are built-in actions that need no tool (see [Menu](menu.md)). The rest use standard tools from `PATH`. The Nix module puts them on the shell's `PATH` ahead of the session's, so they resolve the same on every machine:

| Feature | Tool |
|---|---|
| Brightness | the first `/sys/class/backlight` device, `busctl` |
| Bluetooth, when rfkill blocks it | `rfkill` |
| Keep awake | none: Wayland's idle inhibitor, which the compositor holds for every idle daemon |
| Power profiles, where their daemon is | `busctl`, to see it on the system bus |
| Session | `loginctl`, `systemctl` |
| Calendar reminders | `notify-send` |
| Battery warnings | `notify-send` |
| The `ask` plugin's notifications | `notify-send` |

Do-not-disturb (the `dunst` or `mako` plugin, or your own) and display layouts are plugins you list ([Plugins](plugins.md)).

## Pop-ups

`popups.show` lists what pops up as it changes, so another on-screen display can take any of it over.

- A plugin pops up as a pill with its glyph and text on every change of its text. List only plugins that change rarely (not a recording's timer).
- No pop-up shows while a menu or panel is open, since that shows the value itself.
- A pop-up shows on the focused output. Brightness's shows on the panel it lights (`brightness.panel`) while that is a screen, wherever the focus is.

Next: [Menu](menu.md), how levels, islands and keys work.
