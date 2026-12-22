# A repeat's tick and untick against wristlist's own: run after script.nu is sourced, with the folder of cases in $env.CASES.
# Each <case>.ics is a series; .step, .copy (its UID, then the file) and .undo are what wristlist's src/pkjs/core writes for it, in node.

def check [what: string, got: any, want: any] {
  if $got != $want {
    print $"not ok - ($what)\n  got:  ($got | to nuon)\n  want: ($want | to nuon)"
    exit 1
  }
}

# wristlist's bytes.fnv1a32, as its repeat.hex8 prints it.
for c in [['' '811c9dc5'] ['w' 'f20c3f36'] ['water@example.org' 'df9257ae'] ['café 🌱' 'c55b7f29']] {
  check $"fnv1a32 of '($c.0)'" (hex8 (fnv1a32 $c.0)) $c.1
}
check "a copy's UID" (copy-uid 'w' '20261213') 'wristlist-done-f20c3f36-b4548ff5'

let next = [
  ['FREQ=DAILY' '20261215' '20261216']
  ['FREQ=WEEKLY;BYDAY=MO,TU,WE,TH,FR' '20261218' '20261221']
  ['FREQ=DAILY;BYDAY=MO,TU,WE,TH,FR' '20261218' '20261221']
  ['FREQ=WEEKLY;BYDAY=SA,SU' '20261219' '20261220']
  ['FREQ=WEEKLY;BYDAY=SA,SU' '20261220' '20261226']
  ['FREQ=WEEKLY' '20261215' '20261222']
  ['FREQ=WEEKLY;BYDAY=TU' '20261215' '20261222']
  ['FREQ=WEEKLY;INTERVAL=2' '20261215' '20261229']
  ['FREQ=WEEKLY;INTERVAL=2;UNTIL=20271231' '20261215' '20261229']
  ['FREQ=MONTHLY' '20261231' '20270131']
  ['FREQ=MONTHLY' '20270131' '20270331']
  ['FREQ=MONTHLY;INTERVAL=3' '20261130' '20270530']
  ['FREQ=MONTHLY;INTERVAL=6' '20261215' '20270615']
  ['FREQ=YEARLY' '20261215' '20271215']
  ['FREQ=YEARLY' '20280229' '20320229']
  ['FREQ=WEEKLY;BYDAY=MO,WE,FR' '20261216' '20261218']
  ['FREQ=WEEKLY;BYDAY=MO,WE,FR;WKST=SU' '20261218' '20261221']
  ['freq=weekly;byday=mo,we,fr' '20261218' '20261221']
]
for c in $next {
  check $"($c.0) from ($c.1)" (next-day (day-of $c.1) (step-of (parse-rule $c.0)) | day-text) $c.2
}
let unnamed = [
  'FREQ=DAILY;INTERVAL=3' 'FREQ=MONTHLY;BYMONTHDAY=15' 'FREQ=MONTHLY;BYDAY=1MO' 'FREQ=WEEKLY;INTERVAL=2;BYDAY=MO,WE' 'FREQ=YEARLY;INTERVAL=2'
  'FREQ=HOURLY' 'FREQ=WEEKLY;BYSETPOS=1' 'FREQ=DAILY;COUNT=0' 'FREQ=DAILY;BYDAY=' 'FREQ=DAILY;'
]
for rule in $unnamed {
  let r = parse-rule $rule
  check $"($rule) is no preset" (if $r != null { step-of $r }) null
}

