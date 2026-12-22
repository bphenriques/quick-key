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
  { key = "s"; desc = "Sort"; action = "sort"; }
  { key = "d"; desc = "Done"; action = "completed"; }
  { key = "l"; desc = "Lists..."; action = "lists"; }
  { key = "+"; desc = "New task..."; action = "add"; }
]; } ];
```

## A task's row

A task's due date is on its right, whole, a long title shortening instead. Before it sits its priority as an icon (the `glyphs` setting's `priorities`: `high` for 1 to 4, `medium` for 5, `low` for 6 to 9, as iCalendar groups them). After it sits its list's colour as a dot, while the file holds more than one list.

A task is late once its time has passed, or the day after its date when it has no time. A late task shows in the warning colour, with an alarm before its date.

A ticked task stays till two seconds after the last press, dim and struck through, so the same key unticks it. Under `completed = "hidden"` it then leaves, the tasks below moving up.

## A new task

The `add` action opens the input for a new task, and `t +` opens the menu on it. It takes keys as an [input](menu.md#input) does: `RET` adds the task and leaves the input empty for the next, `C-S-RET` adds it and closes the menu. Unsent text stays over closing the menu and over filtering. Without the `add` command, or in a layout without an input, the action dims; leave its entry out for a list you only read.

quick-key splits the text and never reads a date:

- A leading `!` marks the task high, its icon showing on the input's right as you type it. With several lists, the first one's colour shows beside it, where the task lands.
- The text after the last ` @` is its due, as typed (`Pay rent @fri 18:00`). A title holding ` @word` ends with ` @` (`Ping @maria about rent @`).

`add` is given the title, the due as typed (empty without one) and `high` (else empty). The command reads the date: an `add` that reads only its title drops it. A text with no title is not sent.

A sent task stays at the top, with a spinner and no digit, until the file lists it. It takes a row of the list's limit, so the list never grows past it, then takes the first digit until the menu next opens.

A task is never edited or deleted here. Tick a mistyped add off, or fix it in your calendar app or task tool.

## Ticking

A tick shows at once, and its commands run in turn. A second press while a task's command waits takes that command back.

When a command fails, the level shows the file's state again with the last line the command wrote to stderr, until the menu next opens. A failed add gives its text back to the input, selected, at the next opening after `C-S-RET`. A tick the file still lacks five seconds after its command shows the file's state again too. A tick a sync gives back, another client's change winning, says so.

## The status

The status counts the late tasks beside an alarm, in the warning colour, when there are any. Otherwise it counts the open tasks due by today, up to `9+`. Its fields are `title` (the most urgent: late first, then by due, whatever the sort), `count` and `updated`.

## Sort and done

`sort` orders the tasks: `due` (by day, undated last, then priority) or `priority` (highest first, unset last, then due). Under each, those done before the menu opened come after the open ones.

`completed` says whether the done ones show: `hidden` hides those done before the menu opened or ticked in it, which filtering still finds; `shown` shows them.

The `sort` and `completed` actions switch to the other on a press, kept over a restart; `cycle = false` on the entry opens them as [choices](menu.md#actions) instead. The one in use shows beside the action (`Sort by due date`) and as its icon (`sortIcons` and `completedIcons`).

## Lists

The `lists` action shows the lists the file names, in its order, each with its colour. A digit hides a list or shows it again, kept over a restart, and `qs -c quick-key ipc call tasks action "lists personal"` flips one too.

- A hidden list's tasks leave the level, the status and the reminders. A task added elsewhere stays hidden with its list.
- While some are hidden, the action says how many show (`Lists... 2/3`).
- With one list, the action dims. Only the first nine lists show.
- An add shows the first list again if hidden, so the task does not vanish as it lands.

A file naming no lists gives the lists its tasks name, each shown only while a task names it.

## Reminders and syncing

`remind`, given a task's title and its time, runs once as each timed task falls due. One that falls due unseen, the machine asleep or the shell off, runs at the next minute. A new session skips those already past.

The file is read on every change. Opening the menu syncs once the file is `syncAfter` minutes old, and every tick syncs after it. Past `staleAfter` minutes its last sync shows in warning, and a Sync button in its level's bar shows it as the calendar's does ([Calendar](calendar.md#the-next-event-in-a-bar)).

## The tasks file

One line, so the plugin reads it as its state:

```json
{"updated": "2026-11-17T14:30", "error": "personal: could not sync",
 "lists": [{"name": "personal", "color": "#ff8c00"}, {"name": "work", "color": "#4285f4"}], "tasks": [
  {"id": "12", "title": "Pay the electricity", "due": "2026-11-20T18:00", "done": false, "list": "personal", "priority": 1, "color": "#ff8c00"},
  {"id": "13", "title": "Call the plumber", "due": "2026-11-18", "done": true, "list": "personal", "color": "#ff8c00"}]}
```

- `updated` is when the lists last synced, left out until one has. `error` is why the last sync failed. A tick or an add writes neither, so a file that cannot sync shows its age.
- `lists` names the lists in order, each with its colour. The first is where an add lands. Without it, a task's `color` gives its list's.
- Times are local, without an offset. A due date without a time is due that day.
- `id` names one task and stays the same after a tick. `done` and `reopen` are given it, with `title`.
- `priority` runs from 1, the highest, to 9. Unset or 0, none.
- The file holds the open tasks, and those done in the last 14 days, so a mistaken tick can be undone.

## calendarSync

A calendar with `tasks: true` in [its list](calendar.md#calendarsync) syncs both ways over CalDAV, so a tick or an added task reaches its server. The others are only read, and new tasks go to the first. `exec.done`, `exec.reopen` and `exec.add` are the tasks plugin's commands. None waits on the network, and one made during a sync makes it sync again as it ends.

It reads the tasks with todoman, whose config it keeps beside the events (`todoman.py`), so `todo --config` on that file sees the same tasks. `exec.add` gives todoman the due as typed (`2026-12-20 18:00`, `tomorrow`, `fri 18:00`, in English); one it cannot read fails the add. A due without a time is written as that day. `high` sets priority 4, the lowest of the high ones. Only a repeat's latest done copy is listed.

A tick changes only the task's status, completion and percent done, on the task the file lists with its title; of two alike, the one you ticked, else the first. A repeat ticks as the wristlist watch app does: a done copy of that day, the series on its next date; the copy's untick undoes both. Otherwise it fails ("tasks changed, try again") and touches nothing, as for a repeat wristlist cannot step, a file holding a series, or unticking another app's done copy. Tick those in another app that keeps a series whole.

Next: [Plugins](plugins.md) to write your own.
