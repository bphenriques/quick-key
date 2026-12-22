# Getting started

quick-key needs:

- [Quickshell](https://quickshell.org) 0.3 or later.
- PipeWire.
- A [Nerd Font](https://www.nerdfonts.com) for the icons, named in `theme.monospaceFont`. Without one the icons show as boxes.

niri adds the keyboard layout and output details. On another compositor the rest works (see [Compositor](compositor.md)).

## Install with Nix

Add the flake, pinned to a [release](https://github.com/bphenriques/quick-key/releases). Its notes list what changed in the options.

```nix
{
  inputs.quick-key.url = "github:bphenriques/quick-key/<release tag>";
  inputs.quick-key.inputs.nixpkgs.follows = "nixpkgs";
  inputs.quick-key.inputs.home-manager.follows = "home-manager";
}
```

Leave the tag off to follow `main`. Import the module in home-manager and enable it:

```nix
{ inputs, ... }:
{
  imports = [ inputs.quick-key.homeModules.default ];

  programs.quick-key = {
    enable = true;
    settings.theme.name = "catppuccin-mocha";
  };
}
```

The module runs the shell as a user service, `quick-key`, bound to the Wayland session target and restarted when the configuration changes. A Quickshell config of your own (a bar) runs beside it.

Commands run on the service's `PATH`: `extraPackages` first, then the standard tools the defaults use, then the session's. Put in `extraPackages` what your commands and plugins call by name (`config.services.dunst.package` for the `dunst` plugin).

## Install without Nix

Clone the repository, link the shell into Quickshell's configs, and start it with the session:

```sh
git clone https://github.com/bphenriques/quick-key ~/.local/share/quick-key
ln -s ~/.local/share/quick-key/packages/quick-key ~/.config/quickshell/quick-key
```

```kdl
// niri
spawn-at-startup "qs" "-c" "quick-key"
```

## Bind a key

One key opens the menu:

```kdl
// niri
binds {
    Mod+Space repeat=false allow-inhibiting=false { spawn "qs" "-c" "quick-key" "ipc" "call" "menu" "toggle"; }
}
```

A key path binds the same way, so a binding never drifts from what the menu shows. This one picks the second audio output, as typing `a 2` would ([Keys](menu.md#keys)):

```kdl
Mod+F2 { spawn "qs" "-c" "quick-key" "ipc" "call" "menu" "press" "a 2"; }
```

The reference lists every [IPC call](options.md#ipc-calls).

### A faster client

`qs ipc` starts a Quickshell process of its own, about 50 ms before the menu hears the call. The flake's `quick-key-send` skips that process. It writes its arguments to the shell's socket and prints the answer, and exits 1 with a message when no shell listens:

```kdl
Mod+Space repeat=false allow-inhibiting=false { spawn "quick-key-send" "menu" "toggle"; }
Mod+F2 { spawn "quick-key-send" "menu" "press" "a 2"; }
```

With Nix, its path is the module's `exec.send`: `spawn "${config.programs.quick-key.exec.send}" "menu" "toggle"`.

Any client can write to the socket, `$XDG_RUNTIME_DIR/quick-key-$WAYLAND_DISPLAY.sock`:

- It takes the same `menu` calls, one line each, the argument being the rest of the line (`menu press a 2`).
- It answers with what the call returns (`menu keys` takes many lines) or `error: …`, then closes.
- One shell per display listens. A second answers only `qs ipc`.

## First run

The shell runs without a config. The starter menu holds audio, network, Bluetooth and music. Its bar holds the clock, which opens the calendar on `C-c`, then keep awake, the keyboard layout (with more than one), the battery, the tray and the session.

Press the menu's key. A row's letter runs it, `Ctrl` reaches the bar's keys, `ESC` goes back, and `?` lists the keys no row shows (see [Menu](menu.md)).

## Check and logs

`qs -p <the shell's folder>/check.qml` checks `config.json`. It prints what is wrong and exits 1 (see [Checking a config](configuration.md#checking-a-config)). With Nix it runs as the configuration builds, so a mistake fails the build and never reaches the session.

The shell logs the same findings as it starts, and every warning after. Read them with `journalctl --user -u quick-key` under the module, else in Quickshell's own log (`qs log -c quick-key`).

## First change

Add a row of your own. Setting `menu.entries` replaces the starter's entries, so copy them into `~/.config/quick-key/config.json` first ([Extend the starter](recipes.md#extend-the-starter)). Then append one:

```json
{ "key": "s", "desc": "Screenshot", "icon": "󰹑", "cmd": "grim" }
```

With Nix, the module that configures a tool can add that tool's entries beside it. `lib.mkOrder` keeps the top level in order.

## Next

- [Recipes](recipes.md): short configs to adapt, from a command to a plugin.
- [Configuration](configuration.md): themes, defaults and what is kept.
- [niri](niri.md): the binds and layer rules to add to niri.
- [Plugins](plugins.md): status and actions from any command.
- [Calendar](calendar.md) and [Tasks](tasks.md): the month, the next event in the bar, your tasks docked.
