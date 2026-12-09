# The file lives in the real $XDG_RUNTIME_DIR: written for the shot as the timer's script would past 50, then removed.
echo '{"value": "pending", "text": "63", "class": "warning"}' > "$XDG_RUNTIME_DIR/quick-key-recipe-updates"
ipc menu toggle
shot updates 1.5
ipc menu toggle
rm -f "$XDG_RUNTIME_DIR/quick-key-recipe-updates"
