# Each case of the folder given (its README.md) against a radicale on loopback: its tasks on a calendar of their own, then per run another client's
# edits, quick-key's ticks and adds, and a sync; what the server stores and what quick-key reads checked after each.
cases=$1
base=http://127.0.0.1:$PORT/$USERNAME
today=$(date -u +%Y%m%d)
storage=$PWD/radicale/storage/collection-root/$USERNAME

quick-key-radicale "$PWD/radicale" > radicale.log 2>&1 &
for _ in $(seq 100); do (exec 3<> "/dev/tcp/127.0.0.1/$PORT") 2> /dev/null && break; sleep 0.1; done

dav() { curl -sSf -o /dev/null -u "$USERNAME:$PASSWORD" "$@"; }
fail() {
  local fails
  fails=$(jq -r '.bug.fails // empty' <<< "$json")
  if [ -n "$fails" ] && [[ $1 == *"$fails"* ]]; then
    echo "ok - $name: known bug, $(jq -r .bug.doc <<< "$json")"
    exit 0
  fi
  echo "not ok - $name, run $((i + 1)): $1"
  jq -c . "$work/state/tasks.json" 2> /dev/null || true
  cat "$work/sync.err" 2> /dev/null || true
  exit 1
}
unfold() { sed -z 's/\r//g; s/\n[ \t]//g' "$1"; }
# The task's own lines: an alarm's, inside it, left out.
own() { unfold "$1" | awk '/^END:/ { if (d == t) t = 0; d-- } t && d == t { print } /^BEGIN:/ { d++; if ($0 == "BEGIN:VTODO") t = d }'; }
has() { own "$1" | awk -v p="$2" 'index($0, p ";") == 1 || index($0, p ":") == 1 { found = 1 } END { exit !found }'; }
# A property's value, its parameters left out.
prop() {
  own "$1" | awk -v p="$2" '!found && (index($0, p ";") == 1 || index($0, p ":") == 1) { sub(/^[A-Z0-9-]+(;([^:"]|"[^"]*")*)?:/, ""); print; found = 1 }'
}
# The stored file of a task: an input by its UID, a UID prefix ending in `*` by it, an add by its title.
stored() {
  local field=SUMMARY want=$1 f
  if [ -e "$dir/input/$1.ics" ]; then field=UID want=$(prop "$dir/input/$1.ics" UID); elif [[ $1 == *'*' ]]; then field=UID; fi
  for f in "$storage/$name"/*.ics; do
    if [ -e "$f" ] && { [ "$(prop "$f" "$field")" = "$want" ] || { [[ $want == *'*' ]] && [[ $(prop "$f" "$field") == "${want%\*}"* ]]; }; }; then echo "$f"; fi
  done
}
# Another client's edit: the properties set, or dropped when null, on the task's own lines.
edit() {
  local f
  f=$(stored "$1")
  unfold "$f" \
    | drop=$(jq -r 'keys | join(" ")' <<< "$2") add=$(jq -r 'to_entries[] | select(.value != null) | "\(.key):\(.value)"' <<< "$2") awk '
      BEGIN { split(ENVIRON["drop"], d, " "); for (k in d) gone[d[k]] = 1 }
      /^END:/ { if (n == t) t = 0; n-- }
      { p = $0; sub(/[;:].*/, "", p) }
      !(t && n == t && p in gone) { print }
      /^BEGIN:/ { n++; if ($0 == "BEGIN:VTODO") { t = n; if (ENVIRON["add"] != "") print ENVIRON["add"] } }
    ' | dav -X PUT -H 'Content-Type: text/calendar' --data-binary @- "$base/$name/$1.ics"
}

