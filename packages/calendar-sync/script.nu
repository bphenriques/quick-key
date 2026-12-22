# Syncs calendars.yaml into quick-key's events file via vdirsyncer and khal (docs/src/calendar.md), its tasks via todoman (docs/src/tasks.md).

# ISO throughout, so khal's output is read without parsing dates.
const KHAL_LOCALE = "[locale]
dateformat = %Y-%m-%d
longdateformat = %Y-%m-%d
timeformat = %H:%M
datetimeformat = %Y-%m-%dT%H:%M
longdatetimeformat = %Y-%m-%dT%H:%M"

# The day todoman's parser reads in a due with a date and no time, else nothing.
const DAY_OF = "import sys, time, parsedatetime as p
parsed, context = p.Calendar(version=p.VERSION_CONTEXT_STYLE).parse(sys.argv[1])
print(time.strftime('%Y-%m-%d', parsed) if context.hasDate and not context.hasTime else '')"

# The UID of the done copy wristlist writes as it ticks a repeat and steps the series, and this script as wristlist does: its hash of the series' UID first.
const REPEAT_DONE_COPY = '^wristlist-done-([0-9a-f]{8})-[0-9a-f]{8}$'
const DAY_NAMES = { MO: 0, TU: 1, WE: 2, TH: 3, FR: 4, SA: 5, SU: 6 }
# A date or a time, local or in UTC: the dates wristlist steps.
const DATE_VALUE = '^\d{8}(T\d{6}Z?)?$'

# The state folder's files, named once: `lists` is the folder of task lists todoman reads, `tasks` the file the shell reads.
def paths [state: path]: nothing -> record {
  {
    vdirs: ($state | path join vdirs)
    status: ($state | path join status)
    vdirsyncer: ($state | path join vdirsyncer.conf)
    khal: ($state | path join khal.conf)
    khal_db: ($state | path join khal.db)
    todoman: ($state | path join todoman.py)
    todoman_db: ($state | path join todoman.db)
    lists: ($state | path join tasks)
    tasks: ($state | path join tasks.json)
    changed: ($state | path join changed)
    lock: ($state | path join lock)
  }
}

def stamp []: nothing -> string {
  date now | format date "%Y-%m-%dT%H:%M"
}

def is-record [value]: nothing -> bool {
  ($value | describe) =~ '^record'
}

def is-string [value]: nothing -> bool {
  ($value | describe) == "string"
}

def valid-auth [auth]: nothing -> bool {
  (is-record $auth) and (is-string $auth.username?) and ((is-string $auth.password?) != (is-string $auth.passwordFile?))
}

def read-calendars [file: path]: nothing -> list {
  let name = $file | path basename
  let calendars = if ($file | path exists) { open --raw $file | from yaml | default [] } else { [] }
  if not (($calendars | describe) =~ '^(list|table)') {
    error make --unspanned { msg: $"($name): expected a list of calendars" }
  }
  # Each problem by entry and field, never the value: an address or a password is secret.
  let problems = $calendars | enumerate | each {|it|
    let c = if (is-record $it.item) { $it.item } else { {} }
    let auth = $c.basicAuth?
    [
      (if not ((is-string $c.name?) and $c.name =~ '^[A-Za-z0-9_-]+$') { "name must be letters, digits, - or _" })
      (if not (is-string $c.url?) { "url is missing" })
      (if not ((is-string $c.color?) and $c.color =~ '^#[0-9a-fA-F]{6}$') { "color must be quoted \"#rrggbb\"" })
      (if not ($auth == null or (valid-auth $auth)) { "basicAuth needs a username, and a password or a passwordFile" })
      (if not ($c.tasks? in [null true false]) { "tasks must be true or false" })
      (if not ($c.hidden? in [null true false]) { "hidden must be true or false" })
    ] | compact | each {|problem| $"entry ($it.index + 1): ($problem)" }
  } | flatten
  let repeated = $calendars | each {|c| if (is-record $c) { $c.name? } } | compact | uniq --repeated
  let problems = $problems | append ($repeated | each {|name| $"name '($name)' is used twice" })
  if ($problems | is-not-empty) {
    error make --unspanned { msg: ($problems | prepend $"($name):" | str join "\n  ") }
  }
  $calendars
}

def task-lists [calendars: list]: nothing -> list {
  $calendars | where {|c| $c.tasks? == true }
}

# The remote's login, if any; a passwordFile is read at each sync, so it can be a secret managed elsewhere.
def vdirsyncer-auth [auth]: nothing -> string {
  if $auth == null { return "" }
  let password = if $auth.password? != null {
    $"password = ($auth.password | to json --raw)"
  } else {
    $"password.fetch = ([command cat ($auth.passwordFile | path expand)] | to json --raw)"
  }
  $"\nusername = ($auth.username | to json --raw)\n($password)"
}

