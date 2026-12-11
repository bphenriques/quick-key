# Tasks

The `tasks` plugin lists tasks on digits. A digit ticks one off or unticks it. Its `add` action writes a new task in the menu's input, to the first list.

With `programs.quick-key.calendarSync.enable` and one calendar with `tasks: true` in its list, these settings dock your tasks above the starter's rows:

```nix
plugins.tasks = {
  file = config.programs.quick-key.calendarSync.tasksFile;
  inherit (config.programs.quick-key.calendarSync.exec) done reopen add sync;
  sort = "due";
  completed = "hidden";
};
menu.layout = [ "input" { level = "t"; } "body" "bar" ];
menu.entries = [ { key = "t"; desc = "Tasks"; list = "tasks"; submenu = [
  { key = "s"; desc = "Sort..."; action = "sort"; }
  { key = "d"; desc = "Done..."; action = "completed"; }
  { key = "l"; desc = "Lists..."; action = "lists"; }
  { key = "+"; desc = "New task..."; action = "add"; }
]; } ];
```

## A task's row

A task's due date is on its right, whole, a long title shortening instead. Before it sits its priority as an icon (the `glyphs` setting's `priorities`: `high` for 1 to 4, `low` for 6 to 9, as iCalendar groups them; medium, 5, shows none). After it sits its list's colour as a dot, while the file holds more than one list.

A task is late once its time has passed, or the day after its date when it has no time. A late task shows in the warning colour, with an alarm before its date.

A ticked task keeps its digit, dim and struck through, so the same key unticks it. With no tasks, the level says so.

## A new task

