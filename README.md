# quick-key

[![Nix Flakes](https://img.shields.io/badge/Nix-flakes-5277C3?logo=nixos&logoColor=white)](https://nixos.org/)
[![Docs](https://img.shields.io/badge/docs-site-blue)](https://bphenriques.github.io/quick-key)
[![Status](https://img.shields.io/badge/status-unstable-orange)](#)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue)](LICENSE)

quick-key is a keyboard menu for the controls every desktop has: audio, network, Bluetooth, power, outputs, the tray, music, the calendar. It sits beside your bar, launcher and notification daemon, and replaces none of them.

A keyboard-driven [Quickshell](https://quickshell.org) menu in the style of [`wlr-which-key`](https://github.com/MaxVerevkin/wlr-which-key), with a richer experience while keeping its minimalism and configurability (check the [docs](https://bphenriques.github.io/quick-key)).

https://github.com/user-attachments/assets/be428798-f3ad-4674-a9d7-cbf17f1de909

| Menu | Audio output |
|---|---|
| ![The top level: the input, tasks pinned on their own island, then fixed labels with their status on the right, over the bar](docs/src/images/menu.png) | ![Audio output: the devices by digit, each with its volume, over volume and mute](docs/src/images/speakers.png) |
| **Calendar** | **Ask** |
| ![The month and its events](docs/src/images/calendar.png) | ![A quick turn with an agent](docs/src/images/ask.png) |

I built it for my own [desktop](https://github.com/bphenriques/dotfiles). If it interests you, let me know! I am enjoying it and will keep polishing it. It stays `0.x` until it gets more interest. Out of scope:
- **Launcher**: There are great ones already, and one would not fit this project's minimalism.
- **Settings**: YAGNI, since I use Nix. Might be a good one if there is interest.
- **Backends for other compositors**: I don't use them.
- **Richer Wi-Fi/Bluetooth**: There are better tools for such sporadic cases.
- **Richer LLM experience**: Use the terminal when the job does not fit the tool. I only use it as a personal assistant.

Example:
```nix
{ inputs, ... }:
{
  imports = [ inputs.quick-key.homeModules.default ];

  programs.quick-key = {
    enable = true;
    settings = {
      theme.name = "catppuccin-mocha";
      plugins.niriMinimap = { };   # niri workspace minimap
    };
  };
}
```

Then bind your compositor to it (only niri was tested): `Mod+Space { spawn "${config.programs.quick-key.exec.send}" "menu" "toggle"; }`. Without Nix, it is a plain Quickshell config with an optional `config.json`. More in the [docs](https://bphenriques.github.io/quick-key).

## Support

I don't expect anything back but if it saved you time and you feel like it, [buy me a coffee](https://buymeacoffee.com/bphenriques) ☕

## AI Disclaimer

I drive the architecture, the design, and the scope. AI has been invaluable to iterate faster and learn. I always wanted to do something like this, but time is not as abundant as one would like, so this way I get to enjoy it :)

## License

MIT