shopt -s nullglob
check() {
  dir=$1 name=$(basename "$1") work=$PWD/work/$(basename "$1") i=0
  json=$(sed "s/@TODAY@/$today/g" "$dir/case.json")
  mkdir -p "$work"
  dav -X MKCALENDAR "$base/$name/" || fail "the calendar is made"
  for f in "$dir"/input/*.ics; do
    sed "s/@TODAY@/$today/g" "$f" | dav -X PUT -H 'Content-Type: text/calendar' --data-binary @- "$base/$name/$(basename "$f")" || fail "$f is stored"
  done
  calendars=$work/calendars.yaml events=$work/state/events.json
  if [ "$(jq -r '.auth // "passwordFile"' <<< "$json")" = password ]; then login="password: $PASSWORD"; else login="passwordFile: $work/password"; fi
  printf -- '- name: personal\n  url: %s/%s/\n  color: "#ff8c00"\n  tasks: true\n  basicAuth:\n    username: %s\n    %s\n' \
    "$base" "$name" "$USERNAME" "$login" > "$calendars"

  runs=$(jq '.runs | length' <<< "$json")
  for ((i = 0; i < runs; i++)); do
    run=$(jq -c ".runs[$i]" <<< "$json")
    printf '%s\n' "$(jq -r ".password // \"$PASSWORD\"" <<< "$run")" > "$work/password"

    mapfile -t before < <(jq -c '.before // [] | .[]' <<< "$run")
    for b in "${before[@]}"; do
      if jq -e 'has("remove")' <<< "$b" > /dev/null; then
        dav -X DELETE "$base/$name/$(jq -r .remove <<< "$b").ics" || fail "another client removes $b"
      else
        edit "$(jq -r .edit <<< "$b")" "$(jq -c .set <<< "$b")" || fail "another client edits $b"
      fi
    done
    if jq -e '.emptyHere' <<< "$run" > /dev/null; then rm -f "$work"/state/vdirs/personal/*.ics; fi

    rm -rf "$work/before" && mkdir "$work/before"
    for f in "$dir"/input/*.ics; do
      key=$(basename "$f" .ics) at=$(stored "$key")
      if [ -n "$at" ]; then unfold "$at" > "$work/before/$key"; fi
    done

    mapfile -t ops < <(jq -c '.ops // [] | .[]' <<< "$run")
    for op in "${ops[@]}"; do
      how=$(jq -r 'if has("add") then "add" elif has("done") then "done" else "reopen" end' <<< "$op")
      title=$(jq -r --arg how "$how" '.[$how]' <<< "$op")
      if [ "$how" = add ]; then
        args=(add "$calendars" "$events" -- "$title" "$(jq -r '.due // ""' <<< "$op")" "$(jq -r '.priority // ""' <<< "$op")")
      else
        id=$(jq -r --arg t "$title" --arg how "$how" \
          'first(.tasks[] | select(.title == $t and .done == ($how == "reopen")) | .id) // $t' "$work/state/tasks.json")
        args=("$how" "$calendars" "$events" "$id" "$title")
      fi
      refused=$(jq -r '.refused // empty' <<< "$op")
      said=""
      quick-key-calendar-sync "${args[@]}" 2> "$work/op.err" || said=$(tail -n 1 "$work/op.err")
      [ "$said" = "$refused" ] || fail "$how $title says '$said', not '$refused'"
    done

    status=0
    quick-key-calendar-sync "$calendars" "$events" > /dev/null 2> "$work/sync.err" || status=$?
    [ "$status" = "$(jq '.expect.status // 0' <<< "$run")" ] || fail "the sync exits $status: $(jq -r '.error // ""' "$work/state/tasks.json")"
    expect=$(jq -c '.expect' <<< "$run")

    error=$(jq -r '.error // empty' <<< "$expect")
    for file in events.json tasks.json; do
      got=$(jq -r '.error // empty' "$work/state/$file")
      if [ -z "$error" ]; then
        [ -z "$got" ] || fail "$file has no error, not $got"
      else
        [[ $got =~ $error ]] || fail "$file's error matches $error, not $got"
      fi
    done

    jq -e --argjson want "$(jq -c '.tasks // {}' <<< "$expect")" '. as $file | $want | to_entries | all(.key as $t | .value as $w
      | [$file.tasks[] | select(.title == $t)] | if $w == null then length == 0 else any(.[]; . as $g | $w | to_entries | all(.value == $g[.key])) end)' \
      "$work/state/tasks.json" > /dev/null || fail "tasks.json reads $(jq -c '.tasks' <<< "$expect")"

    count=$(jq '.count // empty' <<< "$expect")
    if [ -n "$count" ]; then
      files=("$storage/$name"/*.ics)
      [ "${#files[@]}" = "$count" ] || fail "the server holds $count tasks, not ${#files[@]}"
    fi

    mapfile -t server < <(jq -c '.server // {} | to_entries[]' <<< "$expect")
    for s in "${server[@]}"; do
      key=$(jq -r .key <<< "$s") at=$(stored "$key")
      if jq -e '.value == null' <<< "$s" > /dev/null; then [ -z "$at" ] || fail "$key is gone from the server"; continue; fi
      [ "$(grep -c . <<< "$at")" = 1 ] || fail "the server holds $key once"
      mapfile -t props < <(jq -c '.value | to_entries[]' <<< "$s")
      for p in "${props[@]}"; do
        prop=$(jq -r .key <<< "$p") want=$(jq -r .value <<< "$p")
        if [ "$prop" = href ]; then
          [ "$(basename "$at")" = "$want" ] || fail "$key is at $want, not $(basename "$at")"
          continue
        fi
        case $want in
          true) has "$at" "$prop" || fail "$key has $prop" ;;
          null) ! has "$at" "$prop" || fail "$key has no $prop" ;;
          *) [[ $(prop "$at" "$prop") =~ ^($want)$ ]] || fail "$key's $prop is $want, not $(prop "$at" "$prop")" ;;
        esac
      done
    done

    for f in "$work"/before/*; do
      key=$(basename "$f") at=$(stored "$key")
      [ -n "$at" ] || continue
      drop=$(jq -r --arg k "$key" '(.changes[$k] // []) + (.changes["*"] // []) | join("|")' <<< "$run")
      diff <(grep -vE "^($drop)[;:]" "$f" | sort) <(unfold "$at" | grep -vE "^($drop)[;:]" | sort) > "$work/diff" \
        || fail "$key changes only in ${drop:-nothing}: $(cat "$work/diff")"
    done
  done
  if jq -e 'has("bug")' <<< "$json" > /dev/null; then echo "not ok - $name passes: its bug is fixed, so drop bug"; exit 1; fi
  echo "ok - $name: $(jq -r .name <<< "$json")"
}

# All at once, each on its own calendar; their reports in order.
mkdir logs
pids=()
for dir in "$cases"/*/; do
  check "${dir%/}" > "logs/$(basename "$dir")" 2>&1 &
  pids+=("$!")
done
failed=0
for pid in "${pids[@]}"; do
  wait "$pid" || failed=1
done
cat logs/*
if [ "$failed" = 1 ]; then cat radicale.log; exit 1; fi
