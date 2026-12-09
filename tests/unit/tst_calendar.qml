import QtQuick
import QtTest
import "calendar.js" as Calendar

// From a fixed now (Wednesday 25 November 2026, 14:00).
TestCase {
  name: "calendar"

  readonly property date now: new Date(2026, 10, 25, 14, 0)
  readonly property string today: "2026-11-25"

  function at(hours, minutes) {
    return new Date(2026, 10, 25, hours, minutes);
  }

  function keys(read, title) {
    return read.rows.filter(row => row.event.title === title).map(row => row.key);
  }

  // Each event under every day it overlaps, all-day ones first, within the days synced, else a year either side of now; one without length under the day it starts.
  function test_timeline() {
    const synced = Calendar.timeline({ synced: { from: "2026-11-01", to: "2026-11-30" }, events: [
      { title: "Night shift", start: "2026-11-12T22:00", end: "2026-11-14T01:00", color: "#4285f4" },
      { title: "Ages", start: "1500-01-01", end: "2500-01-01", allDay: true },
      { title: "Holiday", start: "2026-11-12", end: "2026-11-12", allDay: true, uid: "h", location: " Home\n  Lisbon " },
      { title: "Moment", start: "2026-11-20T10:00", end: "2026-11-20T10:00" }
    ] }, now);
    compare(keys(synced, "Ages").length, 30);
    compare(keys(synced, "Night shift"), ["2026-11-12", "2026-11-13", "2026-11-14"]);
    compare(keys(synced, "Holiday"), ["2026-11-12"]);
    compare(keys(synced, "Moment"), ["2026-11-20"]);
    compare(synced.days["2026-11-12"].map(event => event.title), ["Ages", "Holiday", "Night shift"]);
    compare(synced.events.map(event => event.title), ["Ages", "Holiday", "Night shift", "Moment"]);
    compare(synced.events[1].location, "Home, Lisbon");
    compare(synced.events[1].id, "2026-11-12 h");
    compare(synced.events[2].id, "2026-11-12T22:00 #4285f4 Night shift");
    compare(synced.synced, { from: "2026-11-01", to: "2026-11-30" });
    const unsynced = Calendar.timeline({ events: [{ title: "Ages", start: "1500-01-01", end: "2500-01-01", allDay: true }] }, now);
    compare(keys(unsynced, "Ages").length, 731);
    compare(unsynced.rows[0].key, "2025-11-25");
    compare(unsynced.synced, null);
  }

  // Two or more of today's timed events that are over fold into one line where the first was; one keeps its row; a day without events still shows.
  function test_rows() {
    const rows = [
      { id: "a", key: today, event: { title: "Holiday", allDay: true, end: at(24, 0) } },
      { id: "b", key: today, event: { title: "Standup", allDay: false, end: at(13, 59) } },
      { id: "c", key: today, event: { title: "Review", allDay: false, end: at(15, 0) } },
      { id: "d", key: today, event: { title: "Coffee", allDay: false, end: at(14, 0) } },
      { id: "e", key: "2026-11-27", event: { title: "Gym", allDay: false, end: new Date(2026, 10, 27, 10) } }
    ];
    const ids = Calendar.earlierIds(rows, now);
    compare(ids, ["b", "d"]);
    compare(Calendar.earlierIds(rows, new Date(2026, 10, 27, 11)), ["e"]);
    const titles = list => list.map(row => row.earlier ? row.earlier.map(event => event.title).join("+") : row.event ? row.event.title : row.key);
    compare(titles(Calendar.rows(rows, today, ids)), ["Holiday", "Standup+Coffee", "Review", "Gym"]);
    verify(Calendar.rows(rows, today, []) === rows);
    verify(Calendar.rows(rows, today, ["b"]) === rows);
    compare(titles(Calendar.rows(rows, "2026-11-26", [])), ["Holiday", "Standup", "Review", "Coffee", "2026-11-26", "Gym"]);
    compare(titles(Calendar.rows(rows, "2026-12-01", [])).slice(-1), ["2026-12-01"]);
  }

  // A day's rows found by search, as [first, past the last], empty where it has none; a row by its id, which starts with its day.
  function test_span() {
    const rows = ["2026-11-20", today, today, today, "2026-11-27"].map((key, i) => ({ id: key + " " + i, key }));
    compare(Calendar.span(rows, today), [1, 4]);
    compare(Calendar.span(rows, "2026-11-20"), [0, 1]);
    compare(Calendar.span(rows, "2026-11-26"), [4, 4]);
    compare(Calendar.span(rows, "2026-12-01"), [5, 5]);
    compare(Calendar.span([], today), [0, 0]);
    compare(Calendar.rowAt(rows, today + " 3"), 3);
    compare(Calendar.rowAt(rows, "2026-11-27 4"), 4);
    compare(Calendar.rowAt(rows, today + " 9"), -1);
    compare(Calendar.rowAt(rows, "2026-11-26 1"), -1);
  }

  // Today starts at its first timed event not over yet, another day at its first.
  function test_firstOn() {
    const rows = [
      { key: "2000-01-01", event: { allDay: false, end: new Date(2000, 0, 1, 10) } },
      { key: today, event: { allDay: true, end: at(24, 0) } },
      { key: today, event: { allDay: false, end: at(13, 59) } },
      { key: today, event: { allDay: false, end: at(15, 0) } }
    ];
    compare(Calendar.firstOn(rows, today, now), 3);
    compare(Calendar.firstOn(rows, "2000-01-01", now), 0);
    compare(Calendar.firstOn(rows, "1999-01-01", now), 0);
    compare(Calendar.firstOn(rows, today, new Date(2026, 10, 26, 9, 0)), 1);
    compare(Calendar.firstOn(rows, "2026-11-24", now), 1);
    compare(Calendar.firstOn(rows, "2026-12-01", now), -1);
  }

  // Timed events first, so a daily all-day one does not hold `next`; `more` counts the timed events starting later today besides it.
  function test_next() {
    const day = { title: "Habit", start: new Date(2026, 10, 25), end: new Date(2026, 10, 26), allDay: true };
    const event = (title, start, end) => ({ title, start, end, allDay: false });
    const standup = event("Standup", at(13, 0), at(14, 30));
    const review = event("Review", at(15, 0), at(16, 0));
    const coffee = event("Coffee", at(17, 0), at(17, 15));
    const gym = event("Gym", new Date(2026, 10, 26, 9, 0), new Date(2026, 10, 26, 10, 0));
    const swim = event("Swim", new Date(2026, 10, 26, 11, 0), new Date(2026, 10, 26, 12, 0));
    // None after.
    compare(Calendar.next([day, coffee], now).title, "Coffee");
    compare(Calendar.more([day, coffee], coffee, now), 0);
    // Two after, tomorrow's not counted.
    const events = [day, review, coffee, event("Dinner", at(20, 0), at(21, 0)), gym];
    compare(Calendar.next(events, now).title, "Review");
    compare(Calendar.more(events, review, now), 2);
    // One under way is next, those starting later today after it.
    const busy = [day, standup, review, coffee, gym, swim];
    compare(Calendar.next(busy, now).title, "Standup");
    compare(Calendar.more(busy, standup, now), 2);
    // Late in the day, tomorrow's events are not today's to count.
    const late = new Date(2026, 10, 25, 23, 0);
    compare(Calendar.next(busy, late).title, "Gym");
    compare(Calendar.more(busy, gym, late), 0);
    compare(Calendar.more(busy, gym, new Date(2026, 10, 26, 0, 0)), 1);
    // With no timed event left, the all-day one is next, and none follow.
    compare(Calendar.next([day, standup], at(15, 0)).title, "Habit");
    compare(Calendar.more([day, standup], day, at(15, 0)), 0);
    compare(Calendar.next([], now), null);
  }

  // Each timed event once, ahead by `before` minutes; one reminded before a restart is not again, and one past is forgotten.
  function test_due() {
    const events = [
      { id: "soon", start: at(14, 5), allDay: false },
      { id: "later", start: at(14, 30), allDay: false },
      { id: "day", start: at(14, 5), allDay: true },
      { id: "past", start: at(13, 0), allDay: false },
      { id: "kept", start: at(14, 8), allDay: false }
    ];
    const due = Calendar.due(events, ["kept", "past"], now, 10);
    compare(due.remind.map(event => event.id), ["soon"]);
    compare(due.fired, ["kept", "soon"]);
    compare(Calendar.due(events, due.fired, now, 10).remind, []);
    compare(Calendar.due(events, [], now, 30).remind.map(event => event.id), ["soon", "later", "kept"]);
    // Before 0 reminds at the start, and once: a restart then keeps the id.
    const start = Calendar.due(events, [], at(14, 5), 0);
    compare(start.remind.map(event => event.id), ["soon"]);
    compare(Calendar.due(events, start.fired, at(14, 5), 0).remind, []);
  }

  // Each calendar the file lists, in its order, hidden as kept by name, else as the file says; a flip keeps only what differs from the file.
  function test_calendars() {
    const json = { calendars: [{ name: "work", color: "#4285f4" }, { name: "birthdays", color: "#33b679", hidden: true }, { color: "#000000" }, { name: "" }] };
    compare(Calendar.calendars(json, null), [{ name: "work", color: "#4285f4", hidden: false }, { name: "birthdays", color: "#33b679", hidden: true }]);
    compare(Calendar.calendars(json, { work: true, birthdays: false }).map(calendar => calendar.hidden), [true, false]);
    compare(Calendar.calendars({}, { work: true }), []);
    compare(Calendar.toggled(json, null, "work"), { work: true });
    compare(Calendar.toggled(json, { work: true }, "work"), {});
    compare(Calendar.toggled(json, { work: true }, "birthdays"), { work: true, birthdays: false });
    compare(Calendar.toggled(json, { work: true }, "gone"), { work: true });
  }

  // An event names its calendar only when the file lists it.
  function test_calendarOf() {
    const listed = [{ name: "work", color: "#4285f4", hidden: false }];
    compare(Calendar.calendarOf({ calendar: "work" }, listed), "work");
    compare(Calendar.calendarOf({ calendar: "other" }, listed), "");
    compare(Calendar.calendarOf({}, listed), "");
    compare(Calendar.calendarOf({ calendar: "work" }, []), "");
    compare(Calendar.calendarOf(null, listed), "");
  }

  // A day's colours follow the calendars' order whatever its events' order; those of no listed calendar go last, as they come.
  function test_colors() {
    const listed = [{ name: "work", color: "#4285f4" }, { name: "home", color: "#33b679" }];
    const events = [{ color: "#ff0000" }, { color: "#33b679", calendar: "home" }, { color: "#00ff00", calendar: "other" },
      { color: "#4285f4", calendar: "work" }, { color: "#33b679", calendar: "home" }];
    compare(Calendar.colors(events, listed), ["#4285f4", "#33b679", "#ff0000", "#00ff00"]);
    compare(Calendar.colors(events, []), ["#ff0000", "#33b679", "#00ff00", "#4285f4"]);
    compare(Calendar.colors([], listed), []);
  }

  // A hidden calendar's events leave the events, every day and every row; one without a calendar always shows.
  function test_shown() {
    const read = Calendar.timeline({ events: [
      { title: "Standup", start: "2026-11-25T09:00", end: "2026-11-25T09:15", calendar: "work" },
      { title: "Birthday", start: "2026-11-25", end: "2026-11-25", allDay: true, calendar: "birthdays" },
      { title: "Trip", start: "2026-11-27", end: "2026-11-27", allDay: true, calendar: "birthdays" },
      { title: "Loose", start: "2026-11-26T10:00", end: "2026-11-26T11:00" }
    ] }, now);
    verify(Calendar.shown(read, []) === read);
    const shown = Calendar.shown(read, ["birthdays"]);
    compare(shown.events.map(event => event.title), ["Standup", "Loose"]);
    compare(shown.days["2026-11-25"].map(event => event.title), ["Standup"]);
    compare(Object.keys(shown.days).sort(), ["2026-11-25", "2026-11-26"]);
    compare(shown.rows.map(row => row.event.title), ["Standup", "Loose"]);
    compare(Calendar.shown(read, ["work", "birthdays"]).events.map(event => event.title), ["Loose"]);
  }
}
