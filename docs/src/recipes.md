# Recipes

Short configs for the common shapes, each to adapt. They are written for `programs.quick-key.settings`. A plain `config.json` takes the same keys. `<glyph>` stands for a Nerd Font glyph. What a recipe **needs** goes in `extraPackages`, or on `PATH` without Nix.

## Extend the starter

Each recipe adds to the starter menu. Setting `menu.entries` replaces the starter's entries whole, as setting the bar's left, center or right replaces its items, so begin from the starter's, read from the flake's source:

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

A row that runs a command.

![The Lock row among the menu's](images/run-command.png)

```nix
menu.entries = [
  { key = "l"; desc = "Lock"; icon = "<glyph>"; cmd = "loginctl lock-session"; }
];
```

The menu closes as it runs; `closes = false` keeps it open, for a command you repeat.

### A level of commands

A key that opens a level of commands.

![The Screenshot level, its two commands](images/command-level.png)

```nix
{ key = "s"; desc = "Screenshot"; icon = "<glyph>"; submenu = [
  { key = "s"; desc = "Screen"; icon = "<glyph>"; cmd = "grim"; }
  { key = "r"; desc = "Region..."; icon = "<glyph>"; cmd = ''grim -g "$(slurp)"''; }
]; }
```

**Needs:** `grim`, `slurp`.

### Power and brightness

The power profiles on the digits, the one in use beside the label, and the backlight on `←→`, all built in.

```nix
{ key = "p"; desc = "Power"; icon = "<glyph>"; status = "powerProfile"; list = "powerProfiles"; submenu = [
  { key = [ "Left" "Right" ]; desc = "Brightness"; action = "brightness"; }
]; }
```

**Needs:** power-profiles-daemon or tuned-ppd on the system, for the profiles.

### Open an entry from a compositor key

A compositor key that opens the menu on an entry.

```kdl
// niri
Mod+P { spawn "qs" "-c" "quick-key" "ipc" "call" "menu" "toggleEntry" "d"; }
// niri, from Nix
Mod+P { spawn "${config.programs.quick-key.exec.send}" "menu" "toggleEntry" "d"; }
```

`d` is the entry's key.

### Keep a device on its digit

Your devices on fixed digits from 1, dimmed while absent, so `a 2` is always the headphones.

![The audio output's pins, dimmed while absent](images/pins.png)

```nix
menu.entries = map (entry: if entry.key == "a" then entry // {
  pins = [
    { match = "alsa_output.pci-*"; desc = "Speakers"; }
    { match = "bluez_output.*"; desc = "Headphones"; }
  ];
} else entry) starter.entries;
```

The pins go on the starter's Audio output, so this takes the place of `entries = starter.entries` in [Extend the starter](#extend-the-starter).

### Seek in a song

Ten seconds back or forward on the Music level's `C-←→`, for any MPRIS player.

```nix
menu.entries = map (entry: if entry.key == "m" then entry // {
  submenu = entry.submenu ++ [
    { key = [ "Ctrl+Left" "Ctrl+Right" ]; desc = "Seek"; icon = "<glyph>";
      cmd = [ "playerctl position 10-" "playerctl position 10+" ]; }
  ];
} else entry) starter.entries;
```

**Needs:** `playerctl`.

This takes the place of `entries = starter.entries` in [Extend the starter](#extend-the-starter), and MPD takes `mpc seek -10` and `mpc seek +10` instead.

### Clipboard history

What you copied, a digit putting it back on the clipboard and `M-` with the digit deleting it.

![A clipboard history as a level](images/clipboard.png)

```nix
plugins.clipboard = {
  type = "command";
  read = ''cliphist list | head -n 50 | jq -Rsc '{items: (split("\n") | map(select(length > 0) | {id: ., desc: (split("\t") | .[1:] | join(" ")), icon: "<glyph>", actions: [{key: "d", desc: "Delete", icon: "<glyph>"}]}))}' '';
  # The item comes last, as $1: a function puts it where the pipe needs it.
  select = ''paste() { printf %s "$1" | cliphist decode | wl-copy; }; paste'';
  # Given the item and the action's key, then the list is read again.
  run = ''forget() { printf %s "$1" | cliphist delete; }; forget'';
};
menu.entries = [
  { key = "v"; desc = "Clipboard"; icon = "<glyph>"; list = "clipboard"; }
];
```

**Needs:** `cliphist`, `wl-clipboard`, `jq`.

`/` filters the list as you type.

### niri's windows

Every window by workspace and output: a digit focuses it, `M-` with the digit closes it or sends it to the next monitor.

![niri's windows as a level, each with its workspace and output](images/niri-windows.png)

```nix
plugins.niriWindows = {
  type = "command";
  # Read as the menu opens and after each action: niri's event stream would rebuild it on every title change.
  read = ''
    { niri msg --json workspaces; niri msg --json windows; } | jq -sc '
      (.[0] | map({key: (.id | tostring), value: .}) | from_entries) as $ws
      | {items: .[1] | map(. + {ws: $ws[.workspace_id | tostring]})
        | sort_by(.ws.output, .ws.idx, .layout.pos_in_scrolling_layout)
        | map({id: (.id | tostring), desc: (.title // .app_id), icon: "<glyph>", detail: "\(.ws.name // .ws.idx) on \(.ws.output)", closes: true,
            actions: [{key: "c", desc: "Close", icon: "<glyph>"}, {key: "m", desc: "To the next monitor", icon: "<glyph>", closes: true}]})}' '';
  select = "niri msg action focus-window --id";
  # niri moves only the focused window to the next monitor, so it focuses first.
  run = ''act() { case "$2" in c) niri msg action close-window --id "$1" ;; m) niri msg action focus-window --id "$1" && niri msg action move-window-to-monitor-next ;; esac; }; act'';
};
menu.entries = [
  { key = "w"; desc = "Windows"; icon = "<glyph>"; list = "niriWindows"; }
];
```

**Needs:** `jq`.

The digits follow niri's layout as the menu opens, so a key path into the level is not stable; `/` filters by title.

### A level of niri actions

niri's own actions on keys: the screens off, the workspace to the other monitor, and what a screencast shares.

![The Display level, its niri actions](images/niri-actions.png)

```nix
{ key = "d"; desc = "Display"; icon = "<glyph>"; submenu = [
  { key = "o"; desc = "Screens off"; icon = "<glyph>"; cmd = "niri msg action power-off-monitors"; }
  { key = "m"; desc = "Workspace to the other monitor"; icon = "<glyph>"; cmd = "niri msg action move-workspace-to-monitor-next"; }
  { key = "w"; desc = "Cast this window"; icon = "<glyph>"; cmd = "niri msg action set-dynamic-cast-window"; }
  { key = "s"; desc = "Cast this screen"; icon = "<glyph>"; cmd = "niri msg action set-dynamic-cast-monitor"; }
  { key = "x"; desc = "Cast nothing"; icon = "<glyph>"; cmd = "niri msg action clear-dynamic-cast-target"; }
]; }
```

The cast keys set what a screencast of niri's dynamic target shows: the focused window or screen, or nothing.

### Resize mode

The focused window's size on the arrows, with only a bar on screen ([A bar alone](menu.md#a-bar-alone)), opened from a compositor key.

![The Resize bar over a window](images/resize.png)

```nix
{ key = "d"; desc = "Desktop"; icon = "<glyph>"; submenu = [
  { key = "r"; desc = "Resize"; icon = "<glyph>"; layout = [ "bar" ]; submenu = [
    { key = [ "Left" "Right" ]; desc = "Width"; icon = "<glyph>";
      cmd = [ "niri msg action set-column-width -- -10%" "niri msg action set-column-width -- +10%" ]; }
    { key = [ "Down" "Up" ]; desc = "Height"; icon = "<glyph>";
      cmd = [ "niri msg action set-window-height -- -10%" "niri msg action set-window-height -- +10%" ]; }
    { key = "f"; desc = "Maximize"; icon = "<glyph>"; cmd = "niri msg action maximize-column"; closes = false; }
    { key = "="; desc = "Reset height"; icon = "<glyph>"; cmd = "niri msg action reset-window-height"; closes = false; }
  ]; }
]; }
```

```kdl
// niri
Mod+R { spawn "quick-key-send" "menu" "press" "d r"; }
// niri, from Nix
Mod+R { spawn "${config.programs.quick-key.exec.send}" "menu" "press" "d r"; }
```

Clicks pass through to the windows behind while it is open, and `ESC` leaves. `fold = "icons"` on the level shows its entries by key and icon, and `?` lists the keys.

### Show and hide calendars

Your calendars beside the month on the calendar's `l`, a digit hiding or showing one's events everywhere, until `ESC`.

![The calendars beside the month, one hidden](images/calendars.png)

```nix
menu.bar.left = [ { key = "c"; desc = "Calendar"; status = "clock"; view = "calendar"; submenu = [
  { key = "l"; desc = "Calendars..."; action = "calendars"; }
]; } ];
```

The month stays on its day, so a toggle shows at once. While any is hidden, the entry says how many show (`2/3`). The events file names the calendars ([Calendars](calendar.md#calendars)).

## Status and toggles

### A value beside a label

A row with a value on its right, here the share of the disk in use.

![The disk in use beside Disk usage...](images/disk.png)

```nix
plugins.disk = {
  type = "command";
  read = ''printf '{"detail": "%s"}' "$(df --output=pcent / | tail -1 | tr -d ' ')"'';
};
menu.entries = [
  { key = "d"; desc = "Disk usage..."; icon = "<glyph>"; status = "disk"; cmd = "foot ncdu /"; }
];
```

**Needs:** `foot`, `ncdu`.

A plain line (`42%`) would take the label's place instead of `detail`.

### A night light

A row lit while wlsunset runs, its key turning it on or off.

![Night light lit while it runs](images/night-light.png)

```nix
plugins.nightLight = {
  type = "command";
  read = "systemctl --user is-active wlsunset";
  show.active.active = true;
};
menu.entries = [
  { key = "N"; desc = "Night light"; icon = "<glyph>"; activeWhen = "nightLight";
    cmd = "systemctl --user is-active -q wlsunset && systemctl --user stop wlsunset || systemctl --user start wlsunset; qs -c quick-key ipc call nightLight refresh"; }
];
```

**Needs:** wlsunset as a user service.

A `read` source is read as the menu opens, so the command asks for another read once done; a tool with events gives `watch` instead and needs none.

### Pick one of a few

A few fixed choices on the digits, the one in use lit and shown beside the label.

![Display layouts, Extend lit as the one in use](images/displays.png)

```nix
plugins.displays = {
  type = "command";
  read = "display-layout get";     # prints the id in use
  select = "display-layout set";   # given the item's id
  items = [
    { id = "laptop"; desc = "Laptop only"; icon = "<glyph>"; }
    { id = "external"; desc = "External only"; icon = "<glyph>"; }
    { id = "extend"; desc = "Extend"; icon = "<glyph>"; }
  ];
};
menu.entries = [
  { key = "d"; desc = "Display"; icon = "<glyph>"; status = "displays"; list = "displays"; }
];
```

**Needs:** a `display-layout` script of your own.

### Items that come and go

A list a command prints, here podman's containers, a digit restarting one.

![Containers, each with its status](images/containers.png)

```nix
plugins.containers = {
  type = "command";
  read = ''podman ps --format json | jq -c '{items: map({id: .Names[0], desc: .Names[0], icon: "<glyph>", detail: .Status})}' '';
  select = "podman restart";
};
menu.entries = [
  { key = "c"; desc = "Containers"; icon = "<glyph>"; list = "containers"; }
];
```

**Needs:** `podman`, `jq`.

The state line carries the items when the settings list none.

### Failed systemd units

Your failed user units, a digit restarting one and `M-` with the digit opening its journal, their count in the bar while any has failed.

![Failed units in the menu, two failed in the bar](images/failed-units.png)

```nix
plugins.failedUnits = {
  type = "command";
  read = ''
    systemctl --user --failed --output=json | jq -c '
      {items: map({id: .unit, desc: .unit, icon: "<glyph>", detail: .description,
        actions: [{key: "j", desc: "Journal", icon: "<glyph>", closes: true}]}), empty: "No failed units"}
      + if length > 0 then {value: "failed", text: "\(length) failed"} else {} end' '';
  show.failed = { icon = "<glyph>"; class = "critical"; };
  select = "systemctl --user restart";
  run = ''journal() { foot journalctl --user -e -u "$1"; }; journal'';
};
menu.entries = [
  { key = "f"; desc = "Failed units"; icon = "<glyph>"; list = "failedUnits"; }
];
menu.bar.right = [ "failedUnits" ];
```

**Needs:** `jq`, `foot`.

For system units, drop each `--user`, and the restart asks polkit.

### State a script writes

A script's state in the bar while it has one, alert when it fails.

![A failed backup, alert in the bar](images/backup.png)

```nix
plugins.backup = {
  type = "command";
  file = "backup";   # under $XDG_RUNTIME_DIR
  show.running = { text = "Backing up"; phase = "working"; };
  show.failed = { text = "Backup failed"; phase = "error"; };
};
menu.bar.right = [ "backup" ];
```

The script writes `running` to the file as it starts, then empties it or writes `failed`, and the shell reads each change with nothing running in between ([The state line](plugins.md#the-state-line)).

### Pending updates

The count of pending updates in the bar, in warning past 50, the upgrade on `C-u` or a click.

![63 pending updates in the bar, in warning](images/updates.png)

```nix
{ pkgs, ... }:
{
  # Counted on a timer, so opening never waits on the network; the file is empty at none.
  systemd.user.services.updates.Service = {
    Type = "oneshot";
    ExecStart = toString (pkgs.writeShellScript "updates" ''
      n=$(checkupdates | wc -l)
      if [ "$n" -gt 50 ]; then echo "{\"value\": \"pending\", \"text\": \"$n\", \"class\": \"warning\"}"
      elif [ "$n" -gt 0 ]; then echo "{\"value\": \"pending\", \"text\": \"$n\"}"
      fi > "$XDG_RUNTIME_DIR/updates"
    '');
  };
  systemd.user.timers.updates = {
    Timer = { OnStartupSec = "1min"; OnUnitActiveSec = "1h"; };
    Install.WantedBy = [ "timers.target" ];
  };
}
```

```nix
plugins.updates = {
  type = "command";
  file = "updates";
  show.pending.icon = "<glyph>";
  activate = ''foot sh -c "sudo pacman -Syu; systemctl --user start updates"'';
};
menu.bar.right = [ { key = "u"; desc = "Updates"; status = "updates"; closes = true; } ];
```

The upgrade runs in a terminal, so `closes = true` hides the menu first.

**Needs:** `foot`.

`checkupdates` and `pacman` are Arch's, an example: any command that prints a line per update, and your system's upgrade, take their place.

### A VPN

Tailscale in the bar, a click turning it on or off.

![The VPN connected, in the bar](images/vpn.png)

```nix
plugins.vpn = {
  type = "command";
  read = ''tailscale status --json | jq -r 'if .BackendState == "Running" then "up" else "down" end' '';
  show.up = { icon = "<glyph>"; text = "connected"; active = true; };
  show.down = { icon = "<glyph>"; text = "off"; };
  activate = ''tailscale status --json | jq -e '.BackendState == "Running"' > /dev/null && tailscale down || tailscale up'';
};
menu.bar.right = [ "vpn" ];
```

**Needs:** `tailscale`, `jq`.

For a key, `{ key = "v"; desc = "VPN"; status = "vpn"; }` in its place runs it on `C-v`; a NetworkManager or WireGuard connection takes the same shape over `nmcli`.

### The weather

The sky and the temperature in the bar's centre.

![The weather in the bar's centre, its icon the sky's](images/weather.png)

```nix
plugins.weather = {
  type = "command";
  # wttr.in's symbol for the sky, then the temperature: {"value": "m", "text": "+13°C"}
  read = ''curl -sf 'https://wttr.in/Lisbon?format=%x+%t' | jq -Rc 'split(" ") | {value: .[0], text: .[1]}' '';
  icon = "<cloud>";
  show = { "o".icon = "<sun>"; "m".icon = "<sun behind cloud>"; "/".icon = "<rain>"; "//".icon = "<showers>"; ".".icon = "<showers>"; "*".icon = "<snow>"; };
};
menu.bar.center = [ "weather" ];
```

**Needs:** `curl`, `jq`.

`show` gives wttr.in's [symbols](https://github.com/chubin/wttr.in/blob/master/internal/renderer/oneline/constants.go) their icons, `icon` standing alone with no network; without the place (`wttr.in/?format=...`), wttr.in guesses it from your address.

### An external monitor's brightness

An external monitor's brightness on `←→` in a level of its own, its level and meter beside the label and in a pop-up, as the built-in brightness's.

![The monitor's brightness and its meter beside its row](images/monitor-brightness.png)

```nix
plugins.monitor = {
  type = "command";
  read = ''ddcutil getvcp 10 --brief | awk '{ p = int($4 * 100 / $5); printf "{\"text\": \"%d%%\", \"percentage\": %d}\n", p, p }' '';
};
popups.show = [ "sink" "source" "brightness" "keyboardLayout" "keepAwake" "monitor" ];
menu.entries = [
  { key = "d"; desc = "Monitor"; icon = "<glyph>"; status = "monitor"; submenu = [
    { key = [ "Left" "Right" ]; desc = "Brightness"; icon = "<glyph>"; status = "monitor";
      cmd = [ "ddcutil setvcp 10 - 10; qs -c quick-key ipc call monitor refresh" "ddcutil setvcp 10 + 10; qs -c quick-key ipc call monitor refresh" ]; }
  ]; }
];
```

**Needs:** `ddcutil`, with access to the monitor's I2C bus.

DDC takes a second or so a step, each asking for another read once done, whose change pops up while the menu is closed (the same commands bound in your compositor).

### A focus timer

A 25-minute countdown in the bar, started by `C-f` or a click.

![The timer counting down in the bar](images/focus.png)

```nix
plugins.focus = {
  type = "command";
  file = "focus";
  icon = "<glyph>";
  activate = ''for m in $(seq 25 -1 1); do echo "$m min" > "$XDG_RUNTIME_DIR/focus"; sleep 60; done; : > "$XDG_RUNTIME_DIR/focus"; notify-send "Focus is over"'';
};
menu.bar.center = [ { key = "f"; desc = "Focus"; status = "focus"; } ];
```

The bar counts down from the file and shows the icon alone once the loop empties it.

## The bar

### In the bar

dunst's do-not-disturb in the bar: a bell, struck and lit while paused, a click toggling it.

![dunst paused, its bell struck and lit in the bar](images/dunst.png)

```nix
plugins.dunst = { };
menu.bar.right = [ "dunst" ];
```

**Needs:** `dunst`.

Any `command` plugin shows the same way; for a key, `{ key = "d"; desc = "Do not disturb"; status = "dunst"; }` in its place runs it on `C-d`.

### Text of your own in the bar

The last line a command prints, beside an icon in the bar.

![The uptime in the bar's centre](images/uptime.png)

```nix
plugins.uptime = {
  type = "command";
  read = ''awk '{ printf "up %dd %dh\n", $1 / 86400, $1 % 86400 / 3600 }' /proc/uptime'';
  icon = "<glyph>";
};
menu.bar.center = [ "uptime" ];
```

For text a script writes, give `file` instead ([State a script writes](#state-a-script-writes)).

### A bar as islands

The bar's left, center and right, each on an island of its own. To split only the top level's bar, put its entries in `group`s ([Bars](menu.md#bars)).

![The menu's bar split into islands over the body](images/islands.png)

```nix
menu.splitBar = true;
```

It is still the menu, shown on a key and hidden on `ESC`, so keep Waybar for a bar that is always there, with `theme.besideBars = true` so the menu keeps clear of it.

## The look

### Colours from the wallpaper

A theme from your wallpaper's palette, applied as matugen rewrites it.

![The calendar in colours matugen took from a sunset wallpaper](images/matugen.png)

```json
{ "background": "{{colors.surface.default.hex}}", "foreground": "{{colors.on_surface.default.hex}}", "primary": "{{colors.primary.default.hex}}",
  "alert": "{{colors.error.default.hex}}", "warning": "{{colors.tertiary.default.hex}}", "border": "{{colors.outline_variant.default.hex}}" }
```

**Needs:** `matugen`, or pywal with `{background}`, `{foreground}` and `{color1}` to `{color8}` in the template.

matugen writes it to `$XDG_CONFIG_HOME/quick-key/themes/matugen.json` for `theme.name = "matugen"`, or with Nix, which owns that folder, elsewhere for the theme to link: `xdg.configFile."quick-key/themes/matugen.json".source = config.lib.file.mkOutOfStoreSymlink "${config.xdg.cacheHome}/matugen/quick-key.json";`.

### A look of your own

A preset of your choice, rounder, more see-through and roomier.

![The calendar in tokyo-night, rounder and more see-through](images/look.png)

```nix
theme = {
  name = "tokyo-night";
  radius = 16;
  itemRadius = 8;
  surfaceOpacity = 0.85;
  padding = 18;
};
```

The [reference](options.md) lists the theme's sizes and opacities, each bounded by [the check](configuration.md#checking-a-config).

**Where next?** [Menu](menu.md) for entries and keys, [Plugins](plugins.md) for sources and the state line, [Configuration](configuration.md) for themes, and the [reference](options.md) for every setting.