# A calendar of tasks syncs both ways, so a tick here reaches its server, the server winning a conflict; the rest are only read.
def vdirsyncer-config [calendars: list, at: record]: nothing -> string {
  $calendars | each {|c|
    let tasks = $c.tasks? == true
    $"
[pair ($c.name)]
a = \"($c.name)_remote\"
b = \"($c.name)_local\"
collections = null(if $tasks { (char nl) + 'conflict_resolution = "a wins"' } else { '' })

[storage ($c.name)_remote]
type = \"(if $tasks { 'caldav' } else { 'http' })\"
url = ($c.url | to json --raw)(vdirsyncer-auth $c.basicAuth?)

[storage ($c.name)_local]
type = \"filesystem\"
path = ($at.vdirs | path join $c.name | to json --raw)
fileext = \".ics\""
  } | prepend $"[general]\nstatus_path = ($at.status | to json --raw)" | str join "\n"
}

def khal-config [calendars: list, at: record]: nothing -> string {
  $calendars
  | each {|c| $"[[($c.name)]]\npath = ($at.vdirs | path join $c.name | to json --raw)\ncolor = \"($c.color)\"\nreadonly = True" }
  | prepend "[calendars]"
  | append $"[sqlite]\npath = ($at.khal_db | to json --raw)"
  | append $KHAL_LOCALE
  | str join "\n"
}

def todoman-config [lists: list, at: record]: nothing -> string {
  [
    $"path = ($at.lists | path join '*' | to json --raw)"
    $"cache_path = ($at.todoman_db | to json --raw)"
    $"default_list = ($lists | first | get name | to json --raw)"
    'date_format = "%Y-%m-%d"'
    'time_format = "%H:%M"'
    # A task added here has no due date, where todoman's default is a day later.
    'default_due = 0'
  ] | str join "\n"
}

# The first and last day the events cover, which the file says so the shell can tell a day without events from one past them.
def synced-range []: nothing -> record {
  { from: ((date now) - 62day | format date "%F"), to: ((date now) + 365day | format date "%F") }
}

# Each occurrence once: khal lists an event per day it spans, and --once would drop a repeating event's later occurrences.
def events [config: path, synced: record]: nothing -> list {
  # A day past the last, whether khal's end is a day it lists or not.
  let end = ($synced.to | into datetime) + 1day | format date "%F"
  let fields = [uid title start-date start-time end-date end-time all-day location calendar calendar-color cancelled]
  # Its exit checked here: mid-pipeline, a failure would read as no events.
  let run = ^khal -c $config list ...($fields | each {|f| [--json $f] } | flatten) $synced.from $end | complete
  if $run.exit_code != 0 {
    print -e $run.stderr
    error make --unspanned { msg: "khal could not read the events" }
  }
  $run.stdout
  | lines
  | each { from json }
  | flatten
  # A cancelled meeting is not one to go to.
  | where cancelled == ""
  | uniq-by uid start-date start-time
  | each {|e|
    let all_day = $e.all-day == "True"
    let event = {
      uid: $e.uid
      title: $e.title
      start: (if $all_day { $e.start-date } else { $"($e.start-date)T($e.start-time)" })
      end: (if $all_day { $e.end-date } else { $"($e.end-date)T($e.end-time)" })
      allDay: $all_day
      color: $e.calendar-color
      calendar: $e.calendar
    }
    if ($e.location | is-empty) { $event } else { $event | insert location $e.location }
  }
}

# todoman gives seconds since the epoch, a day's own as midnight; coreutils, as nushell's local time keeps today's offset all year.
def local-time [seconds: int]: nothing -> string {
  let time = ^date --date $"@($seconds)" "+%Y-%m-%dT%H:%M"
  if ($time | str ends-with "T00:00") { $time | str substring 0..9 } else { $time }
}

# Open tasks, and those done in the last 14 days, so a tick stays to be undone and the done ones can be shown; a due in local time.
def shown [at: record]: nothing -> list {
  let since = (date now) - 14day | format date "%Y-%m-%d"
  ^todo --config $at.todoman --porcelain list --status ANY
  | from json
  | where {|t| not $t.completed or ($t.completed_at != null and (local-time $t.completed_at) >= $since) }
  | latest-copies
  | update due {|t| if $t.due == null { null } else { local-time $t.due } }
}