The `add` action opens the input, where `/` filters, and nothing else moves. `t +` opens the menu on it. It takes keys as an [input](menu.md#input) does: every other key dims while it has the text, and the bar shows `RET add` and `ESC clear`. Without the `add` command, or in a layout without an input, the action dims; leave its entry out for a list you only read. The action has no icon, so a [crowded bar](menu-detail.md#a-crowded-bar) keeps the level's labels.

- `RET` adds the task and leaves the input empty for the next. `C-S-RET` adds it and closes the menu.
- `ESC` clears the input, then leaves it.
- Unsent text stays over closing the menu and over filtering, and comes back with the action.

quick-key splits the text and never reads a date:

- A leading `!` marks the task high, its icon showing on the input's right as you type it. With several lists, the first one's colour shows beside it, where the task lands.
- The text after the last ` @` is its due, as typed (`Pay rent @fri 18:00`). A title holding ` @word` ends with ` @` (`Ping @maria about rent @`).

`add` is given the title, the due as typed (empty without one) and `high` (else empty). The command reads the date: an `add` that reads only its title drops it. A text with no title is not sent.

A sent task stays at the top, with a spinner and no digit, until its command is done and the file lists it. It takes a row of the list's limit, the last task leaving, so the list never grows past it. It then takes the first digit, with the date the command read, and moves to its place as the menu next opens, so a short docked list never hides it.

A task is never edited or deleted here. Tick a mistyped add off, or fix it in your calendar app or task tool.

## Ticking

A tick shows at once. Each command runs after the ones before it. A press while its task's command waits takes that command back, so a task has at most one command running and one waiting.

When a command fails:

- The level shows the file's state again and says so, with the last line the command wrote to stderr, until the menu next opens.
- A failed add gives its text back to the input, selected, unless you are typing another. Failing after the menu closed (`C-S-RET`), its reason and text stay over the next opening.
- A tick the file still does not have five seconds after its command shows the file's state again too.

## The status

The status counts the late tasks beside an alarm, in the warning colour, when there are any. Otherwise it counts the open tasks due by today, up to `9+`. Its fields are `title` (the most urgent: late first, then by due, whatever the sort), `count` and `updated`.

## Sort and done

`sort` orders the tasks: `due` (undated last), `priority` (highest first, unset last), `title`, or `list` (by list, then due). Under each, those done before the menu opened come after the open ones.

`completed` says what the done ones show:

- `hidden` hides those done before the menu opened. Filtering (`/`) still finds them.
- `shown` shows them.
- `only` shows only them, each with when it was done in place of its due date.

The plugin's `sort` and `completed` actions open these as choices on digits (`By due date`, `Hide done`), the one in use marked, beside the tasks ([Actions](menu.md#actions)). A digit picks one, kept over a restart, and the tasks beneath reorder: `t s 2` always sorts by priority. The arrows or the pointer on one show it in the tasks beneath without keeping it, and `ESC` puts back the one in use. With `cycle = true` on its entry, `t s` steps to the next one instead, past the last to the first.

The one in use shows beside the action (`Sort... by due date`, `Done... hidden`) and as its icon (`sortIcons` and `completedIcons`, by value).

## Lists

The `lists` action shows the lists the file names, in its order, each with its colour, so a list keeps its digit with no tasks. A digit hides a list or shows it again, its tasks leaving the level beneath or coming back at once. The choices stay open to flip another, and the choice is kept over a restart. `qs -c quick-key ipc call tasks action "lists personal"` flips one too.

- A hidden list's tasks leave the level, the status, its late count and the reminders.
- While some are hidden, the action says how many show (`Lists... 2/3`), on the bar too while its choices are open, and an empty level says `No tasks in the lists shown`.
- With one list, shown, the action dims.
- Only the first nine lists show, with no paging; the log says so once.
- An add shows the first list again if hidden, so the task does not vanish as it lands, when the file names its lists.
- A task added elsewhere stays hidden with its list.

A file naming no lists gives the lists its tasks name, by name, each with its colour when a task gives one. Such a list shows only while a task names it:

- An emptied list drops out, and the digits after it shift.
- A hidden list left with no tasks cannot be shown until a task of it arrives.

## Reminders and syncing

`remind`, given a task's title and its time, runs once as each timed task falls due. One that falls due unseen, the machine asleep or the shell off, runs at the next minute. A new session skips those already past.

The file is read on every change. Opening the menu syncs once the file is `syncAfter` minutes old, and every tick syncs after it. Past `staleAfter` minutes its last sync shows in warning, and a Sync button in its level's bar shows it as the calendar's does ([Calendar](calendar.md#the-next-event-in-a-bar)).

## The tasks file

One line, so the plugin reads it as its state:

```json
{"updated": "2026-11-17T14:30", "error": "personal: could not sync",
 "lists": [{"name": "personal", "color": "#ff8c00"}, {"name": "work", "color": "#4285f4"}], "tasks": [
  {"id": "12", "title": "Pay the electricity", "due": "2026-11-20T18:00", "done": false, "list": "personal", "priority": 1, "color": "#ff8c00"},
  {"id": "13", "title": "Call the plumber", "due": "2026-11-18", "done": true, "completed": "2026-11-17T09:12", "list": "personal", "color": "#ff8c00"}]}
```

- `updated` is when the lists last synced, left out until one has. `error` is why the last sync failed. A tick or an add writes neither anew, so a file that cannot sync shows its age.
- `lists` names the lists in order, each with its colour. The first is where an add lands. Without it, the plugin lists those the tasks name, and a task's `color` gives its list's.
- Times are local, without an offset. A due date without a time is due that day.
- `id` names one task and stays the same after a tick. `done` and `reopen` are given it, with `title`.
- `priority` runs from 1, the highest, to 9. Unset or 0, none.
- The file holds the open tasks, and those done in the last 14 days, so a mistaken tick can be undone and `completed` has some to show.

## calendarSync

A calendar with `tasks: true` in [its list](calendar.md#calendarsync) syncs both ways over CalDAV, so a tick or an added task reaches its server. The others are only read, and new tasks go to the first. `exec.done`, `exec.reopen` and `exec.add` are the tasks plugin's commands.

A tick or an add and a sync's rewrite of the file take turns, and neither waits on the network. One made while a sync runs, which that sync may have missed, makes it sync again as it ends.

calendarSync reads its tasks with todoman, whose config it keeps beside the events (`todoman.py`), so `todo --config` on that file sees the same tasks.

`exec.add` gives todoman the due as typed, which todoman reads (`2026-12-20 18:00`, `tomorrow`, `fri 18:00`, in English). One it cannot read fails the add, adding nothing. `high` sets priority 4, the lowest of the high ones. A failed tick or add says why on its last line of stderr.

### What a tick changes

A tick edits the task's file, changing only its status, completion and percent done. todoman writes a task anew from what it reads, so calendarSync uses it only to add a task.

A task's `id` is its title, as todoman numbers tasks anew as their files change. Two listed tasks of one title take todoman's number instead.

A tick acts on the one task the file lists with its title, open for a tick and done for an untick. Otherwise it fails ("tasks changed, try again") and touches nothing. These fail too:

- Two such tasks of one title, as the title cannot tell them apart.
- A repeating task, as todoman would write its next one anew, losing its reminders and links, and an edit in place would end the series.
- A file holding more than one task (a series with instances of its own).

Tick those in your calendar app, which keeps a series whole.

Next: [Plugins](plugins.md) to write your own.
