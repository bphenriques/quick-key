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

  // Two actions 100 wide (30 folded), 10 apart, legends to 60, three slots 8 apart: 50, 80 and 70 wanted, 20, 30 and 25 least.
  function measures(over = {}) {
    return Object.assign({ gap: 8, actionGap: 10, head: 0, labelled: [100, 100], folded: [30, 30], glyphs: [true, true], legends: [40, 60], actionsShown: true, count: 2,
      left: { shown: true, wanted: 50, least: 20 }, centre: { shown: true, wanted: 80, least: 30 }, right: { shown: true, wanted: 70, least: 25 } }, over);
  }

  function test_halves() {
    compare(Fit.half(measures(), 500), 202);
    // The left's least carries the actions' name and widest legend, a gap past it: 20 + 0 + 70 + 8.
    verify(Fit.halvesFit(measures(), 98));
    verify(!Fit.halvesFit(measures(), 97));
    verify(!Fit.halvesFit(measures({ head: 20 }), 117));
    // Without actions, the wider side's least.
    verify(Fit.halvesFit(measures({ actionsShown: false }), 25));
    verify(!Fit.halvesFit(measures({ actionsShown: false }), 24));
  }

  function test_legendRoom() {
    compare(Fit.legendRoom(measures()), 70);
    // No action to stand a gap from.
    compare(Fit.legendRoom(measures({ count: 0 })), 60);
    compare(Fit.legendRoom(measures({ legends: [] })), 0);
  }

  function test_crowded() {
    // Centred, the labels, legend and left slot within the half: 210 + 70 + 58; the room counts for nothing.
    verify(!Fit.crowded(measures(), { room: 0, centred: true, half: 338 }));
    verify(Fit.crowded(measures(), { room: 1000, centred: true, half: 337 }));
    // Otherwise every shown slot within the room: 280 + 224.
    verify(!Fit.crowded(measures(), { room: 504, centred: false, half: 0 }));
    verify(Fit.crowded(measures(), { room: 503, centred: false, half: 1000 }));
    verify(!Fit.crowded(measures({ centre: { shown: false, wanted: 80, least: 30 } }), { room: 416, centred: false, half: 0 }));
    verify(!Fit.crowded(measures({ glyphs: [true, false] }), { room: 0, centred: false, half: 0 }));
  }

  function test_wanted() {
    compare(Fit.wanted(measures(), ""), 504);
    // Folded to icons, the folded widths: 70 + 70 + 224.
    compare(Fit.wanted(measures(), "icons"), 364);
    compare(Fit.wanted(measures({ head: 20, right: { shown: false, wanted: 70, least: 25 } }), ""), 20 + 280 + 146);
  }

  function test_needed() {
    // Each shown slot's least and gap, past the legend's room and the name.
    compare(Fit.needed(measures(), false, 202), 70 + 99);
    // Centred, the centre whole and the right its half.
    compare(Fit.needed(measures(), true, 202), 70 + 28 + 88 + 210);
    // Without actions, the first slot stands no gap from them.
    compare(Fit.needed(measures({ actionsShown: false }), false, 0), 91);
    compare(Fit.needed(measures({ centre: { shown: false, wanted: 80, least: 30 } }), false, 0), 70 + 61);
  }

  function test_keeps() {
    const values = { actions: [90], left: [], centre: [], right: [600] };
    const at = over => Object.assign({ room: 504, centred: false, half: 0, compact: false, values }, over);
    compare(Fit.keeps(measures(), at()), { all: Infinity, left: Infinity, right: Infinity });
    // 190 short of 504: the long value gives way alone (waterline).
    compare(Fit.keeps(measures(), at({ room: 314 })), { all: 410, left: 410, right: 410 });
    // Folded, the actions take their folded widths: 364 whole.
    compare(Fit.keeps(measures(), at({ room: 174, compact: true })).all, 410);
    // A hidden slot's values and width count for nothing.
    compare(Fit.keeps(measures({ right: { shown: false, wanted: 70, least: 25 } }), at({ room: 356 })).all, 20);
    // Centred, each side within its half: the left the actions' values and its own past 280 + 8 + 50, the right its own past 70.
    compare(Fit.keeps(measures(), at({ centred: true, half: 300 })), { all: Infinity, left: 52, right: Infinity });
    compare(Fit.keeps(measures(), at({ centred: true, half: 60 })).right, 590);
    // Centred without actions, the left's values within its half past its slot alone: 40 - 50 + 90.
    compare(Fit.keeps(measures({ actionsShown: false }), at({ centred: true, half: 40 })).left, 80);
    // Without actions, the slots alone, no gap before the first.
    compare(Fit.keeps(measures({ actionsShown: false }), at({ room: 216, values: { actions: [], left: [], centre: [], right: [600] } })).all, Infinity);
    compare(Fit.keeps(measures({ actionsShown: false }), at({ room: 215, values: { actions: [], left: [], centre: [], right: [600] } })).all, 599);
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
