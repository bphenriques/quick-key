# The preview links your themes folder into its own: the link goes, never the folder, so the theme lands in the preview's alone.
themes=$work/config/quick-key/themes
if [ -L "$themes" ]; then rm "$themes"; fi
mkdir -p "$themes"
# A palette as matugen derives it from a sunset wallpaper.
printf '%s\n' '{"background": "#1d1411", "foreground": "#f1dfd9", "primary": "#ffb59c", "alert": "#ffb4ab", "warning": "#dac58c", "border": "#53433e"}' > "$themes/matugen.json"
# In place, in one write over the shorter old one: a new file would lose the shell's watch, a truncation reads as broken JSON.
config=$work/config/quick-key/config.json
jq '.theme.name = "matugen"' "$config" > "$work/config.next"
dd if="$work/config.next" of="$config" conv=notrunc status=none
sleep 3
ipc menu toggleEntry c
shot matugen 1.5
ipc menu toggleEntry c
