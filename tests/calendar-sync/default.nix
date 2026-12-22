# calendar-sync offline: todoman's fields, a tasks file from a folder written as the iPhone writes, a tick, an untick, a repeat stepped and an add;
# then a whole sync of events from a calendar served on loopback, and one whose server is gone.
{ pkgs, packages }:
pkgs.runCommand "quick-key-calendar-sync"
  {
    nativeBuildInputs = [
      packages.quick-key-calendar-sync
      pkgs.jq
      pkgs.python3
      pkgs.todoman
      pkgs.nushell
    ];
    TZDIR = "${pkgs.tzdata}/share/zoneinfo";
  }
  ''
    # Set here, as the build resets it: October in Paris is summer time, which a conversion with November's offset gets an hour wrong.
    export HOME=$TMPDIR TZ=Europe/Lisbon
    mkdir -p state/vdirs
    cp -r ${./personal} state/vdirs/personal
    chmod -R u+w state
    sync() { quick-key-calendar-sync "$@" ${./calendars.yaml} state/events.json; }
    tick() { quick-key-calendar-sync "$1" ${./calendars.yaml} state/events.json "$2" "$3"; }
    todo() { PYTHONDONTWRITEBYTECODE=1 command todo --config state/todoman.py --porcelain "$@"; }
    task() { jq -c '.tasks[] | select(.title == "Pay the bills")' state/tasks.json; }
    fail() { echo "not ok - $1"; cat state/tasks.json; exit 1; }
    # A file's lines unfolded, but for those a tick sets: a tick changes only those.
    others() { sed -z 's/\r\?\n[ \t]//g' "$1" | grep -avE '^(STATUS|COMPLETED|PERCENT-COMPLETE|LAST-MODIFIED)[:;]'; }
    completed() { [ "$(tr -d '\r' < "$1" | grep -cxE 'STATUS:COMPLETED|COMPLETED:[0-9]{8}T[0-9]{6}Z|PERCENT-COMPLETE:100')" = 3 ]; }

    sync tasks
    # So a todoman that changes them fails here rather than writing a wrong tasks file.
    todo list --status ANY | jq -e 'length == 3 and all(.[]; ([.id, .summary, .list, .completed, .recurring] | map(type)) == ["number", "string", "string", "boolean", "boolean"]
      and has("due") and has("completed_at") and has("priority") and all(.due, .completed_at, .priority; type == "number" or type == "null"))' > /dev/null \
      || fail "todoman's porcelain list gives id, summary, list, completed, recurring, due, completed_at and priority as the script reads them"
    jq -e 'has("updated") | not' state/tasks.json > /dev/null || fail "a tasks file never synced says no sync"
    [ "$(jq '.tasks | length' state/tasks.json)" = 2 ] || fail "a task done more than 14 days ago is left out"
    [ "$(task | jq -c '[.due, .done, .list, .priority, .color]')" = '["2026-10-06T09:00",false,"personal",1,"#ff8c00"]' ] || fail "a task reads with its local time, open, with its list, priority and calendar's colour"
    jq -e '.lists == [{ name: "personal", color: "#ff8c00" }]' state/tasks.json > /dev/null || fail "the tasks file names its lists, in the calendars' order, with their colours"

    id=$(task | jq -r .id)
    tick done "$id" "Pay the bills"
    [ "$(task | jq .done)" = true ] || fail "done ticks it off in the tasks file"
    [ "$(task | jq -r .id)" = "$id" ] || fail "a task's id stays the same after a tick, though todoman numbers it anew"
    diff <(others ${./personal/bills.ics}) <(others state/vdirs/personal/bills.ics) && completed state/vdirs/personal/bills.ics \
      || fail "done marks the file completed, every other line as it was, a start not before the due date included"
    ! grep -qv $'\r$' state/vdirs/personal/bills.ics || fail "done keeps a file's line endings"
    [ "$(grep -c '^LAST-MODIFIED:' state/vdirs/personal/bills.ics)" = 1 ] && grep -q "^LAST-MODIFIED:$(date -u +%Y%m%d)T" state/vdirs/personal/bills.ics \
      || fail "done stamps LAST-MODIFIED once, so another client takes the change as the newer"
    [ -e state/changed ] || fail "a tick leaves word for a running sync to sync again"
    ! tick done "$(task | jq -r .id)" "Pay the bills" 2> err && [ "$(tail -n 1 err)" = "tasks changed, try again" ] || fail "a done of a task done already fails, its reason alone on stderr's last line"

    id=$(task | jq -r .id)
    tick reopen "$id" "Pay the bills"
    [ "$(task | jq .done)" = false ] || fail "reopen unticks it in the tasks file"
    grep -q '^STATUS:NEEDS-ACTION' state/vdirs/personal/bills.ics || fail "reopen marks the file as needing action"
    ! grep -qE '^(COMPLETED|PERCENT-COMPLETE)' state/vdirs/personal/bills.ics || fail "reopen drops the record of completion"
    grep -q '^BEGIN:VALARM' state/vdirs/personal/bills.ics || fail "reopen keeps the reminder"

    # The owner's two presses 300 ms apart: the shell runs the second after the first, with the id the file gave at the press.
    tick done "$(task | jq -r .id)" "Pay the bills" & sleep 0.3
    id=$(task | jq -r .id)
    wait $!
    tick reopen "$id" "Pay the bills" && [ "$(task | jq .done)" = false ] || fail "a press during a tick of the same task, with the id seen at the press, runs after it"

    # todoman numbers a task anew once its file changes outside it, as a tick's does, so a tick goes by its title.
    water() { jq -c '[.tasks[] | select(.title == "Water the plants")] | sort_by(.due) | map([.due, .done])' state/tasks.json; }
    before=$(water)
    tick done "$(jq -r '.tasks[] | select(.title == "Water the plants") | .id' state/tasks.json)" "Pay the bills" && [ "$(task | jq .done)" = true ] && [ "$(water)" = "$before" ] \
      || fail "a tick acts on the task of its title, whatever its id names"
    tick reopen "$(task | jq -r .id)" "Pay the bills"

    # A repeat ticks as wristlist ticks one, its files checked in repeats.nu: here, as todoman lists them.
    tick done "$(jq -r '.tasks[] | select(.title == "Water the plants") | .id' state/tasks.json)" "Water the plants"
    [ "$(water)" = '[["2026-11-20",true],["2026-11-27",false]]' ] || fail "a tick of a repeat lists its done copy and the series on its next date"
    tick reopen "$(jq -r '.tasks[] | select(.title == "Water the plants" and .done) | .id' state/tasks.json)" "Water the plants"
    [ "$(water)" = "$before" ] && [ -z "$(find state/vdirs/personal -name 'wristlist-done-*')" ] || fail "the untick of a repeat's copy puts the series back on its date"
    install -m 644 ${./added}/monthly.ics state/vdirs/personal/monthly.ics
    sync tasks
    ! tick done "$(jq -r '.tasks[] | select(.title == "Pay the rent") | .id' state/tasks.json)" "Pay the rent" 2> err \
      && [ "$(tail -n 1 err)" = "Pay the rent repeats: tick it in another app" ] && cmp ${./added}/monthly.ics state/vdirs/personal/monthly.ics \
      || fail "a tick of a repeat wristlist cannot step fails and says so, touching it not, as todoman's done loses what it does not read"
    # wristlist's own cases: run after script.nu is sourced, each in a folder of its own here.
    mkdir repeats
    (cd repeats && CASES=${./repeats} nu --no-config-file -c "source ${../../packages/calendar-sync/script.nu}; source ${./repeats.nu}")

    # A long line folds onto the next after a space (RFC 5545): reopen drops a folded completion whole, the folded note beside it as it was.
    ! tick reopen "$(todo list --status ANY | jq '.[] | select(.summary == "Done long ago") | .id')" "Done long ago" 2> err && grep -q "tasks changed, try again" err \
      || fail "a tick of a task the file leaves out fails"
    sed "s/^COMPLETED:20260102/COMPLETED:$(date -u +%Y%m%d)/" ${./personal/old.ics} > state/vdirs/personal/old.ics
    sync tasks
    tick reopen "$(jq -r '.tasks[] | select(.title == "Done long ago") | .id' state/tasks.json)" "Done long ago"
    diff <(others ${./personal/old.ics}) <(others state/vdirs/personal/old.ics) || fail "reopen reads folded lines whole"
    grep -qx $'STATUS:NEEDS-ACTION\r' state/vdirs/personal/old.ics || fail "reopen marks the file as needing action, in its line endings"

    # A tick leaves every line it does not set: a parameter, a property on two lines and a time's zone are kept.
    install -m 644 ${./added}/errands.ics state/vdirs/personal/errands.ics
    sync tasks
    tick done "$(jq -r '.tasks[] | select(.title == "Run errands") | .id' state/tasks.json)" "Run errands"
    diff <(others ${./added}/errands.ics) <(others state/vdirs/personal/errands.ics) && completed state/vdirs/personal/errands.ics \
      || fail "done keeps every line it does not set, a language, categories on two lines and a time's zone included"
    ! grep -q $'\r' state/vdirs/personal/errands.ics || fail "done keeps a file's bare newlines"

    # Two tasks alike: todoman's number tells them apart, and one renumbered since ticks the first, as they read the same.
    for f in milk-home milk-office; do install -m 644 ${./added}/$f.ics state/vdirs/personal/$f.ics; done
    sync tasks
    jq -e '[.tasks[] | select(.title == "Buy milk") | .id] | length == 2 and (unique | length == 2) and all(test("^[0-9]+$"))' state/tasks.json > /dev/null \
      || fail "two tasks of one title get todoman's ids, one each"
    id=$(jq -r 'last(.tasks[] | select(.title == "Buy milk")) | .id' state/tasks.json)
    file=$(todo path "$id")
    tick done "$id" "Buy milk" && completed "$file" && [ "$(cat state/vdirs/personal/milk-*.ics | grep -c '^STATUS:COMPLETED')" = 1 ] \
      || fail "a done of one of two open tasks alike ticks the one of its number, the other as it was"
    tick done 999 "Buy milk" && completed state/vdirs/personal/milk-home.ics && completed state/vdirs/personal/milk-office.ics \
      || fail "a done of tasks alike by a number neither has now ticks the first open one"

    # A series with an instance of its own in one file, done this week: todoman lists it once, and an edit would reach all.
    sed "s/^COMPLETED:2026[0-9]*T/COMPLETED:$(date -u +%Y%m%d)T/" ${./added}/review.ics > review.ics && cp review.ics state/vdirs/personal/review.ics
    sync tasks
    ! tick reopen "$(jq -r '.tasks[] | select(.title == "Weekly review") | .id' state/tasks.json)" "Weekly review" 2> err || fail "a tick of a file of more than one task fails"
    grep -q "holds more than one task" err && cmp review.ics state/vdirs/personal/review.ics || fail "a tick of a file of more than one task says so, touching it not"

    quick-key-calendar-sync add ${./calendars.yaml} state/events.json "-Call the plumber"
    [ "$(jq -c '.tasks[] | select(.title == "-Call the plumber") | [.done, .due]' state/tasks.json)" = '[false,null]' ] || fail "add writes an open, undated task, a title like an option included"
    for title in -x --help; do
      quick-key-calendar-sync add ${./calendars.yaml} state/events.json -- "$title"
      jq -e --arg t "$title" '[.tasks[] | select(.title == $t)] | length == 1' state/tasks.json > /dev/null || fail "add takes a title like a flag after --, as the module passes it: $title"
    done
    grep -lq '^SUMMARY:-Call the plumber' state/vdirs/personal/*.ics || fail "add writes it to the first list"
    cp -r state/vdirs/personal personal.before
    ! quick-key-calendar-sync add ${./calendars.yaml} state/events.json -- "Pay rent" "sexta às seis" "" 2> err && tail -n 1 err | grep -q "^Invalid value for .--due.*sexta" && diff -r personal.before state/vdirs/personal \
      || fail "an add whose due todoman cannot read fails, saying why and adding nothing"
    quick-key-calendar-sync add ${./calendars.yaml} state/events.json -- "Pay rent" "2026-12-20 18:00" high
    [ "$(jq -c '.tasks[] | select(.title == "Pay rent") | [.due, .priority]' state/tasks.json)" = '["2026-12-20T18:00",4]' ] \
      && grep -q '^PRIORITY:4' "$(grep -l '^SUMMARY:Pay rent' state/vdirs/personal/*.ics)" || fail "add gives todoman the due as typed and high priority, which it writes as 4"
    quick-key-calendar-sync add ${./calendars.yaml} state/events.json -- "Repot the fern" "fri 18:00" ""
    grep -q '^DUE[;:].*T180000' "$(grep -l '^SUMMARY:Repot the fern' state/vdirs/personal/*.ics)" || fail "add hands todoman a weekday and time, as tasks.md shows, written as its due"
    for due in tomorrow "next week"; do
      quick-key-calendar-sync add ${./calendars.yaml} state/events.json -- "Sow $due" "$due" ""
      [ "$(jq -r --arg t "Sow $due" '.tasks[] | select(.title == $t) | .due' state/tasks.json)" = "$(date -d "$due" +%Y-%m-%d)" ] \
        && grep -q "^DUE;VALUE=DATE:$(date -d "$due" +%Y%m%d)" "$(grep -l "^SUMMARY:Sow $due" state/vdirs/personal/*.ics)" \
        || fail "add writes a due typed without a time as a day, where todoman would give it one: $due"
    done
    jq -e '.lists | length == 1' state/tasks.json > /dev/null || fail "an add names the lists too"
    [ ! -e state/__pycache__ ] || fail "todoman leaves no bytecode beside its config"
    mkdir state/tasks.json.tmp
    ! quick-key-calendar-sync add ${./calendars.yaml} state/events.json -- "Fix the tap" 2> err && grep -q "added, but the tasks file was not written" err \
      && grep -lq '^SUMMARY:Fix the tap' state/vdirs/personal/*.ics || fail "an add whose tasks file fails to write says it added, so a retry does not add it twice"
    rmdir state/tasks.json.tmp

    # Done copies of an open series, as other apps write them (no repeat, the series' title), one of a series gone, then two plain tasks alike.
    copy() { sed -e "s/@UID@/$1/" -e "s/@TITLE@/$2/" -e "s/@DUE@/$(date -d "$3" +%Y%m%d)/" ${./added/copy.ics} > "state/vdirs/personal/$1.ics"; }
    copy water-1 "Water the plants" "3 days ago"
    copy wristlist-done-0000000a-00000001 "Water the plants" "2 days ago"
    copy wristlist-done-0000000a-00000002 "Water the plants" yesterday
    copy wristlist-done-0000000b-00000002 "Feed the cat" yesterday
    copy sweep-1 Sweep "2 days ago"
    copy sweep-2 Sweep yesterday
    sync tasks
    copies() { jq -c --arg t "$1" '[.tasks[] | select(.title == $t and .done) | .due]' state/tasks.json; }
    [ "$(copies "Water the plants")" = "[\"$(date -d yesterday +%F)\"]" ] && [ "$(copies Sweep | jq length)" = 2 ] \
      || fail "of an open series' done copies only the latest is listed; plain tasks alike all are"
    cp state/vdirs/personal/wristlist-done-0000000b-00000002.ics cat.ics
    ! tick reopen "$(jq -r '.tasks[] | select(.title == "Feed the cat") | .id' state/tasks.json)" "Feed the cat" 2> err \
      && [ "$(tail -n 1 err)" = "Feed the cat is a repeat's done copy: untick it in the app that ticked it" ] && cmp cat.ics state/vdirs/personal/wristlist-done-0000000b-00000002.ics \
      || fail "a reopen of the done copy another app writes for a repeat fails and says so, touching it not"

    # Whatever wrote the file since, it says when the lists last synced and how.
    jq -c '.updated = "2026-01-01T00:00" | .error = "personal: could not sync"' state/tasks.json > state/old.json && mv state/old.json state/tasks.json
    tick done "$(task | jq -r .id)" "Pay the bills"
    jq -e '.updated == "2026-01-01T00:00" and .error == "personal: could not sync"' state/tasks.json > /dev/null || fail "a tick keeps when it last synced, and its error"
    sync tasks --error "personal: offline"
    jq -e '.updated == "2026-01-01T00:00" and .error == "personal: offline"' state/tasks.json > /dev/null || fail "a sync that fetched no list keeps when it last synced"
    sync tasks --synced
    jq -e --arg today "$(date +%Y-%m-%d)" '(.updated | startswith($today)) and (has("error") | not)' state/tasks.json > /dev/null || fail "a sync that fetched the lists says when, and clears the error"

    # Events, from a calendar served as an http one is, dated from today so it falls in the weeks the month reads.
    events() { jq -c '.events[] | [.title, .start, .allDay, .color, .location]' events/events.json; }
    efail() { echo "not ok - $1"; cat events/events.json; exit 1; }
    mkdir served
    day=$(date -d tomorrow +%Y%m%d)
    printf 'BEGIN:VCALENDAR\r\nVERSION:2.0\r\nPRODID:-//test//EN\r\nBEGIN:VEVENT\r\nUID:lunch@test\r\nDTSTAMP:20260101T000000Z\r\nDTSTART:%sT130000\r\nDTEND:%sT140000\r\nSUMMARY:Lunch\r\nLOCATION:Rua Augusta 120\r\nEND:VEVENT\r\nBEGIN:VEVENT\r\nUID:standup@test\r\nDTSTAMP:20260101T000000Z\r\nDTSTART:%sT090000\r\nDTEND:%sT091500\r\nSUMMARY:Standup\r\nSTATUS:CANCELLED\r\nEND:VEVENT\r\nEND:VCALENDAR\r\n' "$day" "$day" "$day" "$day" > served/work.ics
    # Served as http.server does, but a request while `arm` exists leaves the word a tick would, as if one came mid-sync.
    python3 -c '
    import functools, http.server, os
    class Handler(http.server.SimpleHTTPRequestHandler):
        def do_GET(self):
            if os.path.exists("arm"):
                os.remove("arm")
                open("events/changed", "w").close()
            super().do_GET()
    http.server.ThreadingHTTPServer(("127.0.0.1", 8765), functools.partial(Handler, directory="served")).serve_forever()
    ' > server.log 2>&1 &
    for _ in $(seq 50); do (exec 3<>/dev/tcp/127.0.0.1/8765) 2>/dev/null && break; sleep 0.1; done
    printf -- '- name: work\n  url: http://127.0.0.1:8765/work.ics\n  color: "#3366ff"\n' > work.yaml
    quick-key-calendar-sync work.yaml events/events.json || efail "a sync from a calendar it reaches succeeds"
    [ "$(events)" = "[\"Lunch\",\"$(date -d tomorrow +%F)T13:00\",false,\"#3366ff\",\"Rua Augusta 120\"]" ] || efail "an event reads with its local time, its calendar's colour and where, a cancelled one left out"
    jq -e '.events[0].uid | length > 0' events/events.json > /dev/null || efail "an event has a uid, which tells apart two alike"
    jq -e '.calendars == [{ name: "work", color: "#3366ff", hidden: false }] and .events[0].calendar == "work"' events/events.json > /dev/null \
      || efail "a sync lists its calendars, shown unless the list hides them, and each event's calendar"
    jq -e '.updated and (has("error") | not) and (has("syncing") | not)' events/events.json > /dev/null || efail "a sync done says when, and no longer that it syncs"
    # The script subtracts 62 days in the offset of now, so across a clock change its day is read in that offset too.
    jq -e --arg from "$(TZ=UTC$(date +%z | sed -E 's/^\+/-/;t;s/^-/+/' | cut -c1-3) date -d "@$(( $(date +%s) - 62 * 86400 ))" +%F)" --arg to "$(date -d '365 days' +%F)" '.synced == { from: $from, to: $to }' events/events.json > /dev/null || efail "a sync says the days it covers"

    gets() { grep -c 'GET /work.ics' server.log; }
    before=$(gets); quick-key-calendar-sync work.yaml events/events.json; once=$(( $(gets) - before ))
    touch arm; before=$(gets); quick-key-calendar-sync work.yaml events/events.json; twice=$(( $(gets) - before ))
    [ "$once" -gt 0 ] && [ "$twice" = $((2 * once)) ] && [ ! -e events/changed ] || efail "a tick during a sync makes it sync again, once ($once, then $twice)"

    printf -- '- name: work\n  url: http://127.0.0.1:8765/work.ics\n  color: "#3366ff"\n  hidden: true\n' > hidden.yaml
    quick-key-calendar-sync hidden.yaml events/events.json && jq -e '.calendars[0].hidden == true' events/events.json > /dev/null \
      || efail "a calendar with hidden: true starts hidden"
    printf -- '- name: work\n  url: http://127.0.0.1:8765/work.ics\n  color: "#3366ff"\n  hidden: "yes"\n' > wrong.yaml
    ! quick-key-calendar-sync wrong.yaml events/events.json 2> err && grep -q "entry 1: hidden must be true or false" err && jq -e '.calendars[0].hidden == true' events/events.json > /dev/null \
      || efail "a hidden that is not true or false fails, keeping the calendars listed"

    # khal unable to read what vdirsyncer fetched: its cache a folder.
    jq '.updated = "2026-01-01T00:00"' events/events.json > old.json && mv old.json events/events.json
    rm events/khal.db && mkdir events/khal.db
    ! quick-key-calendar-sync work.yaml events/events.json && jq -e '.updated == "2026-01-01T00:00" and (.error | length > 0) and (.events | length == 1)' events/events.json > /dev/null \
      || efail "a sync whose events khal cannot read fails, saying so, keeping the last events and when they synced"
    rmdir events/khal.db

    printf -- '- name: work\n  url: http://127.0.0.1:1/secret-token/work.ics\n  color: "#3366ff"\n' > gone.yaml
    ! quick-key-calendar-sync gone.yaml events/events.json || efail "a sync whose server is gone fails"
    [ "$(events | wc -l)" = 1 ] || efail "a failed sync keeps the last events"
    jq -e '.error | startswith("work: ")' events/events.json > /dev/null || efail "a failed sync names the calendar"
    ! grep -q secret-token events/events.json || efail "a failed sync's reason leaves the address out"
    ! grep -q '127\.0\.0\.1' events/events.json || efail "a failed sync's reason leaves the host out, bare as a library names it"
    touch $out
  ''
