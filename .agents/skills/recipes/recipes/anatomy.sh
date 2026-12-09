# The tasks file lives in the real $XDG_RUNTIME_DIR: written for the shot, dated from today, then removed.
printf '{"tasks":[%s,%s,%s]}\n' \
  "{\"id\":\"1\",\"done\":false,\"title\":\"Renew the passport\",\"due\":\"$(date -d yesterday +%F)\"}" \
  "{\"id\":\"2\",\"done\":false,\"title\":\"Call the plumber\",\"due\":\"$(date +%F)\"}" \
  "{\"id\":\"3\",\"done\":false,\"title\":\"Review the budget\",\"due\":\"$(date -d tomorrow +%F)\"}" \
  > "$XDG_RUNTIME_DIR/quick-key-docs-anatomy"
sleep 1
ipc menu toggle
shot anatomy 1.5
ipc menu toggle
rm -f "$XDG_RUNTIME_DIR/quick-key-docs-anatomy"
