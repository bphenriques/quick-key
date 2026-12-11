import QtQuick
import QtTest
import "contract.js" as Contract

TestCase {
  name: "contract"

  readonly property var fields: Contract.fields({ states: {}, lists: {}, views: { calendar: {} }, statuses: {}, columns: [1, 9], kind: value => Array.isArray(value) ? "list" : value === null ? "object" : typeof value === "object" ? "map" : typeof value, legend: () => "" })

  function test_bounds() {
    compare(Contract.bounds([1]), "1 or more");
    compare(Contract.bounds([0, Infinity]), "0 or more");
    compare(Contract.bounds([1, 9]), "1 to 9");
  }

  function test_valueProblems() {
    compare(Contract.valueProblems("x is ", 2.5, { range: [1, 9], whole: true }), ["x is 2.5, not a whole number"]);
    compare(Contract.valueProblems("x is ", 0, { range: [1] }), ["x is 0, not 1 or more"]);
    compare(Contract.valueProblems("x is ", "a", { choices: ["b", "c"] }), ["x is 'a', not one of b, c"]);
    compare(Contract.valueProblems("x is ", 3, { range: [1, 9], whole: true }), []);
  }

  function test_fields() {
    compare(fields.view.choices, ["calendar"]);
    compare(fields.columns.range, [1, 9]);
    compare(fields.pins.invalid([{ match: "a", desc: "A" }]), "");
    compare(fields.pins.invalid(["a"]), "takes each pin as { match, desc }, two strings");
    compare(fields.pins.invalid([{ match: "a", desc: "A", icon: "i" }, { match: "b", desc: "B", label: "L" }]), "sets label on a pin, which takes match, desc and icon");
    compare(fields.hide.invalid([3]), "takes each item's id as a string");
  }

  function test_placeOf() {
    compare(Contract.placeOf({ key: "a", cmd: "x" }, false, false), "row");
    compare(Contract.placeOf({ key: "a", submenu: [] }, false, false), "level");
    compare(Contract.placeOf({ key: "t", list: "tray" }, false, true), "pinned");
    compare(Contract.placeOf({ key: "x", cmd: "x" }, false, true), "row");
    compare(Contract.placeOf({ status: "clock" }, true, false), "bar");
    compare(Contract.placeOf({ key: "c", view: "calendar" }, true, false), "barLevel");
    compare(Contract.placeOf({ key: "t", list: "tray" }, true, false), "barLevel");
    compare(Contract.placeOf({ list: "tray" }, true, false), "barList");
  }

  function test_placesSaid() {
    compare(Contract.placesSaid(["row", "level", "bar", "barLevel"]), "a row or bar entry");
    compare(Contract.placesSaid(["row", "bar"]), "a row or bar entry opening no level");
    compare(Contract.placesSaid(["bar", "barLevel"]), "a bar entry");
    compare(Contract.placesSaid(["level", "pinned", "barLevel", "barList"]), "a row or bar entry opening a level, a docked level or a keyless list in a bar");
    compare(Contract.placesSaid(["pinned"]), "a docked level");
  }

  // Deny by default: every field says where it works, each a place there is.
  function test_everyFieldPlaced() {
    for (const [field, rule] of Object.entries(fields)) verify(rule.on.length > 0 && rule.on.every(place => Contract.places.includes(place)), field);
  }
}