# Of a series' done copies, which another app writes as it ticks one, the latest only: a copy is done, not repeating, and titled as an open series of its list.
def latest-copies []: list -> list {
  let tasks = $in
  let open = $tasks | where {|t| $t.recurring and not $t.completed } | each {|t| [$t.list $t.summary] }
  let keyed = $tasks | insert series {|t|
    if $t.completed and not $t.recurring and [$t.list $t.summary] in $open { [$t.list $t.summary] | to nuon }
  }
  let latest = $keyed | where series != null | sort-by --reverse completed_at due | uniq-by series | get id
  $keyed | where {|t| $t.series == null or $t.id in $latest } | reject series
}

# vdirsyncer's first error line, its addresses left out: one can be secret. A URL, a bare host:port, and Python's ('host', port).
def reason [stderr: string]: nothing -> string {
  let errors = $stderr | lines | where {|line| $line =~ '(?i)error' }
  if ($errors | is-empty) { return "could not sync" }
  let address = r#'https?://\S+|[\w-]+(\.[\w-]+)+:\d+|\('[^']+', \d+\)'#
  $errors | first | str replace --all --regex $address '<address>' | str replace --regex '^.*?error:\s*' '' | str trim
}

def failure [failures: list]: nothing -> string {
  $failures | group-by reason | items {|reason, failed| $"($failed.name | str join ', '): ($reason)" } | str join "; "
}

# `updated` is when the lists last synced and `error` the last sync's, so a tick or a failed sync never makes stale tasks look fresh.
def tasks-file [lists: list, shown: list, previous: record, now: string, --synced, --error: string]: nothing -> record {
  let colors = $lists | reduce --fold {} {|c, colors| $colors | insert $c.name $c.color }
  # A title names a task over a tick, which todoman numbers anew; two of one title take todoman's number, so a tick can tell them apart.
  let twins = $shown.summary | uniq --repeated
  let tasks = $shown | each {|t| {
    id: (if $t.summary in $twins { $t.id | into string } else { $t.summary })
    title: $t.summary
    due: $t.due
    done: $t.completed
    list: $t.list
    priority: ($t.priority | default 0)
    color: ($colors | get --optional $t.list | default "")
  } }
  let updated = if $synced { $now } else { $previous.updated? }
  let error = if $synced { $error } else { $error | default $previous.error? }
  # In calendars.yaml's order, so a list keeps its digit while it shows no task, and the first is where an add lands.
  let content = { updated: $updated, error: $error, lists: ($lists | each {|c| { name: $c.name, color: $c.color } }), tasks: $tasks }
  $content | reject ...($content | columns | where {|c| ($content | get $c) == null })
}

# Replaced whole, so the shell never reads half a file.
def save-whole [file: path] {
  $in | save -f $"($file).tmp"
  mv -f $"($file).tmp" $file
}

def drop-tasks [at: record] {
  rm -rf $at.lists $at.tasks
}

# Only the calendars of tasks, linked into a folder of their own: todoman reads every calendar its glob finds.
def write-todoman-config [lists: list, relative: path] {
  # Whole, as the links and todoman both read it from elsewhere.
  let at = paths ($relative | path expand)
  rm -rf $at.lists
  mkdir $at.lists
  for c in $lists { ^ln -s ($at.vdirs | path join $c.name) ($at.lists | path join $c.name) }
  todoman-config $lists $at | save -f $at.todoman
}

def write-tasks [lists: list, state: path, --synced, --error: string] {
  let at = paths $state
  let previous = try { open $at.tasks } catch { {} }
  # One line, as quick-key reads a plugin's file.
  tasks-file $lists (shown $at) $previous (stamp) --synced=$synced --error=$error | to json --raw | save-whole $at.tasks
}

def write-events [file: path, content: record] {
  $content | to json | save-whole $file
}

# One at a time, so a failure names its calendar and keeps its last events; discover is a no-op once the pairs are known.
def sync-calendars [config: path, calendars: list]: nothing -> list {
  let discovered = ^vdirsyncer -c $config discover | complete
  if $discovered.exit_code != 0 {
    return ($calendars | each {|c| { name: $c.name, reason: (reason $discovered.stderr) } })
  }
  $calendars | each {|c|
    let run = ^vdirsyncer -c $config sync $c.name | complete
    # The server wins, so a list emptied there empties here; one emptied here still refuses, as forcing it would empty the server.
    let run = if ($run.stderr | str contains $'Storage "($c.name)_remote" was completely emptied') {
      ^vdirsyncer -c $config sync --force-delete $c.name | complete
    } else { $run }
    if $run.exit_code != 0 { { name: $c.name, reason: (reason $run.stderr) } }
  } | compact
}

