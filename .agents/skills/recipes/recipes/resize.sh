# A made-up window behind the bar, the level opened as the recipe's binding opens it.
foot=$(nix build --no-link --print-out-paths nixpkgs#foot)/bin/foot
niri msg action spawn -- "$foot" -T "Notes" sleep 120
sleep 1
ipc menu press "d r"
shot resize 1.5
ipc menu toggle
pkill -f '^[^ ]*foot -T' || true
