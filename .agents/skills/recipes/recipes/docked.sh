# The tasks file lives in the real $XDG_RUNTIME_DIR: written for the shot, dated around shot.sh's pinned day, then removed.
task() { printf '{"id":"%s","done":false,"title":"%s","due":"%s"}' "$1" "$2" "$3"; }
printf '{"tasks":[%s,%s,%s,%s,%s,%s,%s]}\n' \
  "$(task 1 "Renew the passport" 2026-11-07)" \
  "$(task 2 "Call the plumber" 2026-11-08)" \
  "$(task 3 "Review the budget" 2026-11-09)" \
  "$(task 4 "Book the dentist" 2026-11-10)" \
  "$(task 5 "Water the plants" 2026-11-11)" \
  "$(task 6 "Return the library books" 2026-11-12)" \
  "$(task 7 "Service the bike" 2026-11-14)" \
  > "$XDG_RUNTIME_DIR/quick-key-docs-docked"
sleep 1
ipc menu toggle
# A key sent as the menu opens can land before it takes the keyboard; t gives the docked list the cursor, its bar the range.
sleep 1
key t
shot docked 1.5
ipc menu toggle
rm -f "$XDG_RUNTIME_DIR/quick-key-docs-docked"