# This script's subcommand, under the state's lock: a tick and a sync's rewrite of the tasks file never interleave, and neither waits on the network.
def locked [events_file: path, ...args] {
  # Callers pass "--" quoted, so it reaches the inner call: a bare one would end this command's own flags.
  ^flock (paths ($events_file | path dirname)).lock nu $env.CURRENT_FILE ...$args
}

# A repeat ticks as wristlist ticks one (its docs/rules/sync.md, rule 7), so each app reads the other's copies and steps.

# An iCalendar text's lines, each with those folded onto it (RFC 5545): `raw` as written but its line end, `text` unfolded.
def ical-lines [ics: string]: nothing -> list {
  $ics | str replace --all "\r\n" "\n" | str replace --regex '\n$' '' | split row --regex '\n(?![ \t])'
  | each {|raw| { raw: $raw, text: ($raw | str replace --all --regex '\n[ \t]' '') } }
}

def prop [text: string]: nothing -> any {
  let p = $text | parse --regex '^(?<name>[A-Za-z0-9-]+)(?<params>(?:[^:"]|"[^"]*")*):(?<value>.*)$'
  if ($p | is-empty) { null } else { $p.0 | update name { str uppercase } }
}

# The first VTODO's own properties with their line's index, its alarms' lines, and the line its components or its end begin on.
def todo-block [lines: list]: nothing -> record {
  mut depth = -1
  mut alarm = false
  mut own = []
  mut alarms = []
  mut nested = -1
  for it in ($lines | enumerate) {
    let t = $it.item.text
    if $depth < 0 {
      if $t =~ '(?i)^BEGIN:VTODO$' { $depth = 0 }
      continue
    }
    if $depth == 0 and $t =~ '(?i)^END:VTODO$' {
      if $nested < 0 { $nested = $it.index }
      break
    }
    let begins = $t =~ '(?i)^BEGIN:'
    if $depth == 0 and $begins {
      if $nested < 0 { $nested = $it.index }
      $alarm = $t =~ '(?i)^BEGIN:VALARM$'
    }
    if $depth > 0 or $begins {
      if $alarm { $alarms = $alarms | append $it.index }
    } else {
      let p = prop $t
      if $p != null { $own = $own | append ($p | insert index $it.index) }
    }
    if $begins { $depth += 1 } else if $t =~ '(?i)^END:' { $depth -= 1 }
  }
  { own: $own, alarms: $alarms, nested: $nested }
}

# wristlist's rewrite: the first VTODO's properties in `set` (a whole line, null to drop it; one it lacks goes before its components), LAST-MODIFIED and
# DTSTAMP now, its alarms gone with --no-alarms; every other line as written. In CRLF, as wristlist writes.
def rewrite [ics: string, set: record, now: string, --no-alarms]: nothing -> string {
  let lines = ical-lines $ics
  let todo = todo-block $lines
  let names = $todo.own | each { get name }
  let first = $todo.own | uniq-by name | each { get index }
  let added = $set | items {|name, line| if $line != null and $name not-in $names { $line } } | compact
  $lines | enumerate | each {|l|
    let p = $todo.own | where index == $l.index | get 0?
    let line = if $no_alarms and $l.index in $todo.alarms {
      null
    } else if $p != null and $p.name in ($set | columns) {
      if $l.index in $first { $set | get $p.name }
    } else if $p != null and $p.name in [LAST-MODIFIED DTSTAMP] {
      $"($p.name):($now)"
    } else { $l.item.raw }
    (if $l.index == $todo.nested { $added } else { [] }) | append $line
  } | flatten | compact | each { str replace --all "\n" "\r\n" } | append "" | str join "\r\n"
}

# An RRULE as wristlist reads it, else null: a part but FREQ, INTERVAL, BYDAY of plain days, COUNT, UNTIL and WKST, or a count of 0, it cannot step.
def parse-rule [value: string]: nothing -> any {
  let parts = $value | str uppercase | split row ';' | each { split row --number 2 '=' }
  if ($parts | any {|p| ($p | length) < 2 or $p.0 not-in [FREQ INTERVAL BYDAY COUNT UNTIL WKST] }) { return null }
  let r = $parts | reduce --fold {} {|p, r| $r | upsert $p.0 $p.1 }
  let days = if $r.BYDAY? == null { [] } else { $r.BYDAY | split row ',' }
  if ($days | any {|d| $d not-in ($DAY_NAMES | columns) }) { return null }
  let number = {|v| if $v =~ '^\d+$' { $v | into int } else { 0 } }
  let count = if $r.COUNT? != null { do $number $r.COUNT }
  let rule = { freq: $r.FREQ?, interval: (do $number ($r.INTERVAL? | default "1")), days: ($days | each {|d| $DAY_NAMES | get $d } | uniq | sort), count: $count, until: $r.UNTIL? }
  if $rule.interval < 1 or $rule.count == 0 { null } else { $rule }
}

