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

# The UID prefix of the done copy another app writes as it ticks a repeat and steps the series.
const REPEAT_DONE_COPY = "wristlist-done-"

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
  # todoman's done writes the next one anew, losing what it does not read; an edit in place would end the series.
  if $task.recurring { refuse $"($title) repeats: tick it in another app" }
  # Reopened here, another app's done copy of a repeat would be an open task beside the series.
  if $how == "reopen" and $ics =~ ('(?m)^UID:' + $REPEAT_DONE_COPY) { refuse $"($title) is a repeat's done copy: untick it in the app that ticked it" }
  # Edited in place, as todoman rewrites a task from its cache, losing what it does not read.
  # The lines a tick sets go with those folded onto them (RFC 5545), only the task's in a CalDAV file (RFC 4791), back after BEGIN:VTODO in its line endings.
  # LAST-MODIFIED too, so another client takes this change as the newer.
  let now = date now | date to-timezone UTC | format date '%Y%m%dT%H%M%SZ'
  let set = (if $how == "done" { [STATUS:COMPLETED $"COMPLETED:($now)" PERCENT-COMPLETE:100] } else { [STATUS:NEEDS-ACTION] }) | append $"LAST-MODIFIED:($now)"
  $ics
  | str replace --all --regex '(?m)^(STATUS|COMPLETED|PERCENT-COMPLETE|LAST-MODIFIED)[:;].*\n([ \t].*\n)*' ''
  | str replace --regex '(?m)^BEGIN:VTODO(\r?)\n' ($set | prepend BEGIN:VTODO | each { $in + '${1}' + "\n" } | str join)
  | save-whole $file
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
