import QtQuick
import QtTest
import "filter.js" as Filter

TestCase {
  name: "filter"

  readonly property var items: [{ id: "a", desc: "Café Crème" }, { id: "b", desc: "Banana", hidden: true }, { id: "c", desc: "Cherry cake" }, { id: "d" }]

  function found(query) {
    return Filter.found(items, items.map(item => Filter.fold(String(item.desc ?? ""))), query).map(item => item.id);
  }

  function test_fold() {
    compare(Filter.fold("Café Crème"), "cafe creme");
    compare(Filter.fold("ÅNGSTRÖM"), "angstrom");
  }

  // Every word typed, in any order, case and accents aside; nothing typed, all but the hidden.
  function test_found() {
    compare(found(""), ["a", "c", "d"]);
    compare(found("  "), ["a", "c", "d"]);
    compare(found("CAFE"), ["a"]);
    compare(found("ca"), ["a", "c"]);
    compare(found("cake ch"), ["c"]);
    compare(found("ban"), ["b"]);
    compare(found("x"), []);
  }

  // A page keyed by digit, a tenth on 0, the item at `index` current, the items left as they were.
  function test_rows() {
    const many = Array.from({ length: 12 }, (_, i) => ({ id: "i" + i }));
    const rows = Filter.rows(many, 2, 10, 3);
    compare(rows.map(row => row.key).join(""), "1234567890");
    compare(rows.map(row => row.id), many.slice(2, 12).map(item => item.id));
    compare(rows.filter(row => row.current).map(row => row.id), ["i3"]);
    verify(rows.every(row => row.listed));
    compare(Filter.rows(many, 10, 10, 0).map(row => row.key), ["1", "2"]);
    verify(many[0].key === undefined);
  }
}