# How wristlist's presets step: by `days`, by `months`, or to the next weekday in `set` (Monday 0); null for any other rule.
def step-of [rule: record]: nothing -> any {
  let plain = $rule.days | is-empty
  match [$rule.freq $rule.interval] {
    [DAILY 1] => (if $plain { { days: 1 } } else { { set: $rule.days } })
    [WEEKLY 1] => (if $plain { { days: 7 } } else { { set: $rule.days } })
    [WEEKLY 2] if $plain => { days: 14 }
    [MONTHLY $n] if $plain and $n in [1 3 6] => { months: $n }
    [YEARLY 1] if $plain => { months: 12 }
    _ => null
  }
}

def day-of [value: string]: nothing -> datetime {
  $"($value | str substring 0..7)+0000" | into datetime --format "%Y%m%d%z"
}

def day-text []: datetime -> string {
  format date "%Y%m%d"
}

# The same day n months on, or null when that month lacks it: RFC 5545 skips such dates.
def add-months [day: datetime, n: int]: nothing -> any {
  let d = $day | into record
  let index = $d.year * 12 + $d.month - 1 + $n
  try { $"($index // 12)-($index mod 12 + 1)-($d.day)+0000" | into datetime --format "%Y-%m-%d%z" } catch { null }
}

def next-day [day: datetime, step: record]: nothing -> datetime {
  if $step.days? != null { return ($day + 1day * $step.days) }
  if $step.set? != null { return (1..7 | each {|k| $day + 1day * $k } | where {|d| (($d | format date "%u" | into int) - 1) in $step.set } | first) }
  1..100 | each {|i| add-months $day ($step.months * $i) } | compact | first
}

# Seconds since the epoch of a time in UTC, or of any other in the local zone, as wristlist reads a TZID; coreutils, as local-time says.
def instant [value: string]: nothing -> int {
  let t = $value | parse --regex '^(\d{4})(\d\d)(\d\d)T(\d\d)(\d\d)(\d\d)(Z?)$' | first
  ^date --date $"($t.capture0)-($t.capture1)-($t.capture2) ($t.capture3):($t.capture4):($t.capture5)(if $t.capture6 == 'Z' { ' UTC' })" +%s | into int
}

# Whether an occurrence is past UNTIL, which it may fall on; a date on either side compares by day.
def past-until [value: string, until: any]: nothing -> bool {
  if $until == null or $until !~ $DATE_VALUE { return false }
  if ($value | str length) == 8 or ($until | str length) == 8 { return ((day-of $value) > (day-of $until)) }
  (instant $value) > (instant $until)
}

# A date moved by whole days in its own form; a time in UTC keeps its local time of day, as wristlist's watch shows it.
def shift [value: string, days: int]: nothing -> string {
  let move = {|v| $"(day-of $v | $in + 1day * $days | day-text)($v | str substring 8..)" }
  if not ($value | str ends-with Z) { return (do $move $value) }
  let local = ^date --date $"@(instant $value)" "+%Y%m%dT%H%M%S"
  ^date --utc --date $"@(instant (do $move $local))" "+%Y%m%dT%H%M%SZ"
}

# A date as wristlist writes one: a day as a DATE, a time in its form, a local one with the parameters of `model` (its TZID).
def date-line [name: string, model: record, value: string]: nothing -> string {
  if ($value | str length) == 8 { $"($name);VALUE=DATE:($value)" } else if ($value | str ends-with Z) { $"($name):($value)" } else { $"($name)($model.params):($value)" }
}

# wristlist's gate: one VTODO, one RRULE of its presets, no RDATE, EXDATE or override, and dates it reads; the series, else null.
# DURATION is left out too, where wristlist reads one as the due.
def series-of [ics: string]: nothing -> any {
  let lines = ical-lines $ics
  let own = (todo-block $lines).own
  let names = $own | each { get name }
  let todos = $lines | where {|l| $l.text =~ '(?i)^BEGIN:VTODO$' } | length
  if $todos != 1 or ([RECURRENCE-ID RDATE EXDATE DURATION] | any {|n| $n in $names }) or ($names | where $it == RRULE | length) != 1 { return null }
  let p = $own | uniq-by name | reduce --fold {} {|p, r| $r | insert $p.name $p }
  let anchor = $p.DTSTART? | default $p.DUE?
  if $anchor == null or ([$p.DTSTART? $p.DUE?] | compact | any {|d| $d.value !~ $DATE_VALUE }) { return null }
  let at = try { day-of $anchor.value } catch { null }
  let rule = parse-rule $p.RRULE.value
  let step = if $rule != null { step-of $rule }
  if $at == null or $step == null { return null }
  let status = $p.STATUS?.value? | default "" | str uppercase
  { uid: $p.UID?.value?, rule: $rule, text: $p.RRULE.value, step: $step, anchor: $anchor, at: $at, start: $p.DTSTART?, due: $p.DUE?, status: $status }
}

