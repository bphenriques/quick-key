#!/bin/sh
# Ask's default `image` command (docs/src/ask.md), given imageSize and a folder, then:
#   nothing: keeps the clipboard's image, printing its line and its base64; with none, prints nothing and exits 0.
#   `- <type>`: keeps the base64 on stdin as is, printing its line alone.
#   `sweep <hash>...`: deletes the folder's files no hash names.

size=$1
mkdir -p "$2" && cd "$2" || exit 1
shift 2
types='image/(png|jpeg|webp)'

sweep() {
  for file in *; do
    [ -e "$file" ] || continue
    case " $* " in
      *" ${file%%.*} "*) ;;
      *) rm -f -- "$file" ;;
    esac
  done
}

# Sets $type and writes the clipboard's image, upright, stripped of its metadata and at most $size a side; with none, exits 0.
read_clipboard() {
  type=$(wl-paste --list-types | grep -m1 -xE "$types") || exit 0
  wl-paste --type "$type" | magick "${type#image/}:-" -auto-orient -strip -resize "${size}x${size}>" "${type#image/}:-"
}

# Sets $type from $1, refusing any other, and writes stdin decoded.
decode() {
  type=$(echo "$1" | grep -xE "$types") || exit 1
  base64 -d
}

# Keeps what the command given writes as <sha256>.<ext> with a thumbnail <sha256>.t.jpg, printing `sha256 type bytes width height`.
keep() {
  tmp=$(mktemp ./.XXXXXX) || exit 1
  trap 'rm -f "$tmp"' EXIT
  "$@" >"$tmp" && [ -s "$tmp" ] || exit 1
  ext=${type#image/}
  sum=$(sha256sum <"$tmp") && sum=${sum%% *} && pixels=$(magick identify -format '%w %h' "$ext:${tmp}[0]") || exit 1
  mv -f "$tmp" "$sum.$ext"
  [ -e "$sum.t.jpg" ] || magick "$ext:$sum.${ext}[0]" -thumbnail '256x256>' "$sum.t.jpg"
  echo "$sum $type $(wc -c <"$sum.$ext") $pixels"
}

case ${1-} in
  sweep)
    shift
    sweep "$@"
    ;;
  '')
    keep read_clipboard
    base64 -w0 "$sum.$ext"
    ;;
  *) keep decode "$2" ;;
esac
