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
    compare(fields.hide.invalid([3]), "takes each item's id as a string");
  }
}
