# Recipes

Short configs for the common shapes, each to adapt. They are written for `programs.quick-key.settings`; a plain `config.json` takes the same keys. `<glyph>` stands for a Nerd Font glyph.

## Extend the starter

Each recipe adds to the starter menu. Setting `menu.entries` replaces the starter's entries whole, as setting a bar slot replaces its items, so begin from the starter's, read from the flake's source:

```nix
{ inputs, lib, ... }:
let
  starter = (lib.importJSON "${inputs.quick-key}/packages/quick-key/menu.json").menu;
in
{
  programs.quick-key.settings.menu = {
    entries = starter.entries;
    bar.right = starter.bar.right;
  };
}
```

A recipe's entries and bar items then join them from any module, in the order `lib.mkOrder` gives. Without Nix, copy [`menu.json`](https://github.com/bphenriques/quick-key/blob/main/packages/quick-key/menu.json) to `~/.config/quick-key/config.json` and add each recipe's entries to its `menu.entries`, its bar items to `menu.bar`.

## The menu

### Run a command

```nix
menu.entries = [
  { key = "l"; desc = "Lock"; icon = "<glyph>"; cmd = "loginctl lock-session"; }
];
```

The menu closes as it runs; `keepOpen = true` keeps it open, for a command you repeat.

### A level of commands

```nix
{ key = "s"; desc = "Screenshot"; icon = "<glyph>"; submenu = [
  { key = "s"; desc = "Screen"; icon = "<glyph>"; cmd = "grim"; }
  { key = "r"; desc = "Region..."; icon = "<glyph>"; cmd = ''grim -g "$(slurp)"''; }
]; }
```

### Power and brightness

```nix
{ key = "p"; desc = "Power"; status = "powerProfile"; list = "powerProfiles"; submenu = [
  { key = [ "Left" "Right" ]; desc = "Brightness"; action = "brightness"; }
]; }
```

Both are built in, so neither needs a command: the profiles take the digits, the one in use shown beside the label, and `←→` step the backlight as they step the volume.

### Open an entry from a compositor key

```kdl
// niri
Mod+P { spawn "qs" "-c" "quick-key" "ipc" "call" "menu" "toggleEntry" "d"; }
```

`d` is the entry's key. With Nix, `Mod+P { spawn "${config.programs.quick-key.exec.send}" "menu" "toggleEntry" "d"; }`.

### Keep a device on its digit

`pins` go on the starter's Audio output, so this takes the place of `entries = starter.entries` in [Extend the starter](#extend-the-starter):

```nix
menu.entries = map (entry: if entry.key == "a" then entry // {
  pins = [
    { match = "alsa_output.pci-*"; label = "Speakers"; }
    { match = "bluez_output.*"; label = "Headphones"; }
  ];
} else entry) starter.entries;
```

Pins take the digits from 1, dimmed while absent, so `a 2` is always the headphones.

### Clipboard history

```nix
plugins.clipboard = {
  type = "command";
  read = ''cliphist list | head -n 50 | jq -Rsc '{items: (split("\n") | map(select(length > 0) | {id: ., label: (split("\t") | .[1:] | join(" "))}))}' '';
  # The item comes last, as $1: a function puts it where the pipe needs it.
  select = ''paste() { printf %s "$1" | cliphist decode | wl-copy; }; paste'';
};
menu.entries = [
  { key = "v"; desc = "Clipboard"; icon = "<glyph>"; list = "clipboard"; }
];
```

`/` filters the list as you type; `cliphist` and `wl-clipboard` go in `extraPackages`.

### niri's windows

```nix
plugins.niriWindows = {
  type = "command";
  read = ''
    { niri msg --json workspaces; niri msg --json windows; } | jq -sc '
      (.[0] | map({key: (.id | tostring), value: .}) | from_entries) as $ws
      | {items: .[1] | map(. + {ws: $ws[.workspace_id | tostring]})
        | sort_by(.ws.output, .ws.idx, .layout.pos_in_scrolling_layout)
        | map({id: (.id | tostring), label: (.title // .app_id), icon: "<glyph>", detail: "\(.ws.name // .ws.idx) on \(.ws.output)", closes: true,
            actions: [{key: "c", desc: "Close", icon: "<glyph>"}, {key: "m", desc: "To the next monitor", icon: "<glyph>", closes: true}]})}' '';
  select = "niri msg action focus-window --id";
  # niri moves only the focused window to the next monitor, so it focuses first.
  run = ''act() { case "$2" in c) niri msg action close-window --id "$1" ;; m) niri msg action focus-window --id "$1" && niri msg action move-window-to-monitor-next ;; esac; }; act'';
};
menu.entries = [
  { key = "w"; desc = "Windows"; icon = "<glyph>"; list = "niriWindows"; }
];
```

