---
name: docs-shots
description: Retake the docs' and README's images of quick-key (docs/src/images) on the live niri desktop, with made-up events. Use when a visible change makes them stale.
---

# Docs shots

The images are public, so nothing personal may show: no real event, name or network. The script runs the working tree (or the shell dir given) as a second instance, the deployed one left alone, on a copy of the live config with made-up events (the tour's `events.json`, dated from today) and no Wi-Fi entry, and takes each image from an empty workspace.

1. Take them:
   ```bash
   nix shell nixpkgs#grim nixpkgs#wlrctl nixpkgs#jq nixpkgs#quickshell \
     -c bash .agents/skills/docs-shots/scripts/shots.sh docs/src/images
   ```
2. Look at each image: nothing personal shows, and each panel is whole.

It presses `a` (audio) and `c` (calendar) through IPC, so the live config must keep those keys. Unlock first: a lock screen would show instead.
