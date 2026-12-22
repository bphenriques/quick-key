# Calendar

`view = "calendar"` gives a level a month and, beside it, the events from the selected day on.

![The month on the left, the events from the selected day on the right, and the calendar's keys on the bar](images/calendar.png)

The month and year head the grid, and its keys sit on the bar. A dot under a day marks each colour of its events, up to four, in the order the file lists their calendars, so a calendar's dot keeps its place from day to day. With more, the last is grey. A failed sync says why under the events.

## Keys

On the month:

- The arrows move the selected day by a day or a week, and `C-↑↓` by a year. `?` lists these rather than the bar, as the grid shows the arrows.
- `C-←→` moves a month, and `t` goes back to today.
- `RET` steps into the events. It is dimmed in the bar while there are none from the selected day on.

In the events:

- `↑↓` move through them, the month following, as the bar says.
- `C-←→` and `t` still move the day, and leave the events. `?` lists them, and leaves out the week's arrows.
- `RET` on an event shows it whole in the events' place until `ESC`: its title and place unshortened, its end to the minute, and the name of its calendar when the file lists it. `RET` dims while the event shows.
- `ESC` returns to the month.

## Events

Each day heads its events, with its year when not this one.

- A timed event takes one line, `09:00–09:15`, and its place a second.
- An event running past its day says when it ends (`to Sat 18:00`), or only the date a week or more on (`to 3 Dec`). The days it fills are all day.
- What is over dims. Two or more of today's timed events that are over fold into one line (`3 earlier`) until the arrows reach one.
- Today opens under its heading, or at its first timed event not over yet when the day's start would leave that event out of view. Any day, the last included, scrolls to the top.
- A row that does not fit whole is not drawn.
- On a level too narrow for titles beside the times, the times fold into each title's second line.

## The next event in a bar

The `calendar` status shows when the next event is. Timed events come first, so a daily all-day event does not hold it. One under way says when it ends (`to 12:00`). Its fields:

- `title` and `when`.
- `more`: how many timed events start later today besides it (`+2 today`, empty with none).
- `updated`: when the events last synced, its time today, else its day (`yesterday`), or `running...` while a sync runs.

Once something writes `calendar.file`, put the status in the top bar beside the clock, so the next event shows without opening the month. Setting `menu.bar.left` replaces the starter's clock, so name the clock too:

```nix
menu.bar.left = [
  { key = "c"; desc = "Calendar"; status = "clock"; view = "calendar"; }
  { desc = "Next"; status = "calendar"; format = "{when} {title}|{more}"; }
];
```

The `format` names what shows. It shortens when the bar is crowded and shows whole on hover, what follows its `|` staying whole ([Bars](menu.md#bars)).

A Sync button in the level's bar shows only its icon, spinning while the sync runs, with `updated` on hover. Past `calendar.staleAfter` it turns warning, with `updated` beside it:

```nix
bar.right = [ { key = "s"; desc = "Sync"; icon = "󰓦"; status = "calendar"; format = "{updated}"; closes = false; cmd = config.programs.quick-key.calendarSync.exec.sync; } ];
```

`closes = false` keeps the menu open, as the sync changes what it shows.

## Calendars

The `calendars` action's choices are the calendars the events file names, in its order. Each has a box ticked while it shows, and its colour as a dot. A digit hides or shows one. On the calendar's level they open beside the month, which stays on its day, so each toggle shows at once ([Show and hide calendars](recipes.md#show-and-hide-calendars)).

- A hidden calendar shows nowhere: not on the month, among the events, in the `calendar` status or in reminders.
- What you hide is kept over a restart. A calendar never toggled follows the file's `hidden`.
- While some are hidden, the action says how many show (`Calendars... 2/3`), as the `calendars` status does in a bar.
- Only the first nine calendars are listed, with no paging; the log says so once. The file's `hidden` still hides those past nine.

## The events file

The shell only reads `calendar.file`, watching it for changes. Until the file exists, the events say `Not synced`. Its folder must exist before the shell starts. `calendarSync` writes it from a list of calendars (vdirsyncer, khal), but anything that writes this works:

```json
{
  "updated": "2026-11-12T14:30",
  "synced": { "from": "2026-09-11", "to": "2027-11-12" },
  "error": "personal: could not sync",
  "calendars": [
    { "name": "personal", "color": "#4285f4" },
    { "name": "holidays", "color": "#33b679", "hidden": true }
  ],
  "events": [
    { "title": "Dentist", "start": "2026-11-12T14:00", "end": "2026-11-12T15:00", "color": "#4285f4", "location": "Rua Augusta 120", "calendar": "personal" },
    { "title": "Trip", "start": "2026-11-20", "end": "2026-11-22", "allDay": true, "color": "#33b679", "calendar": "holidays" }
  ]
}
```

- Times are local, without an offset. An all-day event's `end` is its last day.
- A repeating event is one entry per occurrence.
- `synced` is the first and last day the events cover. A day past them says `Not synced`, not `No events`. Without it, events show only within a year of today.
- `uid` tells apart two events alike in title, time and colour, so the keys reach each.
- `calendars` names the calendars, in the order the `calendars` action numbers them, with `hidden` for one that starts hidden. An event's `calendar` names its own.
- `uid`, `location`, `synced`, `error`, `syncing: true`, `calendars` and `calendar` are optional.

`calendar.remind` reminds of each timed event once, `calendar.remindBefore` minutes before it starts. A restart of the shell repeats none.

## calendarSync

`calendarSync.enable` syncs the calendars listed in `calendarSync.calendars`, 62 days back and a year ahead.

The list is a YAML file, `~/.config/quick-key/calendars.yaml` by default, edited by hand since its URLs are secret. It starts as a commented sample, and saving it syncs.

- It writes that range as `synced`, the calendars in their order, and each event's calendar.
- A calendar listed with `hidden: true` starts hidden.
- Cancelled events are left out.
- A sync that fails retries a minute later, then ever less often, up to every half hour.

Next: [Tasks](tasks.md), which calendarSync syncs with the events.
