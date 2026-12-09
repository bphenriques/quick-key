# quick-key

[![Nix Flakes](https://img.shields.io/badge/Nix-flakes-5277C3?logo=nixos&logoColor=white)](https://nixos.org/)
[![Docs](https://img.shields.io/badge/docs-site-blue)](https://bphenriques.github.io/quick-key)
[![Status](https://img.shields.io/badge/status-unstable-orange)](#)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue)](LICENSE)

A keyboard-driven [Quickshell](https://quickshell.org) menu in the style of [`wlr-which-key`](https://github.com/MaxVerevkin/wlr-which-key) with richer experience while respecting its minimalism and configurability (check the [docs](https://bphenriques.github.io/quick-key)).

I built it for my own [desktop](https://github.com/bphenriques/dotfiles). If it interests you, let me know! I am enjoying and I will keep polishing it. Versioned will remain `0.x` until this project gets more interest, what will remain out-side-scope:
- **Launcher**: There are great ones out and they fit this project's minimalism design.
- **Settings**: YAGNI since I use Nix. Might be a good one if there is interest.
- **Backends for compositors**: Don't use other compositors.
- **Richer Wi-fi/Bluetooth**: There are better tools for such sporadic cases
- **Richer LLM experience**: use the terminal when the job does not fit the tool. I personally use just for personal assistant.

https://github.com/user-attachments/assets/be428798-f3ad-4674-a9d7-cbf17f1de909

| Menu | Audio output |
|---|---|
| ![The top level: the input, tasks pinned on their own island, then fixed labels with their status on the right, over the bar](docs/src/images/menu.png) | ![Audio output: the devices by digit, each with its volume, over volume and mute](docs/src/images/speakers.png) |
| **Calendar** | **Ask** |
| ![The month and its events](docs/src/images/calendar.png) | ![A quick turn with an agent](docs/src/images/ask.png) |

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

I drive the architecture, the design, and the scope. AI has been invaluable to iterate faster and learn. I always wanted to do something like this but time is not as abundant as one would like. Therefore, I rather enjoy :)

## License

MIT