let todo = {|lines| ['BEGIN:VCALENDAR' 'BEGIN:VTODO' 'UID:series' ...$lines 'END:VTODO' 'END:VCALENDAR'] | str join "\r\n" }
let daily = ['DTSTART;VALUE=DATE:20261215' 'DUE;VALUE=DATE:20261215' 'RRULE:FREQ=DAILY']
check "the gate passes a daily series" (series-of (do $todo $daily) | get step) { days: 1 }
check "the gate anchors on the due without a start" (series-of (do $todo ['DUE;VALUE=DATE:20261215' 'RRULE:FREQ=DAILY']) | get anchor.name) 'DUE'
let refused = [
  [...$daily 'EXDATE;VALUE=DATE:20261216']
  [...$daily 'RDATE;VALUE=DATE:20261230']
  [...$daily 'RRULE:FREQ=WEEKLY']
  [...$daily 'STATUS:CANCELLED' 'RECURRENCE-ID;VALUE=DATE:20261216']
  ['RRULE:FREQ=DAILY']
  ['DTSTART;VALUE=DATE:20261215' 'RRULE:FREQ=DAILY;INTERVAL=2']
  ['DTSTART:20261222' 'DUE:20261222T100000+0100' 'RRULE:FREQ=DAILY']
  ['DTSTART;VALUE=DATE:20261222' 'DUE:' 'RRULE:FREQ=DAILY']
  ['DTSTART;VALUE=DATE:20261222' 'DUE;VALUE=DATE:2026-12-22' 'RRULE:FREQ=DAILY']
  ['DTSTART:20261222' 'DURATION:P1D' 'RRULE:FREQ=DAILY']
]
for lines in $refused { check $"the gate refuses ($lines | str join ' ')" (series-of (do $todo $lines)) null }
let override = (do $todo $daily) + "\r\nBEGIN:VTODO\r\nUID:series\r\nRECURRENCE-ID;VALUE=DATE:20261216\r\nEND:VTODO"
check "the gate refuses an override" (series-of $override) null

check "UNTIL as a date bounds a day" (past-until '20261216' '20261215') true
check "UNTIL may fall on the occurrence" (past-until '20261215' '20261215T235959Z') false
check "UNTIL as a time bounds a time" (past-until '20261216T090000Z' '20261216T090000Z') false
check "UNTIL in UTC bounds a local time" (past-until '20261216T090000' '20261216T085959Z') true
check "a time in UTC keeps its local time of day over a clock change" [(shift '20270326T090000Z' 7) (shift '20270402T080000Z' -7)] ['20270402T080000Z' '20270326T090000Z']
check "a local time keeps its time" (shift '20261218T090000' 3) '20261221T090000'

# Each case ticked, as `main tick` does, then its copy unticked: the files as wristlist writes them, byte for byte.
for case in (glob ($env.CASES | path join "*.ics")) {
  let name = $case | path parse | get stem
  let want = {|ext| open --raw ($env.CASES | path join $"($name).($ext)") }
  let dir = $name | path expand
  mkdir $dir
  let file = $dir | path join "series.ics"
  cp $case $file
  tick-series $file (open --raw $case) (series-of (open --raw $case)) '20261215T120000Z'
  check $"($name): the series stepped" (open --raw $file) (do $want step)
  let copies = glob ($dir | path join "wristlist-done-*.ics")
  if not ($env.CASES | path join $"($name).copy" | path exists) {
    check $"($name): the last occurrence leaves no copy" $copies []
    continue
  }
  check $"($name): its copy" ($copies | each {|f| [($f | path parse | get stem) (open --raw $f)] }) [(do $want copy | parse --regex '(?s)^(?<uid>[^\n]*)\n(?<ics>.*)$' | values | flatten)]
  # Ticked again where it stood, as wristlist after a write that failed: its copy found as it was, none added, COUNT not counted twice.
  let stepped = open --raw $file
  let copy = open --raw $copies.0
  tick-series $file (open --raw $case) (series-of (open --raw $case)) '20261215T130000Z'
  let rules = [$case $file] | each {|f| series-of (open --raw $f) | get rule }
  check $"($name): one copy per occurrence" [(glob ($dir | path join "wristlist-done-*.ics") | length) (open --raw $copies.0) $rules.1] [1 $copy $rules.0]
  $stepped | save -f $file
  check $"($name): the untick of its copy" (untick-copy $copies.0 (open --raw $copies.0) '20261216T120000Z') true
  check $"($name): the series back" (open --raw $file) (do $want undo)
  check $"($name): its copy gone" ($copies.0 | path exists) false
}
print "ok - repeats tick and untick as wristlist's"
