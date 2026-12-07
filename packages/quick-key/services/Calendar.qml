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
  readonly property var timeline: store.timeline
  // And how many timed ones start later today besides it.
  readonly property var next: Lib.next(store.events, Clock.date)
  readonly property int more: Lib.more(store.events, next, Clock.date)

  // All-day first, then by start.
  function eventsOn(day) {
    return store.days[Clock.dayKey(day)] ?? [];
  }

  function colorsOn(day) {
    return [...new Set(eventsOn(day).map(event => event.color))];
  }

  // By the range it was synced over; a file that names none covers every day.
  function synced(day) {
    const key = Clock.dayKey(day);
    return !store.synced || key >= store.synced.from && key <= store.synced.to;
  }

  // From the clock's minute.
  function firstOn(rows, key) {
    return Lib.firstOn(rows, key, Clock.date);
  }

  function earlier(row) {
    return Lib.earlier(row, Clock.date);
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
    // As the file keys them; null when it says none.
    property var synced: null
    property var events: []
    property var days: ({})
    property var timeline: []
    // Read for its change, which checks the reminders: a Connections to Clock fails qmllint once calendar.js imports clock.js.
    readonly property date minute: Clock.date
    onMinuteChanged: root.remind()

    function read(json) {
      const read = Lib.timeline(json, Clock.date);
      events = read.events;
      synced = read.synced;
      days = read.days;
      timeline = read.rows;
      updated = json.updated ? Clock.parse(json.updated) : null;
      syncing = !!json.syncing;
      error = json.error ?? "";
      loaded = true;
    }

    function clear() {
      events = [];
      days = {};
      timeline = [];
      updated = null;
      syncing = false;
      error = "";
      synced = null;
      loaded = false;
    }
  }

  // On the clock's own minute; kept by id, so a restart repeats none.
  function remind() {
    if (!Config.calendar.remind || !store.loaded) return;
    const kept = Array.from(Kept.value("calendar.reminded") ?? []);
    const found = Lib.due(store.events, kept, Clock.date, Config.calendar.remindBefore);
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
        store.read(JSON.parse(text()));
      } catch (error) {
        // A file that cannot be read keeps what was shown.
        console.warn("calendar:", Config.calendar.file + ":", error);
      }
    }
    onLoadFailed: store.clear()
  }
}