# FNV-1a of the UTF-8 bytes, as wristlist hashes a UID.
def fnv1a32 [text: string]: nothing -> int {
  $text | encode utf-8 | chunks 1 | reduce --fold 0x811c9dc5 {|b, h| ($h | bits xor ($b | into int)) * 0x01000193 | bits and 0xffffffff }
}

def hex8 [n: int]: nothing -> string {
  $n | format number | get lowerhex | str substring 2.. | fill --alignment right --character '0' --width 8
}

# The done copy of the series' occurrence on that day: the same UID at every attempt, from either app.
def copy-uid [uid: string, day: string]: nothing -> string {
  $"wristlist-done-(hex8 (fnv1a32 $uid))-(hex8 (fnv1a32 $"($uid)\n($day)"))"
}

def status-set [done: bool, now: string]: nothing -> record {
  if $done {
    { STATUS: "STATUS:COMPLETED", COMPLETED: $"COMPLETED:($now)", "PERCENT-COMPLETE": "PERCENT-COMPLETE:100" }
  } else { { STATUS: "STATUS:NEEDS-ACTION", COMPLETED: null, "PERCENT-COMPLETE": null } }
}

# The series' dates moved by whole days; one with only a start takes a due, as a tick on wristlist's watch gives it.
def moved [s: record, days: int]: nothing -> record {
  let due = $s.due | default $s.start
  let start = if $s.start == null { {} } else { { DTSTART: (date-line DTSTART $s.start (shift $s.start.value $days)) } }
  $start | insert DUE (date-line DUE $due (shift $due.value $days))
}

def counted [s: record, by: int]: nothing -> record {
  if $s.rule.count == null or $by == 0 { return {} }
  { RRULE: ("RRULE:" + ($s.text | str replace --regex '(?i)(^|;)COUNT=\d+' ('${1}COUNT=' + ($s.rule.count + $by | into string)))) }
}

def is-done [ics: string]: nothing -> bool {
  let own = (todo-block (ical-lines $ics)).own
  let status = $own | where name == STATUS | get 0?.value? | default "" | str uppercase
  $status == COMPLETED or ($status == "" and COMPLETED in ($own | each { get name }))
}

# A series' tick: the occurrence's done copy beside it, once, then the series on its next date, COUNT down; the last occurrence completes where it stands.
def tick-series [file: path, ics: string, s: record, now: string] {
  let uid = copy-uid $s.uid ($s.at | day-text)
  let copy = glob ($file | path dirname | path join "*.ics") | where {|f| (open --raw $f) =~ ('(?m)^UID:' + $uid + '\r?$') } | get 0?
  let next = next-day $s.at $s.step
  let days = ($next - $s.at) / 1day | math round
  let last = $s.rule.count == 1 or (past-until $"($next | day-text)($s.anchor.value | str substring 8..)" $s.rule.until)
  if $copy != null {
    let c = open --raw $copy
    if not ((is-done $c) or $c =~ '(?im)^STATUS:CANCELLED\r?$') { rewrite $c (status-set true $now) $now | save-whole $copy }
  } else if not $last {
    let set = { UID: $"UID:($uid)", RRULE: null, SEQUENCE: null } | merge (status-set true $now)
    let set = $set | merge { DTSTAMP: $"DTSTAMP:($now)", CREATED: $"CREATED:($now)", "LAST-MODIFIED": $"LAST-MODIFIED:($now)" }
    rewrite $ics $set $now --no-alarms | save-whole ($file | path dirname | path join $"($uid).ics")
  }
  let set = if $copy == null and $last { status-set true $now } else {
    status-set false $now | merge (moved $s $days) | merge (counted $s (if $copy == null { -1 } else { 0 }))
  }
  rewrite $ics $set $now | save-whole $file
}