![niri's windows as a level, each with its workspace and output](images/niri-windows.png)

A digit focuses its window, and `M-` with the digit opens its menu: close it, or send it to the next monitor. The digits follow niri's layout as the menu opens, so a key path into the level is not stable; `/` filters by title. The list is read as the menu opens and after each action: niri's event stream would rebuild it on every title change while the menu is closed. An item takes a glyph, not the app's icon.

## Status and toggles

### A value beside a label

```nix
plugins.load = {
  type = "command";
  read = ''printf '{"detail": "%s"}' "$(cut -d' ' -f1 /proc/loadavg)"'';
};
menu.entries = [
  { key = "p"; desc = "Processes..."; status = "load"; cmd = "foot btop"; }
];
```

`detail` sits on the right of the label. A plain line (`0.42`) would take the label's place instead.

### A toggle that lights

```nix
plugins.nightLight = {
  type = "command";
  read = "systemctl --user is-active wlsunset";
  show.active.active = true;
};
menu.entries = [
  { key = "N"; desc = "Night light"; icon = "<glyph>"; activeWhen = "nightLight"; keepOpen = true;
    cmd = "systemctl --user is-active -q wlsunset && systemctl --user stop wlsunset || systemctl --user start wlsunset; qs -c quick-key ipc call nightLight refresh"; }
];
```

A `read` source is read as the menu opens, so the command asks for another read once it is done. A tool with events needs none: give it as `watch`.

### Pick one of a few

```nix
plugins.displays = {
  type = "command";
  read = "display-layout get";     # prints the id in use
  select = "display-layout set";   # given the item's id
  items = [
    { id = "laptop"; label = "Laptop only"; icon = "<glyph>"; }
    { id = "external"; label = "External only"; icon = "<glyph>"; }
    { id = "extend"; label = "Extend"; icon = "<glyph>"; }
  ];
};
menu.entries = [
  { key = "d"; desc = "Display"; status = "displays"; list = "displays"; }
];
```

The items take the digits; the one the source names is lit, and is what the entry shows.

### Items that come and go

```nix
plugins.containers = {
  type = "command";
  read = ''podman ps --format json | jq -c '{items: map({id: .Names[0], label: .Names[0], detail: .Status})}' '';
  select = "podman restart";
};
menu.entries = [
  { key = "c"; desc = "Containers"; icon = "<glyph>"; list = "containers"; }
];
```

The state line carries the items when the settings list none.

### State a script writes

```nix
plugins.backup = {
  type = "command";
  file = "backup";   # under $XDG_RUNTIME_DIR
  show.running = { text = "Backing up"; phase = "working"; };
  show.failed = { text = "Backup failed"; phase = "error"; };
};
menu.bar.right = [ "backup" ];
```

The script writes `running` to the file as it starts, then empties it, or writes `failed`; the shell reads it on every change, with nothing running in between. The bar shows the text only while the file holds a state, and `error` turns it alert ([The state line](plugins.md#the-state-line)).

### A VPN

```nix
plugins.vpn = {
  type = "command";
  read = ''tailscale status --json | jq -r 'if .BackendState == "Running" then "up" else "down" end' '';
  show.up = { glyph = "<glyph>"; text = "connected"; active = true; };
  show.down = { glyph = "<glyph>"; text = "off"; };
  activate = ''tailscale status --json | jq -e '.BackendState == "Running"' > /dev/null && tailscale down || tailscale up'';
};
menu.bar.right = [ "vpn" ];
```

A click on it in the bar toggles it. For a key, give it one: `{ key = "v"; desc = "VPN"; status = "vpn"; }` in a bar runs it on `C-v`. A NetworkManager or WireGuard connection is the same shape: `read` from `nmcli -g GENERAL.STATE connection show wg0`, toggle with `nmcli connection up` and `down`.

### The weather

```nix
plugins.weather = {
  type = "command";
  # wttr.in's symbol for the sky, then the temperature: {"value": "m", "text": "+13°C"}
  read = ''curl -sf 'https://wttr.in/Lisbon?format=%x+%t' | jq -Rc 'split(" ") | {value: .[0], text: .[1]}' '';
  glyph = "<cloud>";
  show = { "o".glyph = "<sun>"; "m".glyph = "<sun behind cloud>"; "/".glyph = "<rain>"; "//".glyph = "<showers>"; ".".glyph = "<showers>"; "*".glyph = "<snow>"; };
};
menu.bar.center = [ "weather" ];
```

![The weather in the bar's centre, its glyph the sky's](images/weather.png)

Read as the menu opens. `show` picks the glyph by the sky, and its other [symbols](https://github.com/chubin/wttr.in/blob/master/internal/renderer/oneline/constants.go) take `glyph`; with no network, `glyph` shows alone until the next read. Leave the place out (`wttr.in/?format=...`) for wttr.in to guess it from your address.

### An external monitor's brightness

```nix
plugins.monitor = {
  type = "command";
  read = ''ddcutil getvcp 10 --brief | awk '{ printf "{\"text\": \"%s%%\"}\n", $4 }' '';
};
menu.entries = [
  { key = [ "Left" "Right" ]; desc = "Monitor brightness"; icon = "<glyph>"; status = "monitor"; keepOpen = true;
    cmd = [ "ddcutil setvcp 10 - 10; qs -c quick-key ipc call monitor refresh" "ddcutil setvcp 10 + 10; qs -c quick-key ipc call monitor refresh" ]; }
];
```

DDC is slow, a second or so a step; each step asks for another read once it is done, as the night light does.

### A focus timer

```nix
plugins.focus = {
  type = "command";
  file = "focus";
  glyph = "<glyph>";
  activate = ''for m in $(seq 25 -1 1); do echo "$m min" > "$XDG_RUNTIME_DIR/focus"; sleep 60; done; : > "$XDG_RUNTIME_DIR/focus"; notify-send "Focus is over"'';
};
menu.bar.center = [ { key = "f"; desc = "Focus"; status = "focus"; } ];
```

![The timer counting down in the bar](images/focus.png)

`C-f`, or a click, starts 25 minutes. The bar counts them down from the file, and shows the glyph alone once the loop empties it.

## The bar

### In the bar

```nix
plugins.dunst = { };
menu.bar.right = [ "dunst" ];
```

A plugin in a bar shows its glyph, lit while active; a click calls its `activate`. Any `command` plugin works the same. For a key, give it one: `{ key = "d"; desc = "Do not disturb"; status = "dunst"; }` in a bar runs it on `C-d`.

### Text of your own in the bar

```nix
plugins.uptime = {
  type = "command";
  read = ''awk '{ printf "up %dd %dh\n", $1 / 86400, $1 % 86400 / 3600 }' /proc/uptime'';
  glyph = "<glyph>";
};
menu.bar.center = [ "uptime" ];
```

![The uptime in the bar's centre](images/uptime.png)

The last line a command prints is the text beside the glyph. For text a script writes, give `file` instead ([State a script writes](#state-a-script-writes)).

### A bar as islands

```nix
menu.splitBar = true;
```

![The menu's bar split into islands over the body](images/islands.png)

Each of the bar's slots sits on an island of its own. It is still the menu: it shows on a key and hides on `ESC`, so it does not replace a bar that is always there. Keep waybar for that, with `theme.besideBars = true` so the menu keeps clear of it. A bar at the top or down a side, or one that sizes itself to what it shows, is not on offer: a level keeps the bottom edge and its width.

## The look

### Colours from the wallpaper

A tool that writes a theme file is a theme: matugen's template is the shipped theme's keys filled from its palette.

```json
{ "background": "{{colors.surface.default.hex}}", "foreground": "{{colors.on_surface.default.hex}}", "primary": "{{colors.primary.default.hex}}",
  "alert": "{{colors.error.default.hex}}", "warning": "{{colors.tertiary.default.hex}}", "border": "{{colors.outline_variant.default.hex}}" }
```

matugen writes it to `$XDG_CONFIG_HOME/quick-key/themes/matugen.json`, `theme.name = "matugen"` picks it, and its colours apply as the file changes, nothing reloading. With Nix, which owns that folder, matugen writes elsewhere and the theme links to it, so the build knows it: `xdg.configFile."quick-key/themes/matugen.json".source = config.lib.file.mkOutOfStoreSymlink "${config.xdg.cacheHome}/matugen/quick-key.json";`. pywal works the same way, its template using `{background}`, `{foreground}` and `{color1}` to `{color8}`.

### A look of your own

```nix
theme = {
  name = "tokyo-night";
  radius = 16;
  itemRadius = 8;
  surfaceOpacity = 0.85;
  padding = 18;
};
```

![The calendar in tokyo-night, rounder and more see-through](images/look.png)

The [reference](options.md) lists the theme's sizes and opacities, each bounded by the check.
