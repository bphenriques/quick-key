# The file lives in the real $XDG_RUNTIME_DIR: written for the shot, then removed.
echo failed > "$XDG_RUNTIME_DIR/quick-key-recipe-backup"
ipc menu toggle
shot backup 1.5
ipc menu toggle
rm -f "$XDG_RUNTIME_DIR/quick-key-recipe-backup"
