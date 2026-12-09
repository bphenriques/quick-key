# Every recipe's image retaken through shot.sh, each then compared with the committed one. Usage: nix run .#recipe-shots
set -euo pipefail
root=$(git rev-parse --show-toplevel)
recipes=$root/.agents/skills/recipes
[ -f "$recipes/scripts/shot.sh" ] || {
  echo "run it from inside the quick-key repo" >&2
  exit 1
}
log=$(mktemp)
marker=$(mktemp)
committed=$(mktemp --suffix .png)
trap 'rm -f "$log" "$marker" "$committed"' EXIT

names=()
for steps in "$recipes"/recipes/*.sh; do names+=("$(basename "$steps" .sh)"); done
bash "$recipes/scripts/shot.sh" "${names[@]}" 2>&1 | tee "$log"

echo
# Restored when the same within the fuzz, so the tree keeps only real changes; 2% still counts anti-aliasing noise.
while read -r png; do
  rel=docs/src/images/$(basename "$png")
  if ! git -C "$root" cat-file -e "HEAD:$rel" 2>/dev/null; then
    echo "$rel: new"
    continue
  fi
  git -C "$root" show "HEAD:$rel" > "$committed"
  before=$(magick identify -format '%wx%h' "$committed")
  after=$(magick identify -format '%wx%h' "$png")
  if [ "$before" != "$after" ]; then
    echo "$rel: changed, $before to $after"
    continue
  fi
  differ=$(magick compare -metric AE -fuzz 5% "$committed" "$png" null: 2>&1 | cut -d' ' -f1 || true)
  if [ "$differ" = 0 ]; then
    git -C "$root" restore --source=HEAD -- "$rel"
    echo "$rel: unchanged"
  else
    echo "$rel: changed, $differ pixels differ"
  fi
done < <(find "$root/docs/src/images" -name '*.png' -newer "$marker" | sort)

if grep -qE 'WARN|TypeError' "$log"; then
  echo "the shell logged warnings, above" >&2
  exit 1
fi
