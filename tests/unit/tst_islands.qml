import QtQuick
import QtTest
import "islands.js" as Islands

TestCase {
  name: "islands"

  readonly property var islands: ["input", "body", "bar"]

  // The last open level with a layout listing the body, or the one showing with any layout; choices never; none, menu.layout's.
  function test_home() {
    const top = { kind: "entry", entry: { key: "a" } };
    const listed = { kind: "entry", entry: { key: "b", layout: ["input", "body", "bar"] } };
    const alone = { kind: "entry", entry: { key: "c", layout: ["bar"] } };
    const below = { kind: "entry", entry: { key: "d" } };
    const choices = { kind: "choices", entry: { layout: ["body"] } };
    compare(Islands.home([], null), null);
    compare(Islands.home([top], top), null);
    verify(Islands.home([listed, below], below) === listed);
    // A layout without a body is home only while it shows.
    verify(Islands.home([listed, alone], alone) === alone);
    verify(Islands.home([listed, alone, below], below) === listed);
    verify(Islands.home([listed, choices], listed) === listed);
    // A layout given as a map is none.
    compare(Islands.home([{ kind: "entry", entry: { layout: { body: 1 } } }], null), null);
  }

  // Each once, top to bottom; a docked level by an entry there that opens one, else left out.
  function test_parts() {
    compare(Islands.parts(["input", { level: "t" }, "body", { level: "x" }, "bar", "body", { level: "t" }], ["t", "c"]), ["input", "t", "body", "bar"]);
    compare(Islands.parts([{}], ["t"]), []);
    compare(Islands.parts([], []), []);
  }

  // A docked level shows on its declaring level only.
  function test_shown() {
    const layout = ["input", "t", "body", "bar"];
    compare(Islands.shown(layout, true, islands), layout);
    compare(Islands.shown(layout, false, islands), ["input", "body", "bar"]);
    compare(Islands.docked(layout, islands), ["t"]);
  }

  // A held key's list right above the bar where no body draws; open choices right above the island they act on.
  function test_arranged() {
    const layout = ["input", "t", "body", "bar"];
    compare(Islands.arranged(layout, false, ""), layout);
    compare(Islands.arranged(["input", "bar"], true, ""), ["input", "keys", "bar"]);
    compare(Islands.arranged(["input"], true, ""), ["keys", "input"]);
    compare(Islands.arranged(layout, false, "t"), ["input", "choices", "t", "body", "bar"]);
    compare(Islands.arranged(layout, false, "body"), ["input", "t", "choices", "body", "bar"]);
    compare(Islands.arranged(["bar"], false, "body"), ["choices", "bar"]);
  }
}
