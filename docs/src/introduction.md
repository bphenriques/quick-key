# Introduction

quick-key is a keyboard menu for [Quickshell](https://quickshell.org) in the style of [`wlr-which-key`](https://github.com/MaxVerevkin/wlr-which-key). One key opens it. Each row keeps its label and shows live state on its right. The keys that reach a row (`a 2`) are its key path, and a compositor binding or a script runs the same path. Summoned, it is also your bar, with tasks, the calendar and an agent prompt one key away.

![The top level: an input, docked tasks, rows with their state on the right, and the bar](images/menu.png)

A pop-up shows changes to the volume, the microphone, brightness, the keyboard layout and keep-awake.

Keeping the bar or shell you run is your choice. Plugins add the rest, most of them a command and a few lines of config (see [Recipes](recipes.md)).

It runs without a config. `config.json` changes only what you set (see [Configuration](configuration.md)).

Next: [Getting started](getting-started.md) to install it, then [Recipes](recipes.md) for configs to adapt.
