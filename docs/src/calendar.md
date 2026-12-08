# Calendar

`view = "calendar"` gives a level a month and, beside it, the events from the selected day on.

## Keys

- Arrows move the selected day by a day or a week, `Ctrl+↑↓` by a year. `?` lists these rather than the bar, as the grid shows the arrows.
- `Ctrl+←→` moves a month, `t` goes back to today.
- `Return` steps into the events, dimmed in the bar while there are none from the selected day on: `↑↓` then move through them, the month following, as the bar says, so `?` leaves out the week's and lists `Ctrl+←→` and `t`, which still move the day and leave the events; `ESC` returns. On an event, `Return` shows it whole in the events' place, its title and place unshortened, its end to the minute and the name of its calendar when the file lists it, until `ESC`; it dims while shown.

A dot under a day marks each colour of its events, up to four; with more, the last is grey. The month and year head the grid, its keys sit on the bar, and a failed sync says why under the events.

The `calendar` status shows when the next event is, timed ones first, so a daily all-day event does not hold it; one under way says when it ends (`to 12:00`). Its fields are `title`, `when`, `more`: how many timed events start later today besides it (`+2`, empty with none), and `updated`: how old the events are, or `running...` while a sync runs. A Sync button in the level's bar shows only its icon, spinning while the sync runs, `updated` on hover; past `calendar.staleAfter` it turns warning with `updated` beside it:

```nix
bar.right = [ { key = "s"; desc = "Sync"; icon = "󰓦"; status = "calendar"; format = "{updated}"; cmd = config.programs.quick-key.calendarSync.exec.sync; } ];
```

Once something writes `calendar.file`, put `"calendar"` in the top bar beside the clock, so the next event shows without opening the month; a format names what it shows, shortened when the bar is crowded and whole on hover, what follows its `|` staying whole. Setting `menu.bar.left` replaces the starter's clock, so it names that too:

```nix
menu.bar.left = [
  { key = "c"; desc = "Calendar"; status = "clock"; view = "calendar"; }
  { desc = "Next"; status = "calendar"; format = "{when} {title}|{more}"; }
];
```

## Events

Each day heads its events, with its year when not this one. A timed event takes one line, `09:00–09:15`, and its place a second. One running past its day says when it ends (`to Sat 18:00`), or only the date a week or more on (`to 3 Dec`), and the days it fills are all day. What is over dims, and two or more of today's timed events that are over fold into one line (`3 earlier`) until the arrows reach one. Today opens under its heading, or at its first timed event not over yet when the day's start would still leave it out of view, and any day, the last included, scrolls to the top. A row that does not fit whole is not drawn. On a level too narrow for titles beside the times, the times fold into each title's second line.

## Calendars

The `calendars` list holds the calendars the events file names, in its order, each with a box ticked while it shows and its colour as a dot; a digit hides or shows one. A hidden calendar shows nowhere: not on the month, among the events, in the `calendar` status or in reminders. What you hide is kept over a restart; a calendar never toggled follows the file's `hidden`. The `calendars` status says how many show while some are hidden (`2/3`), so the entry opening the list shows that a calendar is hidden.

It fits above the month, opened from the calendar's bar until `ESC`: an entry showing the calendar again, with a layout that pins the list, keeps the month on its day, so each toggle shows at once ([Show and hide calendars](recipes.md#show-and-hide-calendars)).

## The events file

The shell only reads `calendar.file`, watching it for changes; until it exists, the month shows alone. `calendarSync` writes it from a list of calendars (vdirsyncer, khal), but anything that writes this works:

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
- `synced` is the first and last day the events cover: a day past them says `Not synced`, not `No events`. Without it, events show only within a year of today.
- `uid` tells apart two events alike in title, time and colour, so the keys reach each.
- `calendars` are the calendars, in the order the `calendars` list numbers them, `hidden` for one that starts hidden; an event's `calendar` names its own.
- `uid`, `location`, `synced`, `error`, `syncing: true`, `calendars` and `calendar` are optional.

`calendar.remind` reminds of each timed event once, `calendar.remindBefore` minutes before it starts, a restart of the shell repeating none.

## calendarSync

`calendarSync.enable` syncs 62 days back and a year ahead, from the calendars listed in `calendarSync.calendars`, and writes that range as `synced`, the calendars in their order and each event's calendar. One listed with `hidden: true` starts hidden. Cancelled events are left out. A sync that fails retries a minute later, then ever less often, up to every half hour.

Next: [Tasks](tasks.md), which calendarSync syncs with the events.
