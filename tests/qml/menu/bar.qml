import QtQuick
import Quickshell
import qs
import qs.builtins
import qs.services
import qs.ui
import qs.widgets.menu

Fixture {
  id: root

  // A level of `entry` whose bar is `short` cells short, each action seen as label, value and whether it is cut.
  function keptLabels(name, short, entry, expected) {
    return {
      name,
      start: () => {
        root.acted = { step: 0 };
        menu.hide();
        menu.show();
        menu.push({ kind: "entry", entry });
      },
      until: () => {
        const at = root.acted;
        if (at.passed !== undefined) return at.passed;
        if (at.step === 1) {
          bar.room = bar.implicitWidth - short * Metrics.cell;
          bar.width = bar.room;
        }
        if (++at.step <= 3) return false;
        const seen = Array.from(bar.parts[0].children).filter(child => child instanceof MenuRow)
          .map(row => Array.from(row.content).find(child => child instanceof MenuStatus)).map(status => status.title + status.text + status.detail + (status.cut ? " cut" : ""));
        at.passed = !bar.compact && seen.join() === expected;
        if (!at.passed) console.info("# " + seen.join(" | "));
        bar.room = 300;
        bar.width = Qt.binding(() => bar.implicitWidth);
        menu.hide();
        if (at.passed) root.acted = null;
        return at.passed;
      }
    };
  }

  tests: Suite {
    id: suite
    cases: [
      {
        name: "a bar list's +N counts only what the bar leaves out and its picker shows, never a hidden item",
        until: () => Lists.items("hides").length === 2 && menu.bar.barOf([{ desc: "H", list: "hides", limit: 1 }]).length === 1
      },
      {
        name: "a plugin named on the bar goes by its title in the Super list and the tips, a status by its name",
        until: () => menu.bar.barOf(["notified", "clock"]).map(item => item.desc).join() === "Notices,clock"
      },
      {
        name: "a bare list level's bar shows ? keys before its cursor, naming Return once it shows, and the top level's bar holds still",
        until: () => {
          const plugin = Plugins.get("keyed");
          if (!plugin) return false;
          const was = plugin.items;
          plugin.items = [{ id: "a" }, { id: "b" }];
          menu.hide();
          menu.show();
          menu.push(root.bareLevel);
          const bare = menu.body.legend.map(key => key.key).join() === "?" && menu.dispatch("Down") && !!menu.body.cursorItem && menu.body.legend.map(key => key.key).join() === "?,Return";
          menu.push(root.keyedLevel);
          const named = menu.dispatch("Down") && !menu.bar.empty && menu.body.legend.some(key => key.key === "Return");
          menu.hide();
          menu.show();
          const before = menu.body.legend.length;
          const still = menu.dispatch("Down") && !!menu.body.cursorItem && menu.body.legend.length === before;
          menu.hide();
          plugin.items = was;
          return bare && named && still;
        }
      },
      {
        name: "↓ past the last row enters the bar at its first item a click runs, passing what only shows and stopping on one that dims; RET on the clock opens it and ESC lands back on it, digits and Ctrl keeping their targets, ↑ leaving for the rows",
        until: () => {
          const plugin = Plugins.get("keyed");
          if (!plugin) return false;
          const was = plugin.items;
          plugin.items = [{ id: "a", actions: [{ key: "d" }] }, { id: "b", actions: [{ key: "d" }] }];
          menu.hide();
          menu.show();
          menu.push({ kind: "entry", entry: { list: "keyed", bar: { left: ["clock", { desc: "Blank", status: "nonesuch", cmd: "true" }, { key: "z", desc: "Dim", action: "nope" },
            { key: "c", desc: "Calendar", status: "clock", view: "calendar" }] } } });
          const menus = () => menu.body.legend.some(key => key.key === "Return" || key.key === "Alt+Return");
          const entered = menu.dispatch("Down") && menu.dispatch("Down") && menus() && menu.dispatch("Down") && menu.cursorOnBar
            && menu.bar.stops.map(stop => stop.item.desc).join() === "Dim,Calendar" && menu.bar.cursorItem?.desc === "Dim" && menu.bar.cursorItem.enabled === false
            && !menus() && !menu.body.rows.some(row => row.current) && menu.help.some(key => key.desc === Words.helpMove && [].concat(key.key).includes("Right"));
          const one = menu.bindings.find(binding => binding.key === "1");
          const digit = one?.island === "body" && one.item.id === "a";
          const ctrl = menu.dispatch("Ctrl+c") && menu.level?.entry?.view === "calendar";
          menu.stepBack();
          const ctrlBack = menu.cursorOnBar && menu.bar.cursorItem?.desc === "Dim";
          const opened = menu.dispatch("Right") && menu.dispatch("Return") && menu.level?.entry?.view === "calendar";
          menu.stepBack();
          const back = menu.cursorOnBar && menu.bar.cursorItem?.desc === "Calendar" && menu.level?.entry?.list === "keyed";
          const up = menu.dispatch("Up") && !menu.cursorOnBar && menu.body.cursorItem?.id === "b" && menu.body.rows[1].current;
          // A click on an item gives it the cursor too, so Escape back from what it opened lands on it.
          Array.from(bar.rows[1].children).find(child => child.item?.desc === "Calendar")?.activated();
          menu.stepBack();
          const clicked = menu.cursorOnBar && menu.bar.cursorItem?.desc === "Calendar";
          if (!entered || !digit || !ctrl || !ctrlBack || !opened || !back || !up || !clicked) console.info("# " + [entered, digit, ctrl, ctrlBack, opened, back, up, clicked].join(" | "));
          menu.hide();
          plugin.items = was;
          return entered && digit && ctrl && ctrlBack && opened && back && up && clicked;
        }
      },
      {
        name: "a bar whose actions just fit their labels beside the widest RET its rows may show keeps every key in place as the cursor moves onto a row or the bar; a pixel less shows glyphs alone",
        start: () => {
          const plugin = Plugins.get("keyed");
          root.acted = { step: 0, seen: [], was: plugin.items };
          plugin.items = [{ id: "a", verb: "tick" }, { id: "b", verb: "untick" }];
          menu.hide();
          menu.show();
          menu.push({ kind: "entry", entry: { list: "keyed", submenu: [{ key: "m", desc: "Mute", icon: "x", cmd: "true" }, { key: "s", desc: "Speakers and headphones", icon: "x", cmd: "true" }],
            bar: { left: [{ key: "v", desc: "Vee", cmd: "true", closes: false }] } } });
        },
        // A step a poll, as the bar lays itself out between them: room for every label and no more, then ↓ onto each row and the bar.
        until: () => {
          const at = root.acted;
          if (at.passed !== undefined) return at.passed;
          const rows = () => Array.from(bar.parts[0].children).filter(child => child instanceof MenuRow);
          const keys = () => rows().map(row => Math.round(row.x) + ":" + Math.round(row.width + row.slack)).join();
          if (at.step === 1) {
            const labelled = bar.labelledWidths.reduce((sum, width) => sum + width, 0) + (bar.labelledWidths.length - 1) * bar.parts[0].spacing;
            bar.room = labelled + Math.max(...bar.legendWidths) + bar.parts[0].spacing + bar.slotWidths.reduce((sum, width) => sum + width + bar.spacing, 0);
            bar.width = bar.room;
          }
          if (at.step > 1 && at.step < 6) at.seen.push(keys() + (bar.compact ? " compact" : "") + (rows().every(row => row.width >= row.own - 0.5) ? "" : " cut"));
          if (at.step > 1 && at.step < 5) menu.dispatch("Down");
          if (at.step === 5) bar.room -= 1;
          if (++at.step <= 6) return false;
          const still = at.seen.length === 4 && at.seen.every(seen => seen === at.seen[0]) && !at.seen[0].includes(" ") && menu.cursorOnBar;
          at.passed = still && bar.compact && bar.labelledWidths.length === 2;
          if (!at.passed) console.info("# " + [at.seen, menu.cursorOnBar, bar.compact].join(" | "));
          bar.room = 300;
          bar.width = Qt.binding(() => bar.implicitWidth);
          menu.hide();
          Plugins.get("keyed").items = at.was;
          if (at.passed) root.acted = null;
          return at.passed;
        }
      },
      {
        name: "the width a bar needs counts the widest legend the cursor may add, so a legend past the island warns",
        until: () => {
          const plugin = Plugins.get("keyed");
          if (!plugin) return false;
          const was = plugin.items;
          plugin.items = [{ id: "a", verb: "untick" }];
          menu.hide();
          menu.show();
          menu.push({ kind: "entry", entry: { list: "keyed", submenu: [{ key: "m", desc: "Mute", cmd: "true" }] } });
          const widest = Math.max(...bar.legendWidths);
          const counted = widest > 0 && bar.needed >= widest + bar.parts[0].spacing;
          if (!counted) console.info("# " + [widest, bar.needed].join(" | "));
          menu.hide();
          plugin.items = was;
          return counted;
        }
      },
      {
        name: "a bar folded to glyphs alone stays folded on that visit as its rows empty, though its labels would fit then; another visit unfolds it",
        start: () => {
          const plugin = Plugins.get("keyed");
          root.acted = { step: 0, was: plugin.items };
          plugin.items = [{ id: "a", verb: "tick" }, { id: "b", verb: "untick" }];
          menu.hide();
          menu.show();
          menu.push({ kind: "entry", entry: { list: "keyed", submenu: [{ key: "m", desc: "Mute", icon: "x", cmd: "true" }, { key: "s", desc: "Speakers and headphones", icon: "x", cmd: "true" }] } });
        },
        until: () => {
          const at = root.acted;
          if (at.passed !== undefined) return at.passed;
          if (at.step === 1) {
            const labelled = bar.labelledWidths.reduce((sum, width) => sum + width, 0) + (bar.labelledWidths.length - 1) * bar.parts[0].spacing;
            bar.room = labelled + Math.max(...bar.legendWidths) + bar.parts[0].spacing + bar.slotWidths.reduce((sum, width) => sum + width + bar.spacing, 0) - 1;
            bar.width = bar.room;
          }
          if (at.step === 3) {
            at.folded = bar.compact && bar.crowded;
            Plugins.get("keyed").items = [];
          }
          if (at.step === 5) {
            at.held = bar.compact && !bar.crowded;
            menu.hide();
            menu.show();
            menu.push({ kind: "entry", entry: { list: "keyed", submenu: [{ key: "m", desc: "Mute", icon: "x", cmd: "true" }, { key: "s", desc: "Speakers and headphones", icon: "x", cmd: "true" }] } });
          }
          if (++at.step <= 7) return false;
          at.passed = at.folded && at.held && !bar.compact;
          if (!at.passed) console.info("# " + [at.folded, at.held, bar.compact, bar.crowded].join(" | "));
          bar.room = 300;
          bar.width = Qt.binding(() => bar.implicitWidth);
          menu.hide();
          Plugins.get("keyed").items = at.was;
          if (at.passed) root.acted = null;
          return at.passed;
        }
      },
      {
        name: "a bar with no slots keeps its labels in room for them and the widest legend alone, its empty sides taking none",
        start: () => {
          const plugin = Plugins.get("keyed");
          root.acted = { step: 0, was: plugin.items };
          plugin.items = [{ id: "a", verb: "tick" }, { id: "b", verb: "untick" }];
          menu.hide();
          menu.show();
          menu.push({ kind: "entry", entry: { list: "keyed", submenu: [{ key: "m", desc: "Mute", icon: "x", cmd: "true" }, { key: "s", desc: "Speakers and headphones", icon: "x", cmd: "true" }] } });
        },
        until: () => {
          const at = root.acted;
          if (at.passed !== undefined) return at.passed;
          if (at.step === 1) {
            bar.room = bar.labelledWidths.reduce((sum, width) => sum + width, 0) + (bar.labelledWidths.length - 1) * bar.parts[0].spacing + Math.max(...bar.legendWidths) + bar.parts[0].spacing;
            bar.width = bar.room;
          }
          if (++at.step <= 3) return false;
          at.passed = bar.labelledWidths.length === 2 && bar.slotWidths.length === 0 && !bar.compact;
          if (!at.passed) console.info("# " + [bar.slotWidths, bar.compact].join(" | "));
          bar.room = 300;
          bar.width = Qt.binding(() => bar.implicitWidth);
          menu.hide();
          Plugins.get("keyed").items = at.was;
          if (at.passed) root.acted = null;
          return at.passed;
        }
      },
      {
        name: "a crowded bar with an action that has no glyph keeps every label, its text giving way instead",
        start: () => {
          root.acted = { step: 0 };
          menu.hide();
          menu.show();
          menu.push({ kind: "entry", entry: { list: "keyed", submenu: [{ key: "m", desc: "Mute", icon: "x", cmd: "true" }, { key: "s", desc: "Speakers and headphones", cmd: "true" }] } });
        },
        until: () => {
          const at = root.acted;
          if (at.passed !== undefined) return at.passed;
          if (at.step === 1) {
            bar.room = 60;
            bar.width = bar.room;
          }
          if (++at.step <= 3) return false;
          const rows = Array.from(bar.parts[0].children).filter(child => child instanceof MenuRow);
          at.passed = !bar.crowded && rows.length === 2 && rows.every(row => !row.compact) && rows[1].width < rows[1].own;
          if (!at.passed) console.info("# " + [bar.crowded, bar.compact, rows.length].join(" | "));
          bar.room = 300;
          bar.width = Qt.binding(() => bar.implicitWidth);
          menu.hide();
          if (at.passed) root.acted = null;
          return at.passed;
        }
      },
      {
        name: "a bar's action with choices keeps the width of its widest choice from the start, so picking a wider one moves nothing after it, its value right after its label and the width held empty after it",
        start: () => {
          const plugin = Plugins.get("keyed");
          root.acted = { step: 0, was: [plugin.items, plugin.actions] };
          root.ran = "a";
          plugin.items = [{ id: "a" }];
          plugin.actions = { pick: { icon: () => "", detail: () => root.ran === "b" ? "by a much longer name" : "by a", available: () => true,
              choices: () => [{ id: "a", desc: "By a" }, { id: "b", desc: "By a much longer name" }].map(choice => Object.assign({ active: choice.id === root.ran }, choice)),
              choose: id => root.ran = id } };
          bar.room = 1000;
          bar.width = 1000;
          menu.hide();
          menu.show();
          menu.push({ kind: "entry", entry: { list: "keyed", submenu: [{ key: "p", desc: "Pick...", action: "pick" }, { key: "m", desc: "Mute", cmd: "true" }] } });
        },
        until: () => {
          const at = root.acted;
          if (at.passed !== undefined) return at.passed;
          const place = () => Array.from(bar.parts[0].children).filter(child => child instanceof MenuRow).map(row => Math.round(row.x) + ":" + Math.round(row.width + row.slack)).join();
          const pick = () => Array.from(bar.parts[0].children).find(child => child instanceof MenuRow);
          if (at.step === 1) {
            at.packed = pick().width <= pick().own + 0.5 && bar.labelledWidths[0] > pick().own + 1;
            at.before = place();
            menu.dispatch("p");
            menu.dispatch("2");
          }
          if (++at.step <= 2) return false;
          at.passed = at.packed && root.ran === "b" && !bar.compact && place() === at.before;
          if (!at.passed) console.info("# " + [at.packed, at.before, place(), root.ran, bar.compact].join(" | "));
          bar.room = 300;
          bar.width = Qt.binding(() => bar.implicitWidth);
          menu.hide();
          [Plugins.get("keyed").items, Plugins.get("keyed").actions] = at.was;
          if (at.passed) root.acted = null;
          return at.passed;
        }
      },
      {
        name: "a bar's action toggling many choices keeps the width of its widest count from the start, so hiding one moves nothing after it",
        start: () => {
          const plugin = Plugins.get("keyed");
          root.acted = { step: 0, was: [plugin.items, plugin.actions] };
          root.ran = "a";
          plugin.items = [{ id: "a" }];
          plugin.actions = { lists: { icon: () => "", detail: () => Words.shownOf(root.ran === "b" ? 2 : 3, 3), available: () => true, multiple: true, choose: () => {},
              choices: () => ["a", "b", "c"].map(id => ({ id, desc: id.toUpperCase(), active: id !== root.ran })) } };
          bar.room = 1000;
          bar.width = 1000;
          menu.hide();
          menu.show();
          menu.push({ kind: "entry", entry: { list: "keyed", submenu: [{ key: "l", desc: "Lists...", action: "lists" }, { key: "m", desc: "Mute", cmd: "true" }] } });
        },
        until: () => {
          const at = root.acted;
          if (at.passed !== undefined) return at.passed;
          const place = () => Array.from(bar.parts[0].children).filter(child => child instanceof MenuRow).map(row => Math.round(row.x) + ":" + Math.round(row.width + row.slack)).join();
          if (at.step === 1) {
            at.before = place();
            root.ran = "b";
          }
          if (++at.step <= 2) return false;
          at.passed = menu.bar.actions[0]?.item.detail === "2/3" && !bar.compact && place() === at.before;
          if (!at.passed) console.info("# " + [at.before, place(), menu.bar.actions[0]?.item.detail, bar.compact].join(" | "));
          bar.room = 300;
          bar.width = Qt.binding(() => bar.implicitWidth);
          menu.hide();
          [Plugins.get("keyed").items, Plugins.get("keyed").actions] = at.was;
          if (at.passed) root.acted = null;
          return at.passed;
        }
      },
      {
        name: "a folded bar keeps a show-or-hide count beside its glyph, held from the start, so hiding one moves nothing after it; ? names it with its count",
        start: () => {
          const plugin = Plugins.get("keyed");
          root.acted = { step: 0, was: [plugin.items, plugin.actions] };
          root.ran = "a";
          plugin.items = [{ id: "a" }];
          plugin.actions = { lists: { icon: () => Glyphs.search, detail: () => Words.shownOf(root.ran === "b" ? 2 : 3, 3), available: () => true, multiple: true, choose: () => {},
              choices: () => ["a", "b", "c"].map(id => ({ id, desc: id.toUpperCase(), active: id !== root.ran })) },
            mute: { icon: () => Glyphs.search, available: () => true, run: () => {} } };
          bar.room = 100;
          bar.width = 100;
          menu.hide();
          menu.show();
          menu.push({ kind: "entry", entry: { list: "keyed", submenu: [{ key: "l", desc: "Lists...", action: "lists" }, { key: "m", desc: "Mute", action: "mute" }] } });
        },
        until: () => {
          const at = root.acted;
          if (at.passed !== undefined) return at.passed;
          const rows = () => Array.from(bar.parts[0].children).filter(child => child instanceof MenuRow);
          const place = () => rows().map(row => Math.round(row.x) + ":" + Math.round(row.width + row.slack)).join();
          if (at.step === 1) {
            at.before = place();
            root.ran = "b";
          }
          if (++at.step <= 2) return false;
          const shown = Array.from(rows()[0]?.content ?? []).find(child => child instanceof MenuStatus)?.detail;
          menu.hold("Help");
          const named = menu.hints.find(entry => entry.desc === "Lists...")?.detail;
          menu.hold("");
          at.passed = bar.compact && shown === "2/3" && named === "2/3" && place() === at.before;
          if (!at.passed) console.info("# " + [at.before, place(), shown, named, bar.compact].join(" | "));
          bar.room = 300;
          bar.width = Qt.binding(() => bar.implicitWidth);
          menu.hide();
          [Plugins.get("keyed").items, Plugins.get("keyed").actions] = at.was;
          if (at.passed) root.acted = null;
          return at.passed;
        }
      },
      {
        name: "toggles past nine say no range in the legend, as no key reaches the rest",
        until: () => {
          const plugin = Plugins.get("keyed");
          if (!plugin) return false;
          const was = plugin.actions;
          plugin.actions = { flip: { icon: () => "", available: () => true, multiple: true, choose: () => {},
              choices: () => Array.from({ length: 11 }, (_, i) => ({ id: "t" + i, desc: "T" + i, active: true })) } };
          menu.hide();
          menu.show();
          menu.push({ kind: "entry", entry: { list: "keyed", submenu: [{ key: "t", desc: "Toggles...", action: "flip" }] } });
          menu.dispatch("t");
          const ranges = menu.bar.legend.filter(hint => / of /.test(hint.what)).map(hint => hint.what).join();
          const shown = menu.choosing && menu.choices.bodyActions.length === 9;
          menu.hide();
          plugin.actions = was;
          if (!shown || ranges !== "") console.info("# " + [shown, ranges].join(" | "));
          return shown && ranges === "";
        }
      },
      {
        name: "a click on a bar item leaves the input and the filter, one cursor standing; a bar left with no stops gives the cursor back for good",
        until: () => {
          const plugin = Plugins.get("keyed");
          if (!plugin) return false;
          const was = plugin.items;
          plugin.items = [{ id: "a", actions: [{ key: "d" }] }];
          menu.hide();
          menu.show();
          menu.push({ kind: "entry", entry: { list: "keyed", bar: { left: [{ key: "c", desc: "Calendar", status: "clock", view: "calendar" }] } } });
          const click = () => Array.from(bar.rows[1].children).find(child => child.item?.desc === "Calendar")?.activated();
          menu.body.startFilter();
          click();
          menu.stepBack();
          const filter = menu.cursorOnBar && !menu.body.filtering && !menu.inputFocused;
          menu.focusOn("input");
          click();
          menu.stepBack();
          const input = menu.cursorOnBar && !menu.inputFocused;
          menu.hide();
          menu.show();
          menu.push({ kind: "entry", entry: { list: "keyed", bar: { left: [{ desc: "Items", list: "keyed" }] } } });
          const on = menu.dispatch("Down") && menu.dispatch("Down") && menu.cursorOnBar;
          plugin.items = [];
          plugin.items = [{ id: "a", actions: [{ key: "d" }] }];
          const gone = !menu.cursorOnBar;
          if (!filter || !input || !on || !gone) console.info("# " + [filter, input, on, gone].join(" | "));
          menu.hide();
          plugin.items = was;
          return filter && input && on && gone;
        }
      },
      {
        name: "on a level whose rows take ←→ the bar's cursor passes their pair, which RET cannot run; on the bar ←→ move it, the pair dimmed, and on the rows they step",
        until: () => {
          const plugin = Plugins.get("keyed");
          if (!plugin) return false;
          const was = [plugin.items, plugin.actions];
          let steps = 0;
          let mutes = 0;
          plugin.items = [{ id: "a" }];
          plugin.actions = { step: { pair: true, icon: () => "", available: () => true, run: () => steps++ }, mute: { icon: () => "", available: () => true, run: () => mutes++ } };
          menu.hide();
          menu.show();
          menu.push({ kind: "entry", entry: { list: "keyed", submenu: [{ key: ["Left", "Right"], desc: "Step", action: "step" }, { key: "m", desc: "Mute", action: "mute" }],
            bar: { left: [{ key: "v", desc: "Vee", cmd: "true", closes: false }] } } });
          const on = menu.dispatch("Down") && menu.dispatch("Down") && menu.cursorOnBar && menu.bar.cursorItem?.desc === "Mute";
          const moves = () => menu.help.filter(key => key.desc === Words.helpMove).map(key => [].concat(key.key).join()).join();
          const dimmed = () => menu.bar.actions.some(action => action.item.desc === "Step" && action.model.yielded(action.item));
          const onBar = moves() === "Left,Right,Up,Down" && dimmed();
          const moved = menu.dispatch("Right") && steps === 0 && menu.bar.cursorItem?.desc === "Vee" && menu.dispatch("Left") && menu.bar.cursorItem?.desc === "Mute";
          const runs = menu.dispatch("Return") && mutes === 1 && menu.cursorOnBar;
          const rows = menu.dispatch("Up") && !menu.cursorOnBar && !dimmed() && moves() === "Up,Down" && menu.dispatch("Right") && steps === 1;
          if (!(on && onBar && moved && runs && rows)) console.info("# " + [on, onBar, moved, runs, rows, moves(), steps].join(" | "));
          menu.hide();
          plugin.items = was[0];
          plugin.actions = was[1];
          return on && onBar && moved && runs && rows;
        }
      },
      {
        name: "a row whose key is dimmed takes no click, as a dimmed legend entry; lit again, it does",
        until: () => {
          const plugin = Plugins.get("keyed");
          if (!plugin) return false;
          const was = [plugin.items, plugin.actions, filledRow.item];
          let mutes = 0;
          plugin.items = [{ id: "a" }];
          plugin.actions = { mute: { icon: () => "", available: () => true, run: () => mutes++ } };
          menu.hide();
          menu.show();
          menu.push({ kind: "entry", entry: { list: "keyed", submenu: [{ key: "m", desc: "Mute", action: "mute" }] } });
          const mute = menu.body.barActions.find(item => item.desc === "Mute");
          filledRow.item = mute;
          filledRow.yielded = true;
          for (const button of [Qt.LeftButton, Qt.RightButton, Qt.MiddleButton]) filledRow.click(button);
          const dimmed = mutes === 0 && menu.levels.length === 1;
          filledRow.yielded = false;
          filledRow.click(Qt.LeftButton);
          const lit = mutes === 1;
          if (!(mute && dimmed && lit)) console.info("# " + [!!mute, dimmed, lit, mutes].join(" | "));
          menu.hide();
          plugin.items = was[0];
          plugin.actions = was[1];
          filledRow.item = was[2];
          return !!mute && dimmed && lit;
        }
      },
      {
        name: "leaving the filter, the cursor stays on the row its arrows moved to, and shows none where they did not move",
        until: () => {
          const plugin = Plugins.get("keyed");
          if (!plugin) return false;
          const was = plugin.items;
          plugin.items = Array.from({ length: 12 }, (_, i) => ({ id: "i" + i }));
          menu.hide();
          menu.show();
          menu.push(root.bareLevel);
          menu.body.startFilter();
          menu.dispatch("Down");
          menu.dispatch("Down");
          menu.stepBack();
          const carried = !menu.body.filtering && menu.body.cursorItem?.id === "i2" && menu.body.rows[2].current;
          menu.body.startFilter();
          menu.body.filter.search("i1");
          menu.stepBack();
          const none = !menu.body.filtering && !menu.body.cursorItem;
          menu.hide();
          plugin.items = was;
          return carried && none;
        }
      },
      {
        name: "Ctrl held lists the bar's keys, each named, a pair as one",
        start: () => menu.hold("Ctrl"),
        until: () => JSON.stringify(menu.hints.map(hint => [MenuKeys.label(hint.key, hint.paired), hint.desc])) === '[["C-x","X"],["C-↓↑","Volume"],["C-k","Clicked"],["C-1","a-1"],["C-0","+1"]]'
      },
      {
        name: "Ctrl held lists a level's fine step too, worded as ? words it",
        until: () => {
          menu.hide();
          menu.show();
          menu.push({ kind: "entry", entry: { submenu: [{ key: ["Left", "Right"], desc: "Brightness", action: "brightness" }] } });
          menu.hold("Ctrl");
          const listed = menu.hints.some(hint => MenuKeys.label(hint.key, hint.paired) === "C-←→" && hint.desc === Words.fine("Brightness"));
          menu.hold("");
          menu.hide();
          return listed;
        }
      },
      {
        name: "a built-in status is shaped by its own format, an entry's over it, and music by its value",
        until: () => {
          const value = (name, fields, format) => JSON.stringify(Statuses.value(Statuses.builtin[name], fields, format));
          return value("sink", { device: "Speakers", volume: "40%" }) === JSON.stringify({ text: "Speakers", detail: "40%" })
            && value("bluetooth", { state: "off" }) === JSON.stringify({ text: "", detail: "off" })
            && value("keepAwake", {}) === JSON.stringify({ text: "", detail: "" })
            && value("sink", { device: "Speakers", volume: "40%" }, "{volume}") === JSON.stringify({ text: "40%", detail: "" })
            && Statuses.value(Statuses.builtin.music, { song: "Song" }).text === "Song";
        }
      },
      {
        name: "in a bar, Bluetooth off is its glyph alone and connected its device and battery; an icon or a format of its own, or a row, says off",
        until: () => {
          const bluetooth = Statuses.builtin.bluetooth;
          const was = [bluetooth.fields, barItem.item, filledRow.item];
          const statusOf = item => Array.from(item.content).find(child => child instanceof MenuStatus);
          const shows = (fields, own = {}) => {
            bluetooth.fields = () => fields;
            barItem.item = Object.assign({ status: "bluetooth" }, own);
            filledRow.item = { key: "b", desc: "Bluetooth", status: "bluetooth" };
            return [statusOf(barItem).value, statusOf(filledRow)].map(status => status.text + "|" + status.detail).join(" ");
          };
          const off = { state: Words.off };
          const seen = [shows(off), shows({ device: "Headset", battery: "80%" }), shows(off, { icon: "x" }), shows(off, { format: "{state}" })].join(" / ");
          bluetooth.fields = was[0];
          barItem.item = was[1];
          filledRow.item = was[2];
          const want = "| |off / Headset|80% Headset|80% / |off |off / off| |off";
          if (seen !== want) console.info("# " + seen);
          return seen === want;
        }
      },
      {
        name: "in a bar, format \"{icon}\" shows the status's live glyph alone, its own value in the tip; an icon of its own still replaces it",
        until: () => {
          const bluetooth = Statuses.builtin.bluetooth;
          const was = [bluetooth.fields, bluetooth.glyph, barItem.item];
          const statusOf = Array.from(barItem.content).find(child => child instanceof MenuStatus);
          const shows = (glyph, own = {}) => {
            bluetooth.fields = () => ({ device: "Headset", battery: "80%" });
            bluetooth.glyph = () => glyph;
            barItem.item = Object.assign({ desc: "Bluetooth", status: "bluetooth", format: "{icon}" }, own);
            return [statusOf.glyph, statusOf.text + statusOf.detail, root.tipOf(barItem)].join("|");
          };
          const seen = [shows("a"), shows("b"), shows("a", { icon: "x" })].join(" / ");
          [bluetooth.fields, bluetooth.glyph, barItem.item] = was;
          const want = "a||Bluetooth, Headset, 80% / b||Bluetooth, Headset, 80% / x||Bluetooth, Headset, 80%";
          if (seen !== want) console.info("# " + seen);
          return seen === want;
        }
      },
      {
        name: "a bar entry with showWhen draws only while its state is on, or off after a !, its Ctrl key listed and acting while hidden",
        until: () => {
          if (KeepAwake.enabled) KeepAwake.toggle();
          menu.hide();
          menu.show();
          menu.push({ kind: "entry", entry: { submenu: [], bar: { right: [{ key: "a", desc: "Awake", action: "keepAwake", showWhen: "keepAwake" }, { key: "b", desc: "Asleep", action: "keepAwake", showWhen: "!keepAwake" }, "clock"] } } });
          const drawn = (desc = "Awake") => Array.from(bar.rows).some(part => Array.from(part.children).some(child => child.item?.desc === desc && child.visible))
            && menu.bar.stops.some(stop => stop.item.desc === desc);
          const hidden = !drawn() && drawn("Asleep");
          menu.hold("Ctrl");
          const listed = menu.hints.some(hint => hint.desc === "Awake");
          menu.hold("");
          const acted = menu.dispatch("Ctrl+a") && KeepAwake.enabled;
          const shown = drawn() && !drawn("Asleep");
          KeepAwake.toggle();
          const gone = !drawn() && drawn("Asleep");
          menu.hide();
          if (!hidden || !listed || !acted || !shown || !gone) console.info("# " + [hidden, listed, acted, shown, gone].join(" | "));
          return hidden && listed && acted && shown && gone;
        }
      },
      {
        name: "the keyboardLayoutOther state is off on the first layout",
        until: () => KeyboardLayout.index === 0 && States.builtin.keyboardLayoutOther?.() === false
      },
      {
        name: "a status says its state in lowercase but for a name",
        until: () => Statuses.value(Statuses.builtin.music, Statuses.builtin.music.fields()).text === "no song playing"
          && [Words.disconnected, Words.noInternet, Words.noDevice].every(word => word === word.toLowerCase())
      },
      {
        name: "a format fills its fields, and a field without a value leaves nothing",
        until: () => Statuses.formatted("{title} · {when}", { title: "Lunch", when: "13:00" }) === "Lunch · 13:00" && Statuses.formatted("{none} x", {}) === "x"
      },
      {
        name: "a middle click on a bar item or a row runs its status's toggle, and on a status without one nothing",
        until: () => {
          const awake = KeepAwake.enabled;
          barItem.item = { status: "keepAwake" };
          // A status by name only shows, yet takes the middle click.
          if (barItem.enabled) barItem.middleActivated();
          const bar = KeepAwake.enabled !== awake;
          pinRow.item = { key: "k", desc: "Awake", status: "keepAwake" };
          pinRow.middleActivated();
          const row = KeepAwake.enabled === awake;
          pinRow.item = { key: "c", desc: "Clock", status: "clock" };
          pinRow.middleActivated();
          return bar && row && KeepAwake.enabled === awake && menu.levels.length === 0;
        }
      },
      {
        name: "an unavailable bar entry is disabled though its status names a toggle",
        until: () => {
          const was = barItem.item;
          barItem.item = { key: "u", status: "sink", action: "sinkMute", enabled: false };
          const unavailable = !barItem.enabled;
          barItem.item = { key: "u", status: "sink", action: "sinkMute" };
          const available = barItem.enabled;
          barItem.item = was;
          return unavailable && available;
        }
      },
      {
        name: "a bar's glyph is as wide as its ink, which meets the item's padding as a letter does, never its icon square",
        timeout: 5000,
        until: () => glyphInk.tightBoundingRect.width > 0 && glyphInk.tightBoundingRect.width !== Config.theme.iconSize
          && Math.abs(iconItem.implicitWidth - glyphInk.tightBoundingRect.width - 2 * Metrics.itemPaddingX) < 0.5
      },
      {
        name: "a glyph centres its font's line on its square, where Nerd Fonts centre their icons, at the icon size and a line's, never lifted by rounding",
        until: () => [iconItem, linePrompt].every(owner => {
          const icon = root.findIn(owner, child => child instanceof Icon);
          const glyph = Array.from(icon.children).find(child => child instanceof Label);
          const line = Qt.createQmlObject("import QtQuick; FontMetrics {}", root);
          line.font = glyph.font;
          const centre = glyph.y + line.height / 2;
          line.destroy();
          return Math.abs(centre - icon.height / 2) < 0.05;
        })
      },
      {
        name: "a bar entry showing only a plugin's status takes a click, which activates the plugin",
        start: () => {
          menu.hide();
          barItem.item = menu.bar.slots.left.find(item => item.key === "k");
          if (barItem.enabled) barItem.activated();
        },
        until: () => barItem.enabled && Plugins.get("picked")?.text === "clicked"
      },
      {
        name: "a bar status cut to fit tips its value whole",
        until: () => root.tipOf(cutItem) === root.neighbour
      },
      {
        name: "a bar status shown whole has no tip",
        start: () => cutItem.width = cutItem.implicitWidth,
        until: () => root.tipOf(cutItem) === ""
      },
      {
        name: "a crowded bar keeps the clock whole and cuts its neighbour",
        start: () => crowded.width = crowdedSlot.wanted - 30,
        until: () => {
          const statuses = Array.from(crowdedSlot.content.children).filter(child => child instanceof BarItem).map(item => Array.from(item.content).find(child => child instanceof MenuStatus));
          return crowdedSlot.width < crowdedSlot.wanted && statuses.length === 2 && statuses[0].strong && !statuses[0].cut && statuses[1].cut;
        }
      },
      {
        name: "a plugin's barView draws in place of its status, with its tip, and the status beside it is drawn as ever",
        until: () => {
          const [drawn, clock] = Array.from(drawnSlot.content.children).filter(child => child instanceof BarItem);
          const statusOf = item => Array.from(item?.content ?? []).find(child => child instanceof MenuStatus);
          const view = Array.from(drawn?.content ?? []).find(child => child instanceof Loader)?.item;
          return !!view && view.plugin === Plugins.get("drawn") && !statusOf(drawn).visible && root.tipOf(drawn) === "drawn"
            && drawn.implicitWidth === view.width + 2 * Metrics.itemPaddingX && statusOf(clock).visible && Math.round(clock.x) === Math.round(drawn.width);
        }
      },
      {
        name: "a crowded bar cuts its long value first, keeping a short one whole",
        start: () => {
          root.acted = { step: 0 };
          menu.hide();
          menu.show();
          menu.push({ kind: "entry", entry: { submenu: [], bar: { left: [{ desc: "Next", status: "calendar", format: root.neighbour }, { desc: "Net", status: "calendar", format: "connected" }] } } });
        },
        until: () => {
          const at = root.acted;
          if (at.passed !== undefined) return at.passed;
          if (at.step === 1) {
            bar.room = bar.implicitWidth - 15 * Metrics.cell;
            bar.width = bar.room;
          }
          if (++at.step <= 3) return false;
          const seen = Array.from(bar.rows[1].children).filter(child => child instanceof BarItem)
            .map(item => Array.from(item.content).find(child => child instanceof MenuStatus)).map(status => status.text + (status.cut ? " cut" : ""));
          at.passed = seen.length === 2 && seen[0] === root.neighbour + " cut" && seen[1] === "connected";
          if (!at.passed) console.info("# " + seen.join(" | "));
          bar.room = 300;
          bar.width = Qt.binding(() => bar.implicitWidth);
          menu.hide();
          if (at.passed) root.acted = null;
          return at.passed;
        }
      },
      root.keptLabels("a crowded bar whose actions keep their labels cuts their long value, never a label", 15, { list: "keyed", submenu: [{ key: "s", desc: "Sort...", cmd: "true" },
        { key: "n", desc: "New task...", cmd: "true" }, { key: "y", desc: "Sync", status: "calendar", format: root.neighbour, cmd: "true" }] },
        "Sort...,New task...,Sync" + root.neighbour + " cut"),
      // A six-character value stays whole, so the long one alone gives way, down to two characters before a label does.
      root.keptLabels("a crowded bar's labels hold while its long value can still give way, a short one whole", 4, { list: "refusing", submenu: [{ key: "s", desc: "Sort...", action: "sort" },
        { key: "d", desc: "Done...", action: "completed" }, { key: "n", desc: "New task...", action: "add" }] }, "Sort...by due date cut,Done...hidden,New task..."),
      // As short as the cursor's `RET tick` leaves the Tasks bar at 960 px.
      root.keptLabels("a crowded bar's labels hold while its long value gives down to two characters", 6, { list: "refusing", submenu: [{ key: "s", desc: "Sort...", action: "sort" },
        { key: "d", desc: "Done...", action: "completed" }, { key: "n", desc: "New task...", action: "add" }] }, "Sort...by due date cut,Done...hidden,New task..."),
      {
        name: "a list level's bar whose actions fit only without the legend cuts the same text at rest, with the cursor on a row and on the bar",
        start: () => {
          const plugin = Plugins.get("keyed");
          root.acted = { step: 0, seen: [], was: plugin.items };
          plugin.items = [{ id: "a", verb: "tick" }, { id: "b", verb: "untick" }];
          menu.hide();
          menu.show();
          menu.push({ kind: "entry", entry: { list: "keyed", submenu: [{ key: "n", desc: "New task...", cmd: "true" },
            { key: "y", desc: "Sync", status: "calendar", format: root.neighbour, cmd: "true" }] } });
        },
        // A step a poll, as the bar lays itself out between them: room for the actions alone, then ↓ onto each row and the bar.
        until: () => {
          const at = root.acted;
          if (at.passed !== undefined) return at.passed;
          if (at.step === 1) {
            bar.room = bar.labelledWidths.reduce((sum, width) => sum + width, 0) + (bar.labelledWidths.length - 1) * bar.parts[0].spacing
              + bar.slotWidths.reduce((sum, width) => sum + width + bar.spacing, 0);
            bar.width = bar.room;
          }
          if (at.step > 2 && at.step < 7) at.seen.push(Array.from(bar.parts[0].children).filter(child => child instanceof MenuRow)
            .map(row => Array.from(row.content).find(child => child instanceof MenuStatus)).map(status => status.text + status.detail + ":" + Math.round(status.width)).join());
          if (at.step > 2 && at.step < 6) menu.dispatch("Down");
          if (++at.step <= 7) return false;
          at.passed = menu.cursorOnBar && at.seen.length === 4 && at.seen.every(seen => seen === at.seen[0]) && at.seen[0].includes(root.neighbour);
          if (!at.passed) console.info("# " + [menu.cursorOnBar, at.seen.join(" | ")].join(" | "));
          bar.room = 300;
          bar.width = Qt.binding(() => bar.implicitWidth);
          menu.hide();
          Plugins.get("keyed").items = at.was;
          if (at.passed) root.acted = null;
          return at.passed;
        }
      },
      {
        name: "a crowded bar shows an action by its glyph alone, its name and value in its tip",
        until: () => {
          const status = Array.from(compactRow.content).find(child => child instanceof MenuStatus);
          return status.detail === "" && status.text === "" && root.tipOf(compactRow) === "Sort, by due date";
        }
      },
      {
        name: "a crowded bar keeps an action's value beside its glyph while it warns",
        start: () => compactRow.item = Object.assign({}, compactRow.item, { tone: "warning" }),
        until: () => Array.from(compactRow.content).find(child => child instanceof MenuStatus).detail === "by due date"
      },
      {
        name: "a bar's action keeps its widest width as its value narrows, so what follows it holds still",
        start: () => {
          menu.hide();
          menu.show();
          root.acted = { step: 0 };
          heldRow.item = { key: "s", desc: "Sync", status: "clock", format: "updated 15:15" };
        },
        // A step a poll, as the row lays itself out between them.
        until: () => {
          const at = root.acted;
          if (at.step++ === 1) {
            at.wide = heldRow.implicitWidth;
            heldRow.item = { key: "s", desc: "Sync", status: "clock", format: "x" };
          }
          if (at.step < 3) return false;
          const passed = heldRow.implicitWidth < at.wide && heldRow.heldWidth === at.wide;
          if (passed) root.acted = null;
          return passed;
        }
      },
      {
        name: "a bar's action lets go of its widest width on another level",
        start: () => menu.push(root.gridLevel),
        until: () => {
          const passed = heldRow.heldWidth === heldRow.implicitWidth;
          if (passed) menu.hide();
          return passed;
        }
      },
      {
        name: "a crowded bar's action spins its glyph while its status works, its label shown staying still",
        start: () => {
          Plugins.get("devices").phase = "working";
          const sync = { key: "s", desc: "Sync", icon: Glyphs.search, status: "devices" };
          compactRow.item = sync;
          heldRow.item = sync;
        },
        until: () => {
          const busy = row => Array.from(row.content).find(child => child instanceof MenuStatus).busy;
          const passed = busy(compactRow) && !busy(heldRow);
          if (passed) Plugins.get("devices").phase = "idle";
          return passed;
        }
      },
      {
        name: "a spacer puts two bar items a gap further apart, or the width it sets, counted in the slot's width, and the cursor passes it",
        start: () => {
          menu.hide();
          menu.show();
          root.acted = { step: 0, apart: [], wanted: [] };
        },
        // A step a poll, as the bar lays out each level's slots between them: none, one by name, one of 24 px.
        until: () => {
          const at = root.acted;
          const spacers = [[], ["spacer"], [{ spacer: 24 }]];
          const items = Array.from(bar.rows[1].children).filter(child => child instanceof BarItem);
          const shown = name => items.find(child => child.item?.desc === name);
          if (at.step > 0) {
            const [a, b] = [shown("A"), shown("B")];
            const spacer = items.find(child => child.item?.spacer)?.item.spacer ?? 0;
            if (!a || !b || spacer !== [0, 0, 2 * Metrics.itemPaddingX, 24][at.step] || b.x <= a.x) return false;
            at.apart.push(b.x - a.x);
            at.wanted.push(bar.slotWidths[0]);
          }
          if (at.step === 3) {
            const gaps = at.apart.slice(1).map(apart => apart - at.apart[0]);
            const wider = at.wanted.slice(1).map(wanted => wanted - at.wanted[0]);
            const stops = menu.bar.stops.map(stop => stop.item.desc).join() === "A,B";
            const passes = menu.dispatch("Down") && menu.dispatch("Down") && menu.bar.cursorItem?.desc === "A" && menu.dispatch("Right") && menu.bar.cursorItem?.desc === "B";
            const passed = gaps.join() === 2 * Metrics.itemPaddingX + ",24" && wider.join() === gaps.join() && stops && passes;
            if (!passed) console.info("# " + [gaps, wider, stops, passes].join(" | "));
            menu.hide();
            root.acted = null;
            return passed;
          }
          menu.push({ kind: "entry", entry: { submenu: [{ key: "x", desc: "X", cmd: "true" }],
            bar: { left: [{ key: "a", desc: "A", icon: Glyphs.search, cmd: "true" }].concat(spacers[at.step], [{ key: "b", desc: "B", icon: Glyphs.search, cmd: "true" }]) } } });
          at.step++;
          return false;
        }
      },
      {
        name: "a group stands the slot's gap apart from its neighbours, counted in the slot's width; one all hidden adds nothing",
        start: () => {
          if (KeepAwake.enabled) KeepAwake.toggle();
          root.acted = { step: 0, seen: [], gaps: [] };
        },
        // A step a poll, as the bar lays out each level's slots between them.
        until: () => {
          const at = root.acted;
          const item = key => ({ key, desc: key.toUpperCase(), icon: Glyphs.search, cmd: "true" });
          const hidden = { group: [Object.assign(item("c"), { showWhen: "keepAwake" })] };
          const bars = [[item("a"), item("b")], [item("a"), { group: [item("b")] }, hidden], [hidden, { group: [item("a")] }, item("b")]];
          if (at.step > 0) {
            const items = Array.from(bar.rows[1].children).filter(child => child instanceof BarItem && child.visible);
            at.gaps.push(Math.round(bar.spacing));
            at.seen.push(items.length === 2 ? Math.round(items[1].x - items[0].x - items[0].width) + ":" + Math.round(bar.slotWidths[0] - items[0].width - items[1].width) : "");
          }
          if (at.step === bars.length) {
            menu.hide();
            root.acted = null;
            const want = at.gaps.map((gap, i) => i ? gap + ":" + gap : "0:0").join();
            if (at.seen.join() !== want) console.info("# " + at.seen.join(" | "));
            return at.seen.join() === want;
          }
          menu.hide();
          menu.show();
          menu.push({ kind: "entry", entry: { submenu: [], bar: { left: bars[at.step++] } } });
          return false;
        }
      },
      {
        name: "a split bar's parts are its actions and each run of a slot's items, from its first shown item to its last; a group all hidden adds none",
        start: () => {
          if (KeepAwake.enabled) KeepAwake.toggle();
          menu.hide();
          menu.show();
          const item = key => ({ key, desc: key.toUpperCase(), icon: Glyphs.search, cmd: "true" });
          menu.push({ kind: "entry", entry: { submenu: [], bar: { left: [item("a"), "spacer", item("b"), { group: [item("c"), "spacer", item("d")] }, { group: [Object.assign(item("e"), { showWhen: "keepAwake" })] }],
            right: [{ group: [item("f")] }, item("g")] } } });
        },
        until: () => {
          const shown = desc => Array.from(bar.rows[1].children).concat(Array.from(bar.rows[3].children)).find(child => child.item?.desc === desc);
          const spans = [["A", "B"], ["C", "D"], ["F", "F"], ["G", "G"]].map(([first, last]) => [shown(first).x, shown(last).x + shown(last).width - shown(first).x].map(Math.round).join());
          const seen = bar.parts.slice(1).map(part => [part.x - bar.rows[part.parent === bar.rows[1].parent ? 1 : 3].x, part.width].map(Math.round).join());
          const passed = bar.parts.length === 5 && bar.parts[0] === bar.rows[0] && seen.join(" ") === spans.join(" ");
          if (!passed) console.info("# " + bar.parts.length + " | " + seen.join(" ") + " | " + spans.join(" "));
          return passed;
        }
      },
      {
        name: "a bar with a group splits into pills, its gaps an island gap plus the islands' padding; a level's bar without one stays one island",
        until: () => {
          const was = Config.menu.bar.right;
          Config.menu.bar.right = [{ group: [{ key: "z", desc: "Z", icon: Glyphs.search, cmd: "true" }] }];
          menu.hide();
          menu.show();
          const top = menu.bar.split && bar.spacing === Config.theme.islandGap + 2 * Config.theme.padding;
          menu.push({ kind: "entry", entry: { submenu: [], bar: { left: [{ key: "a", desc: "A", icon: Glyphs.search, cmd: "true" }] } } });
          const level = !menu.bar.split && bar.spacing === Config.theme.spacing;
          menu.hide();
          Config.menu.bar.right = was;
          if (!top || !level) console.info("# " + [top, level].join(" | "));
          return top && level;
        }
      },
      {
        name: "the centre holds the bar's middle while a side wants more than its half, as that side's text gives way within it",
        start: () => {
          root.acted = { step: 0 };
          menu.hide();
          menu.show();
          menu.push({ kind: "entry", entry: { submenu: [], bar: { left: [{ key: "a", desc: "A", icon: Glyphs.search, cmd: "true" }], center: [{ desc: "Net", status: "calendar", format: "connected" }],
            right: [{ desc: "Next", status: "calendar", format: root.neighbour }] } } });
        },
        until: () => {
          const at = root.acted;
          if (at.passed !== undefined) return at.passed;
          const [centre, right] = [bar.rows[2], bar.rows[3]];
          // Half way between the right side's least and all it wants.
          if (at.step === 1) {
            bar.room = centre.parent.wanted + 2 * bar.spacing + right.parent.contentMinimum + right.parent.wanted;
            bar.width = bar.room;
          }
          if (++at.step <= 3) return false;
          const middle = centre.parent.x + centre.x + centre.width / 2;
          const item = Array.from(right.children).find(child => child instanceof BarItem);
          const cut = item ? Array.from(item.content).find(child => child instanceof MenuStatus)?.cut : null;
          at.passed = Math.abs(middle - bar.width / 2) < 1 && right.parent.width < right.parent.wanted && cut === true;
          if (!at.passed) console.info("# " + [middle, bar.width / 2, right.parent.width, right.parent.wanted, cut].join(" | "));
          bar.room = 300;
          bar.width = Qt.binding(() => bar.implicitWidth);
          menu.hide();
          if (at.passed) root.acted = null;
          return at.passed;
        }
      },
      {
        name: "a body-less level's name leads its bar, its desc strong and its status's value right after it, before its actions; another level's bar has none",
        until: () => {
          menu.hide();
          menu.show();
          menu.push({ kind: "entry", entry: { desc: "Wallpaper", status: "tooltipped", layout: ["bar"], submenu: [{ key: "r", desc: "Random", icon: "x", cmd: "true", closes: false }] } });
          const labels = root.findAll(bar, child => child instanceof Label && child.visible && child.text !== "");
          const at = labels.findIndex(label => label.text === "Wallpaper");
          const named = menu.bar.head?.value === "x" && at >= 0 && labels[at].strong && labels[at + 1]?.text === "x" && labels[at + 2]?.text === "r";
          menu.push({ kind: "entry", entry: { list: "keyed", submenu: [{ key: "m", desc: "Mute", cmd: "true" }] } });
          const none = menu.bar.head === null && !root.findAll(bar, child => child instanceof Label && child.visible && child.text === "Wallpaper").length;
          menu.hide();
          return named && none;
        }
      },
      {
        name: "a level's fold shows its bar's actions by key and icon from the start; their keys act either way and ? names them",
        until: () => {
          const level = fold => ({ desc: "Resize", fold, layout: ["bar"], submenu: [{ key: "f", desc: "Full width", icon: "x", cmd: "true", closes: false }] });
          const named = () => {
            menu.hold("Help");
            const listed = menu.hints.some(hint => hint.desc === "Full width");
            menu.hold("");
            return listed;
          };
          menu.hide();
          menu.show();
          menu.push({ kind: "entry", entry: level("icons") });
          const icons = menu.bar.folded && bar.compact && menu.bar.actions.length === 1 && named() && menu.dispatch("f") && menu.open;
          menu.push({ kind: "entry", entry: level(undefined) });
          const labels = menu.focused.fold === "" && menu.bar.folded === menu.bar.narrowed && menu.bar.actions.length === 1 && named() === menu.bar.folded;
          if (!icons || !labels) console.info("# " + [icons, labels].join(" | "));
          menu.hide();
          return icons && labels;
        }
      },
      {
        name: "a bar of keys alone is a row tall, as one with the slots' items is",
        start: () => {
          menu.show();
          menu.push({ kind: "entry", entry: { submenu: [] } });
        },
        until: () => {
          const keysAlone = menu.bar.legend.length > 0 && menu.bar.actions.length === 0 && ["left", "center", "right"].every(slot => menu.bar.slots[slot].length === 0);
          const tall = bar.implicitHeight >= Metrics.row;
          if (keysAlone && tall) menu.hide();
          return keysAlone && tall;
        }
      }
    ]
  }
}
