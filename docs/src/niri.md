# niri

What to add to niri's `config.kdl` for quick-key, checked with `niri validate` on niri 26.04.

## Keys

```kdl
binds {
    Mod+Space repeat=false allow-inhibiting=false { spawn "qs" "-c" "quick-key" "ipc" "call" "menu" "toggle"; }
    Mod+P repeat=false { spawn "qs" "-c" "quick-key" "ipc" "call" "menu" "toggleEntry" "d"; }
    Mod+F2 repeat=false { spawn "qs" "-c" "quick-key" "ipc" "call" "menu" "press" "a 2"; }
}
```

- The first toggles the menu.
- The second opens the entry on `d`.
- The third runs the key path `a 2` (the second audio output) as typing it would.

`repeat=false` keeps a held key from toggling the menu over and over. `allow-inhibiting=false` keeps the key from a fullscreen game, browser or VM that grabs shortcuts, so the menu opens over it.

With Nix, call the socket's client instead, which reaches the menu about 50 ms sooner ([A faster client](getting-started.md#a-faster-client)). The module has no niri options. It gives the client's path as `exec.send`, for the KDL wherever your config writes it:

```nix
''
  binds {
      Mod+Space repeat=false allow-inhibiting=false { spawn "${config.programs.quick-key.exec.send}" "menu" "toggle"; }
      Mod+P repeat=false { spawn "${config.programs.quick-key.exec.send}" "menu" "toggleEntry" "d"; }
  }
''
```

## Layer rules

Each surface is a layer surface of its own namespace, which a layer rule matches ([Surfaces](compositor.md#surfaces) lists them). `niri msg layers` lists those running.

Keep the menu out of screencasts:

```kdl
layer-rule {
    match namespace="^quick-key-menu$"
    block-out-from "screencast"
}
```

`"screen-capture"` in its place blocks screenshots too.

## Blur

The shell asks for blur behind its islands itself (the `ext-background-effect` protocol), so it needs no rule.

Never add `blur true` or `shadow` for the menu or a panel. While open they cover the whole screen and draw only their islands, so a rule over the surface blurs or shades the screen.

niri 26.04 blurs only what lies beneath in the backdrop (xray) by default: the wallpaper, not the windows. To blur the windows behind instead, which niri calls experimental and costlier:

```kdl
layer-rule {
    match namespace="^quick-key-"
    background-effect {
        xray false
    }
}
```

To turn blur off, write `blur false` in the same block. Neither is seen working here: the shell is tested with niri's defaults.

## Why the closed menu sits on the overlay layer

`niri msg layers` shows the menu and the panels on the overlay layer even while closed. Each stays as a pixel there, so opening only resizes it.

Under a window that covers it (a maximized or fullscreen one), niri throttles a surface's frame callbacks to about one a second. Qt waits for one before drawing, so an open could take 300 ms. Nothing covers the overlay layer, so the menu opens in about 20 ms.

Next: [Plugins](plugins.md), status and actions from any command.