# The untick of wristlist's done copy of a series open in its list: the series back on the copy's dates if it stands past them, COUNT up, and the copy gone.
# False, touching nothing, for another copy.
def untick-copy [file: path, ics: string, now: string]: nothing -> bool {
  let own = (todo-block (ical-lines $ics)).own
  let hash = $own | where name == UID | get 0?.value? | default "" | parse --regex $REPEAT_DONE_COPY | get 0?.capture0?
  let anchor = [DTSTART DUE] | each {|n| $own | where name == $n | get 0? } | compact | get 0?
  if $hash == null or $anchor == null or $anchor.value !~ $DATE_VALUE { return false }
  let series = glob ($file | path dirname | path join "*.ics") | each {|f| { file: $f, ics: (open --raw $f) } }
  | where {|c| $c.ics =~ '(?im)^RRULE[;:]' } | insert s {|c| series-of $c.ics }
  | where {|c| $c.s != null and $c.s.uid != null and $c.s.status not-in [COMPLETED CANCELLED] and (hex8 (fnv1a32 $c.s.uid)) == $hash }
  if ($series | is-empty) { return false }
  let c = $series | first
  let days = ((day-of $anchor.value) - $c.s.at) / 1day | math round
  if $days < 0 { rewrite $c.ics (moved $c.s $days | merge (counted $c.s 1)) $now | save-whole $c.file }
  rm $file
  true
}

# Why a tick or an add failed, alone on stderr's last line, which the tasks plugin shows; nushell's own report would end in its frame.
def refuse [msg: string] {
  print -e $msg
  exit 1
}

def main [calendars_file: path, events_file: path] {
  # It holds the calendars' addresses and logins.
  let state = $events_file | path dirname
  let at = paths $state
  mkdir $state
  ^chmod 700 $state
  let previous = if ($events_file | path exists) { try { open $events_file } catch { {} } } else { {} }
  let kept = {
    updated: ($previous.updated? | default (stamp)), synced: $previous.synced?, calendars: ($previous.calendars? | default []), events: ($previous.events? | default [])
  }

  let calendars = try { read-calendars $calendars_file } catch {|e|
    write-events $events_file ($kept | insert error $e.msg)
    error make --unspanned { msg: $e.msg }
  }
  if ($calendars | is-empty) {
    print $"No calendars in ($calendars_file), so no events."
    drop-tasks $at
    rm -f $events_file
    return
  }
  # In this file's order, so a calendar keeps its digit in the menu's list; `hidden` is how it starts there.
  let listed = $calendars | each {|c| { name: $c.name, color: $c.color, hidden: ($c.hidden? == true) } }
  write-events $events_file ($kept | upsert calendars $listed | insert syncing true)

  for c in $calendars { mkdir ($at.vdirs | path join $c.name) }
  vdirsyncer-config $calendars $at | save -f $at.vdirsyncer
  khal-config $calendars $at | save -f $at.khal

  # A tick or an add while this syncs asks for a sync that systemd folds into this one: sync again, once, so it reaches its server now.
  rm -f $at.changed
  let first = sync-calendars $at.vdirsyncer $calendars
  let failures = if ($at.changed | path exists) {
    rm -f $at.changed
    sync-calendars $at.vdirsyncer $calendars
  } else { $first }
  # A khal that fails keeps the last events and fails the sync, as vdirsyncer's would.
  let read = try { let synced = synced-range; { synced: $synced, events: (events $at.khal $synced) } } catch {|e| $kept | insert error $e.msg }
  let now = stamp

  let lists = task-lists $calendars
  if ($lists | is-empty) {
    drop-tasks $at
  } else {
    let failed = $failures | where name in $lists.name
    # Only a sync that fetched a list makes the tasks newer, as the events.
    let synced = if ($failed | length) < ($lists | length) { [--synced] } else { [] }
    locked $events_file tasks $calendars_file $events_file ...$synced ...(if ($failed | is-empty) { [] } else { [--error (failure $failed)] })
  }

  let errors = [(if ($failures | is-not-empty) { failure $failures }) $read.error?] | compact
  if ($errors | is-empty) {
    write-events $events_file { updated: $now, synced: $read.synced, calendars: $listed, events: $read.events }
  } else {
    # Only a sync that fetched something, and read it, makes the events newer.
    let updated = if $read.error? != null or ($failures | length) == ($calendars | length) { $kept.updated } else { $now }
    write-events $events_file { updated: $updated, synced: $read.synced, calendars: $listed, events: $read.events, error: ($errors | str join "; ") }
    exit 1
  }
}

# Writes the tasks file from what is already synced, without syncing: `--synced` after a sync that fetched the lists, `--error` after one that failed.
def "main tasks" [calendars_file: path, events_file: path, --synced, --error: string] {
  let state = $events_file | path dirname
  let lists = task-lists (read-calendars $calendars_file)
  write-todoman-config $lists $state
  write-tasks $lists $state --synced=$synced --error=$error
}

# Ticks a task off by its id and title in the tasks file, and writes that file again; the next sync takes it to its server.
def "main done" [calendars_file: path, events_file: path, id: string, title: string] {
  locked $events_file tick "--" done $calendars_file $events_file $id $title
}

