import QtQuick
import QtTest
import "fit.js" as Fit

// Three actions 100 wide, 10 apart, beside a legend and one slot 50 wide, 8 before it: 320 + 10 + legend + 58.
TestCase {
  name: "fit"

  function alone(room, legends = [40, 60], glyphs = [true, true, true]) {
    return Fit.glyphsAlone({ room, actions: [100, 100, 100], glyphs, gap: 10, legends, slots: [50], slotGap: 8 });
  }

  // One action without a glyph keeps every label, however short the room.
  function test_glyphless() {
    compare(alone(0, [], [true, false, true]), false);
    compare(alone(0, [], [true, true]), false);
    compare(alone(0, [], [true, true, true]), true);
  }

  function test_widestLegend() {
    // The widest legend counts, whichever shows.
    compare(alone(320 + 10 + 60 + 58), false);
    compare(alone(320 + 10 + 60 + 58 - 1), true);
  }

  function test_noLegend() {
    compare(alone(320 + 58, []), false);
    compare(alone(320 + 58 - 1, [0]), true);
  }

  function test_wants() {
    const bar = { head: 20, actions: [100, 100, 100], gap: 10, legends: [40, 60], slots: [50], slotGap: 8 };
    compare(Fit.wants(bar), 20 + 320 + 10 + 60 + 58);
    // No actions: the name and its legend, no gap for actions it has none of.
    compare(Fit.wants({ head: 20, actions: [], gap: 10, legends: [60], slots: [], slotGap: 8 }), 80);
    compare(Fit.wants({ head: 20, actions: [], gap: 10, legends: [], slots: [], slotGap: 8 }), 20);
  }

  function test_noActions() {
    compare(Fit.glyphsAlone({ room: 0, actions: [], gap: 10, legends: [500], slots: [], slotGap: 8 }), false);
  }

  // A width not yet laid out counts as none, never as a number that compares false.
  function test_unmeasured() {
    compare(Fit.glyphsAlone({ room: 100, actions: [undefined, 200], glyphs: [true, true], gap: 0, legends: [], slots: [], slotGap: 0 }), true);
  }

  function test_details() {
    const choices = [{ id: "due", desc: "By due date" }, { id: "priority", desc: "By priority" }];
    compare(Fit.details("by priority", choices), ["by priority", "by due date"]);
    // A detail that reads otherwise is the only one known.
    compare(Fit.details("due", choices), ["due"]);
    compare(Fit.details("", []), [""]);
    // A choice's brief is how the detail reads while it is current, whatever its label.
    const done = [{ id: "hidden", desc: "Hide done", brief: "hidden" }, { id: "shown", desc: "Show done", brief: "shown" }];
    compare(Fit.details("hidden", done), ["hidden", "shown"]);
  }

  function test_multipleDetails() {
    const shownOf = (count, total) => count < total ? count + "/" + total : "";
    const lists = Array.from({ length: 10 }, (_, i) => ({ id: "l" + i }));
    // All shown, it reads nothing, and holds the widest it may read.
    compare(Fit.details("", lists, shownOf), ["", "9/10"]);
    compare(Fit.details("9/10", lists, shownOf), ["9/10"]);
    compare(Fit.details("", [], shownOf), [""]);
  }

  function test_keepsValue() {
    verify(Fit.keepsValue("warning", false));
    verify(Fit.keepsValue("alert", false));
    verify(Fit.keepsValue("", true));
    verify(!Fit.keepsValue("primary", false));
  }

  function test_waterline() {
    // A short value stays whole while the long one gives way, until it is as short.
    compare(Fit.waterline([90, 600], 500), 410);
    compare(Fit.waterline([90, 600], 180), 90);
    compare(Fit.waterline([90, 600], 100), 50);
    compare(Fit.waterline([90, 600], 690), Number.POSITIVE_INFINITY);
    compare(Fit.waterline([], 0), Number.POSITIVE_INFINITY);
    // None to give way, a crowded bar keeps none, so its labels shorten.
    compare(Fit.waterline([], -10), 0);
  }

  // A run per pill from its first shown item to its last; ungrouped items ("") on either side of a hidden group run together.
  function test_runs() {
    const part = (pill, shown = true) => ({ pill, shown });
    compare(Fit.runs([]), []);
    compare(Fit.runs([part(""), part(""), part("1:"), part("1:", false), part("1:"), part("")]), [[0, 1], [2, 4], [5, 5]]);
    compare(Fit.runs([part("0:", false), part(""), part("2:", false), part(""), part("4:"), part("5:")]), [[1, 3], [4, 4], [5, 5]]);
    compare(Fit.runs([part("", false), part("1:", false)]), []);
  }
}
