import QtQuick
import qs.ui
import "../../ui/cursor.js" as Steps

// `/`: labels holding every word typed, digits on the page holding the cursor, a cursor staying on its item as the list changes.
QtObject {
  id: root

  // Hidden ones too: a word typed finds them.
  property var items: []
  // Changed only by its functions.
  readonly property string query: internal.query
  readonly property string current: internal.current

  // The level's own at rest, so its body keeps its height.
  property int size: 9
  // Folded once per change of the list, not per key.
  readonly property var labels: items.map(item => fold(String(item.desc ?? "")))
  readonly property var words: fold(query).split(/\s+/).filter(word => word !== "")
  readonly property var found: words.length === 0 ? items.filter(item => !item.hidden) : items.filter((item, i) => root.words.every(word => root.labels[i].includes(word)))
  readonly property int at: found.findIndex(item => item.id === current)
  // Else the first row shown, so the cursor never leaves the rows.
  readonly property int index: at >= 0 ? at : first
  readonly property var item: found[index] ?? null
  // The page holding the cursor, else the one last shown.
  readonly property int first: Steps.pageOf(found.length, size, at >= 0 ? at : internal.first)
  readonly property var rows: found.slice(first, first + size).map((item, i) => Object.assign({}, item, { key: String(i + 1), listed: true, current: first + i === index }))
  // As a pager says it, on the key that pages to the rest (PgDn 1-9 of 11, PgUp 10-11 of 11), while more match than show.
  readonly property var range: MenuKeys.range(first + size < found.length ? "Page_Down" : "Page_Up", first, rows.length, found.length)
  readonly property string emptyText: items.length > 0 && found.length === 0 ? Words.noMatch(query.trim()) : ""
  // Only what the state changes; the menu adds what its item takes and Escape while it clears.
  readonly property var legend: rows.length > 0 ? [{ key: rows.length > 1 ? "1-" + rows.length : "1", what: verb }, { key: ["Up", "Down"], what: Words.move }] : []
  // The digits say what Return says when every row shown does the same.
  readonly property string verb: rows.every(row => row.verb === rows[0]?.verb) && rows[0]?.verb || Words.pick

  // Case and accents aside, so "cafe" finds "Café".
  function fold(text) {
    return text.toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "");
  }

  // False for a `/` alone typed into it empty, the habit of starting a filter, which it leaves out.
  function search(text) {
    if (internal.query === "" && text === "/") return false;
    internal.query = text;
    internal.current = "";
    internal.first = 0;
    return true;
  }

  function reset() {
    search("");
  }

  function point(id) {
    internal.current = id;
  }

  function move(by) {
    if (found.length > 0) go(Math.max(0, Math.min(found.length - 1, index + by)));
  }

  // PgDn (1) or PgUp (-1).
  function page(by) {
    if (found.length > 0) go(Steps.paged(found.length, size, index, by));
  }

  function go(next) {
    internal.current = found[next].id;
    internal.first = Steps.pageOf(found.length, size, next);
  }

  readonly property QtObject internal: QtObject {
    property string query: ""
    property string current: ""
    property int first: 0
  }
}
