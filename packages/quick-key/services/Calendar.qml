pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs
import "calendar.js" as Lib

// Read again whenever the file is replaced (docs/src/calendar.md).
Singleton {
  id: root

  // Until then the month shows alone.
  readonly property bool enabled: store.loaded
  readonly property var updated: store.updated
  // And why the last sync failed ("" when it did not): the file's own word.
  readonly property bool syncing: store.syncing
  readonly property string error: store.error
  // { id, key, day, event }, `id` the same across reads of the file.
  readonly property var timeline: store.shown.rows
  // And how many timed ones start later today besides it.
  readonly property var next: Lib.next(store.shown.events, Clock.date)
  readonly property int more: Lib.more(store.shown.events, next, Clock.date)
  // { name, color, hidden } in the file's order; a hidden one's events show nowhere, reminders included.
  readonly property var calendars: Lib.calendars(store.json, keptHidden.value)

  // Kept over a restart, as only what differs from the file.
  function toggle(name) {
    Kept.set("calendar.hidden", Lib.toggled(store.json, keptHidden.value, name));
  }

  // Its calendar's name, so its colour is not all that says it; "" while the file names none.
  function calendarOf(event) {
    return Lib.calendarOf(event, calendars);
  }

  // All-day first, then by start.
  function eventsOn(day) {
    return store.shown.days[Clock.dayKey(day)] ?? [];
  }

  function colorsOn(day) {
    return [...new Set(eventsOn(day).map(event => event.color))];
  }

  // By the range it was synced over; a file that names none covers every day.
  function synced(day) {
    const key = Clock.dayKey(day);
    const synced = store.read.synced;
    return !synced || key >= synced.from && key <= synced.to;
  }

  // From the clock's minute.
  function firstOn(rows, key) {
    return Lib.firstOn(rows, key, Clock.date);
  }

  function span(rows, key) {
    return Lib.span(rows, key);
  }

  function rowAt(rows, id) {
    return Lib.rowAt(rows, id);
  }

  function earlier(row) {
    return Lib.earlier(row, Clock.date);
  }

  function earlierIds() {
    return Lib.earlierIds(timeline, Clock.date);
  }

  function rowsFrom(key, ids) {
    return Lib.rows(timeline, key, ids);
  }

  QtObject {
    id: store

    property bool loaded: false
    property var updated: null
    property bool syncing: false
    property string error: ""
    property var json: ({})
    // Every calendar's, as timeline() gives it; `synced` null when the file says none.
    property var read: ({ events: [], synced: null, days: {}, rows: [] })
    // Filtered once here for every reader.
    readonly property var shown: Lib.shown(read, root.calendars.filter(calendar => calendar.hidden).map(calendar => calendar.name))
    // Read for its change, which checks the reminders: a Connections to Clock fails qmllint once calendar.js imports clock.js.
    readonly property date minute: Clock.date
    onMinuteChanged: root.remind()

    function load(given) {
      read = Lib.timeline(given, Clock.date);
      json = given;
      updated = given.updated ? Clock.parse(given.updated) : null;
      syncing = !!given.syncing;
      error = given.error ?? "";
      loaded = true;
    }

    function clear() {
      json = {};
      read = { events: [], synced: null, days: {}, rows: [] };
      updated = null;
      syncing = false;
      error = "";
      loaded = false;
    }
  }

  KeptValue {
    id: keptHidden
    key: "calendar.hidden"
  }

  // On the clock's own minute; kept by id, so a restart repeats none.
  function remind() {
    if (!Config.calendar.remind || !store.loaded) return;
    const kept = Array.from(Kept.value("calendar.reminded") ?? []);
    const found = Lib.due(store.shown.events, kept, Clock.date, Config.calendar.remindBefore);
    for (const event of found.remind) Commands.run(Config.calendar.remind, event.title, Clock.time(event.start) + (event.location ? " · " + event.location : ""));
    if (found.fired.join("\n") !== kept.join("\n")) Kept.set("calendar.reminded", found.fired);
  }

  FileView {
    path: Config.calendar.file
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: {
      try {
        store.load(JSON.parse(text()));
      } catch (error) {
        // A file that cannot be read keeps what was shown.
        console.warn("calendar:", Config.calendar.file + ":", error);
      }
    }
    onLoadFailed: store.clear()
  }
}
