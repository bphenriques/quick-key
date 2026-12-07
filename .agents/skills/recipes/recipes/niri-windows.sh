# Windows of the preview's own niri, titled as the image shows them, then an empty workspace behind the menu.
foot=$(nix build --no-link --print-out-paths nixpkgs#foot)/bin/foot
niri msg action spawn -- "$foot" -T "Notes" sleep 120
sleep 1
niri msg action focus-workspace 2
niri msg action spawn -- "$foot" -T "Build log" sleep 120
sleep 1
niri msg action spawn -- "$foot" -T "Release checklist" sleep 120
sleep 1
niri msg action focus-workspace 3
ipc menu toggle
# A key sent as the menu opens can land before it takes the keyboard.
sleep 1
key w
shot niri-windows 1.5
ipc menu toggle
pkill -f '^[^ ]*foot -T' || true
