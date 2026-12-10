# Records a short tour of the deployed menu on the live niri desktop, with made-up events. Usage: record.sh <out.mp4>
set -euo pipefail

out=$(realpath -m "${1:?usage: record.sh <out.mp4>}")
here=$(dirname "$(realpath "$0")")
work=$(mktemp -d)
export XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}
export WAYLAND_DISPLAY=${WAYLAND_DISPLAY:-wayland-1}
NIRI_SOCKET=${NIRI_SOCKET:-$(ls "$XDG_RUNTIME_DIR"/niri.*.sock | head -1)}
export NIRI_SOCKET
cfg=${XDG_CONFIG_HOME:-$HOME/.config}/quick-key/config.json

# Events dated from today, so the month always has something to show.
jq -f "$here/events.jq" "$here/events.json" > "$work/events.json"

today=$(date +%Y-%m-%d)
printf '{"updated":"%sT09:00","tasks":[%s,%s,%s]}\n' "$today" \
  "{\"id\":\"Renew the passport\",\"done\":false,\"title\":\"Renew the passport\",\"list\":\"home\",\"due\":\"$(date -d yesterday +%Y-%m-%d)\"}" \
  "{\"id\":\"Call the plumber\",\"done\":false,\"title\":\"Call the plumber\",\"list\":\"home\",\"due\":\"$today\"}" \
  "{\"id\":\"Review the budget\",\"done\":false,\"title\":\"Review the budget\",\"list\":\"work\",\"due\":\"$(date -d tomorrow +%Y-%m-%d)\"}" > "$work/tasks.json"

# The live config with those events and made-up tasks, minus Wi-Fi and the tray (they name your network and apps), the agent renamed.
jq --arg file "$work/events.json" --arg tasks "$work/tasks.json" '
  if .plugins.tasks then .plugins.tasks += { file: $tasks, done: "true", reopen: "true", add: "true", sync: "true" } else . end
  | .calendar.file = $file | del(.calendar.remind) | .menu.entries |= map(select(.list != "wifi"))
  | .menu.bar.right |= map(select(. != "tray" and (type != "object" or .list != "tray")))
  | if .plugins.ask then .plugins.ask.title = "Assistant" else . end | if .menu.input then .menu.input.desc = "Ask Assistant..." else . end
' "$cfg" > "$work/config.json"

output=$(niri msg --json focused-output)
read -r ox oy ow oh < <(jq -r '.logical | "\(.x) \(.y) \(.width) \(.height)"' <<<"$output")
name=$(jq -r .name <<<"$output")
back=$(niri msg --json workspaces | jq '.[] | select(.is_focused) | .idx')
empty=$(niri msg --json workspaces | jq --arg o "$name" '[.[] | select(.output == $o and .active_window_id == null)] | max_by(.idx) | .idx')

restore() {
  mv -f "$work/config.orig" "$cfg"
  systemctl --user restart quick-key.service
  niri msg action focus-workspace "$back"
  rm -rf "$work"
}
mv "$cfg" "$work/config.orig"
trap restore EXIT
cp "$work/config.json" "$cfg"
niri msg action focus-workspace "$empty"
systemctl --user restart quick-key.service
sleep 4

# The menu sits bottom centre; the frame is its width plus room for a picker hanging beside it, within the output.
w=$(( $(jq ".menu.width // 1040" "$work/config.json") + 640 )) w=$(( w > ow ? ow : w )) h=540
wl-screenrec -g "$((ox + (ow - w) / 2)),$((oy + oh - h)) ${w}x${h}" -f "$work/raw.mp4" >/dev/null 2>&1 &
recorder=$!
sleep 1

key() { wtype -k "$1"; sleep "$2"; }
tap() { wtype "$1"; sleep "$2"; }
# One idea per screen, each held long enough to read; nothing that changes state.
qs -c quick-key ipc call menu toggle; sleep 3
tap a 2.5
key Escape 1
wtype -M ctrl c -m ctrl; sleep 2
key Right 0.8
key Right 0.8
key Down 1
key Return 1.2
key Down 1.2
key Escape 1
tap l 2
key Escape 0.8
key Escape 1
tap t 0.6
tap s 2
key Escape 0.6
key Escape 1
tap '?' 2
key Escape 0.6
key Escape 1

kill -INT "$recorder"
wait "$recorder" || true
ffmpeg -v error -y -i "$work/raw.mp4" -vf fps=30,format=yuv420p -c:v libx264 -preset slow -crf 22 -movflags +faststart -an "$out"
echo "$out"
