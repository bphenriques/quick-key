import QtQuick
import qs.services
import qs.ui
import qs.builtins

// A calendar level's selected day, event in focus, and the keys that move them (docs/src/calendar.md).
QtObject {
  id: root

  readonly property var selected: internal.selected
  // By row id in Calendar.timeline, so a new read of the file keeps it; "" while the keys move the day.
  readonly property string focused: internal.focused
  // Its title and place unshortened.
  readonly property bool details: internal.details
  // Once the keys reach one of today's past events; else they fold into one line.
  readonly property bool unfolded: internal.unfolded

  readonly property string title: Clock.monthHeading(selected)
  // `?` lists what the legend leaves out: in the events, the month's and today's keys, which still act, and not the week's ↑↓.
  readonly property var keys: Views.builtin.calendar.keys.map(entry => inLegend(entry) ? Object.assign({}, entry, { desc: "" }) : entry)
  // RET dims, rather than leaving, with its details open or no event on or after the selected day to focus, so the legend holds still.
  readonly property var legend: focused ? eventsLegend : monthLegend
  readonly property var eventsLegend: [{ key: ["Up", "Down"], what: Words.event }, { key: "Return", what: Words.details, dim: details }]
  readonly property var monthLegend: Views.builtin.calendar.keys.filter(entry => entry.what)
    .map(entry => entry.key !== "Return" ? entry : Object.assign({}, entry, { dim: Calendar.firstOn(Calendar.timeline, Clock.dayKey(selected)) < 0 }))
  readonly property string error: Calendar.syncing ? "" : Calendar.error

  function inLegend(entry) {
    return legend.some(shown => MenuKeys.matches(shown.key, MenuKeys.names(entry.key)[0]));
  }

  // How a calendar level opens.
  function reset() {
    select(new Date());
  }

  function select(day) {
    internal.selected = day;
    clearFocus();
  }

  function focus(row) {
    internal.focused = row.id;
    internal.selected = row.day;
    internal.details = false;
    internal.unfolded = internal.unfolded || Calendar.earlier(row);
  }

  function clearFocus() {
    internal.focused = "";
    internal.details = false;
    internal.unfolded = false;
  }

  // The details, then the focus; false with neither to leave.
  function stepBack() {
    if (details) internal.details = false;
    else if (focused) clearFocus();
    else return false;
    return true;
  }

  // True when it took the key; Escape steps back through MenuModel.stepBack.
  function handleKey(name) {
    const rows = Calendar.timeline;
    const at = focused ? Calendar.rowAt(rows, focused) : -1;
    if (name === "Return") {
      const first = Calendar.firstOn(rows, Clock.dayKey(selected));
      if (at >= 0) internal.details = true;
      else if (first >= 0) focus(rows[first]);
      return true;
    }
    if (at >= 0 && (name === "Up" || name === "Down")) {
      focus(rows[Math.min(Math.max(at + (name === "Up" ? -1 : 1), 0), rows.length - 1)]);
      return true;
    }
    const entry = keys.find(entry => entry.moves && MenuKeys.matches(entry.key, name));
    if (!entry) return false;
    const move = entry.moves[name];
    if (move) moveSelected(...move);
    else reset();
    return true;
  }

  function moveSelected(years, months, days) {
    select(Clock.moved(selected, years, months, days));
  }

  readonly property QtObject internal: QtObject {
    property var selected: new Date()
    property string focused: ""
    property bool details: false
    property bool unfolded: false
  }
}