def "main reopen" [calendars_file: path, events_file: path, id: string, title: string] {
  locked $events_file tick "--" reopen $calendars_file $events_file $id $title
}

# done and reopen act under the lock on the shown task with that title, open or done, whatever its id: a tick queued behind another may carry an old number.
# Of two alike, the one todoman numbers `id`, else the first, as they read the same.
def "main tick" [how: string, calendars_file: path, events_file: path, id: string, title: string] {
  let state = $events_file | path dirname
  let at = paths $state
  let alike = shown $at | where {|t| $t.summary == $title and $t.completed == ($how == "reopen") }
  if ($alike | is-empty) { refuse "tasks changed, try again" }
  let task = $alike | where {|t| ($t.id | into string) == $id } | append $alike | first
  let id = $task.id
  # A series with instances of its own in one file, which todoman lists as one and an edit would change whole.
  let file = ^todo --config $at.todoman path $id | str trim
  let ics = open --raw $file
  if ($ics | parse --regex '(?m)^(BEGIN:VTODO)\r?$' | length) > 1 { refuse $"the file of ($title) holds more than one task: tick it in your calendar app" }
  let now = date now | date to-timezone UTC | format date '%Y%m%dT%H%M%SZ'
  if $task.recurring {
    # todoman's done writes the next one anew, losing what it does not read: a series wristlist cannot step is left to an app that keeps it whole.
    let s = series-of $ics
    if $s == null or $s.status == CANCELLED or ($how == "done" and $s.status == COMPLETED) { refuse $"($title) repeats: tick it in another app" }
    # A series done reopens on the occurrence it completed on, its last.
    if $how == "done" { tick-series $file $ics $s $now } else { rewrite $ics (status-set false $now) $now | save-whole $file }
  } else if not ($how == "reopen" and (untick-copy $file $ics $now)) {
    # Reopened here, a copy of a series gone or another app's would be an open task beside the series.
    if $how == "reopen" and $ics =~ '(?m)^UID:wristlist-done-' { refuse $"($title) is a repeat's done copy: untick it in the app that ticked it" }
    # Edited in place, as todoman rewrites a task from its cache, losing what it does not read.
    # The lines a tick sets go with those folded onto them (RFC 5545), only the task's in a CalDAV file (RFC 4791), back after BEGIN:VTODO in its line endings.
    # LAST-MODIFIED too, so another client takes this change as the newer.
    let set = (if $how == "done" { [STATUS:COMPLETED $"COMPLETED:($now)" PERCENT-COMPLETE:100] } else { [STATUS:NEEDS-ACTION] }) | append $"LAST-MODIFIED:($now)"
    $ics
    | str replace --all --regex '(?m)^(STATUS|COMPLETED|PERCENT-COMPLETE|LAST-MODIFIED)[:;].*\n([ \t].*\n)*' ''
    | str replace --regex '(?m)^BEGIN:VTODO(\r?)\n' ($set | prepend BEGIN:VTODO | each { $in + '${1}' + "\n" } | str join)
    | save-whole $file
  }
  touch $at.changed
  write-tasks (task-lists (read-calendars $calendars_file)) $state
}

# Adds a task to the first list by its title, its due as typed and `high` or nothing, and writes the tasks file again; the next sync takes it to its server.
def "main add" [calendars_file: path, events_file: path, title: string, due: string = "", priority: string = ""] {
  locked $events_file create "--" $calendars_file $events_file $title $due $priority
}

# A due typed without a time as its day, where todoman would write 09:00 or this minute; any other as typed, for todoman to read or refuse.
def typed-due [due: string]: nothing -> string {
  let day = ^python3 -I -c $DAY_OF $due | str trim
  if $day == "" { $due } else { $day }
}

# What add runs under the lock; todoman's default list is the first, and todoman reads the due, refusing one it cannot.
def "main create" [calendars_file: path, events_file: path, title: string, due: string = "", priority: string = ""] {
  let state = $events_file | path dirname
  let at = paths $state
  let flags = (if $due != "" { [--due (typed-due $due)] } else { [] }) ++ (if $priority != "" { [--priority $priority] } else { [] })
  let run = ^todo --config $at.todoman new ...$flags -- $title | complete
  if $run.exit_code != 0 { refuse ($run.stderr | str trim | lines | last | default "" | str replace --regex '^Error: ' '') }
  touch $at.changed
  # Said, so a retry does not add it twice.
  try { write-tasks (task-lists (read-calendars $calendars_file)) $state } catch {|e| refuse $"added, but the tasks file was not written: ($e.msg)" }
}
