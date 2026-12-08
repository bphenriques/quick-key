import QtQuick
import qs.ui

// `/`: labels holding every word typed, digits on the first nine, a cursor staying on its item as the list changes.
QtObject {
  id: root

  // Hidden ones too: a word typed finds them.
  property var items: []
  // Changed only by its functions.
  readonly property string query: internal.query
  readonly property string current: internal.current
  readonly property int offset: internal.offset

  // The level's own at rest, so its body keeps its height.
  property int size: 9
  // Folded once per change of the list, not per key.
  readonly property var labels: items.map(item => fold(String(item.desc ?? "")))
  readonly property var words: fold(query).split(/\s+/).filter(word => word !== "")
  readonly property var found: words.length === 0 ? items.filter(item => !item.hidden) : items.filter((item, i) => root.words.every(word => root.labels[i].includes(word)))
  // Else the first row shown, so the cursor never leaves the rows.
  readonly property int index: {
    const at = found.findIndex(item => item.id === current);
    return at >= 0 ? at : first;
  }
  readonly property var item: found[index] ?? null
  // So a list that shrinks keeps its rows filled.
  readonly property int first: Math.max(0, Math.min(offset, found.length - size))
  readonly property var rows: found.slice(first, first + size).map((item, i) => Object.assign({}, item, { key: String(i + 1), listed: true, current: first + i === index }))
  // As a pager says it, on the key that pages (PgDn 1-9 of 11), while more match than show.
  readonly property var range: MenuKeys.range("Page_Down", first, rows.length, found.length)
  readonly property string emptyText: items.length > 0 && found.length === 0 ? Words.noMatch(query.trim()) : ""
  // Only what the state changes; the menu adds what its item takes and Escape while it clears.
  readonly property var legend: rows.length > 0 ? [{ key: rows.length > 1 ? "1-" + rows.length : "1", what: verb }, { key: ["Up", "Down"], what: Words.move }] : []
  // The digits say what Return says when every row shown does the same.
  readonly property string verb: rows.every(row => row.verb === rows[0]?.verb) && rows[0]?.verb || Words.pick

  // Case and accents aside, so "cafe" finds "Café".
  function fold(text) {
    return text.toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "");
  }

  function search(text) {
    internal.query = text;
    internal.current = "";
    internal.offset = 0;
  }

  function reset() {
    search("");
  }

  function point(id) {
    internal.current = id;
  }

  function move(by) {
    if (found.length === 0) return;
    const next = Math.max(0, Math.min(found.length - 1, index + by));
    internal.current = found[next].id;
    internal.offset = next < first ? next : next >= first + size ? next - size + 1 : first;
  }

  readonly property QtObject internal: QtObject {
    property string query: ""
    property string current: ""
    property int offset: 0
  }
}
