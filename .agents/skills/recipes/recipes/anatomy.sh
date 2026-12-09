# The tasks file lives in the real $XDG_RUNTIME_DIR: written for the shot, dated around shot.sh's pinned day, then removed.
printf '{"tasks":[%s,%s,%s]}\n' \
  "{\"id\":\"1\",\"done\":false,\"title\":\"Renew the passport\",\"due\":\"2026-11-07\"}" \
  "{\"id\":\"2\",\"done\":false,\"title\":\"Call the plumber\",\"due\":\"2026-11-08\"}" \
  "{\"id\":\"3\",\"done\":false,\"title\":\"Review the budget\",\"due\":\"2026-11-09\"}" \
  > "$XDG_RUNTIME_DIR/quick-key-docs-anatomy"
sleep 1
ipc menu toggle
shot anatomy 1.5
ipc menu toggle
rm -f "$XDG_RUNTIME_DIR/quick-key-docs-anatomy"
