import QtQuick
import Quickshell
import qs
import qs.builtins
import qs.services
import qs.ui
import qs.widgets.menu
import "ui/places.js" as Places

Fixture {
  id: root

  tests: Suite {
    id: suite
    cases: [
      {
        name: "menu.layout lists the islands top to bottom, each once: [ body input bar ] puts the input between the body and the bar",
        until: () => {
          const before = menu.layout.join();
          Config.menu.layout = ["body", "input", "input", "bar"];
          const after = menu.layout.join();
          Config.menu.layout = ["input", "body", "bar"];
          return before === "input,body,bar" && after === "body,input,bar";
        }
      },
      {
        name: "a level whose layout has no body draws its entries as its bar's actions, their keys acting, no cursor on rows unseen; a level or picker opened from it opens in the layout it opened from, its choices right above the bar",
        until: () => {
          const resize = { layout: ["bar"], submenu: [{ key: "f", desc: "Full width", icon: "x", cmd: "true", closes: false }, { key: "s", desc: "Sub", icon: "x", submenu: [{ key: "g", desc: "Go", icon: "x", cmd: "true" }] }] };
          menu.hide();
          menu.show();
          menu.push({ kind: "entry", entry: resize });
          const level = menu.layout.join() === "bar" && menu.body.barOnly && menu.body.barActions.length === 2 && menu.body.bodyActions.length === 0
            && menu.body.cursorRows.length === 0 && !menu.bar.empty && menu.shown.includes(menu.body);
          const acts = menu.dispatch("f") && menu.open && !menu.dispatch("Return");
          const child = menu.dispatch("s") && menu.layout.join() === "input,body,bar" && !menu.body.barOnly && menu.body.bodyActions.length === 1;
          menu.dispatch("Escape");
          const back = menu.layout.join() === "bar" && menu.body.barOnly;
          menu.openChoices({ desc: "Pick..." }, { icon: () => "", available: () => true, choose: () => {}, choices: () => [{ id: "a", desc: "A" }] }, menu.body);
          const choices = menu.layout.join() === "choices,bar";
          menu.dispatch("Escape");
          menu.pickList("devices");
          const picker = menu.layout.join() === "input,body,bar" && menu.body.filtering;
          if (!level || !acts || !child || !back || !choices || !picker) console.info("# " + [level, acts, child, back, choices, picker, menu.layout.join()].join(" | "));
          menu.hide();
          return level && acts && child && back && choices && picker;
        }
      },
      {
        name: "a level of a bar alone is as wide as its name, actions and legend, twelve characters at least, never narrower on its visit as its value changes; its entry's width wins",
        start: () => {
          root.acted = { step: 0 };
          menu.hide();
          menu.show();
          menu.push({ kind: "entry", entry: { desc: "Wallpaper", status: "tooltipped", layout: ["bar"], submenu: [{ key: "r", desc: "Random", icon: "x", cmd: "true" }] } });
        },
        // A step a poll, as the bar measures the level after it arrives.
        until: () => {
          const at = root.acted;
          if (at.passed !== undefined) return at.passed;
          const fitted = wanted => Places.fitted(wanted, 2 * Config.theme.padding, 12 * Metrics.cell, Config.menu.width);
          const value = Plugins.get("tooltipped");
          if (at.step === 2) {
            at.width = menu.body.width;
            at.fits = bar.wanted > 0 && at.width === fitted(bar.wanted) && at.width < Config.menu.width;
            value.text = "sea-sunset";
          }
          if (at.step === 3) {
            at.grown = menu.body.width > at.width ? menu.body.width : 0;
            value.text = "x";
          }
          if (at.step === 4) {
            at.held = at.grown > 0 && menu.body.width === at.grown;
            value.text = Qt.binding(() => value.state.text ?? "");
            // Its name and one glyph, short of twelve characters.
            Config.menu.keysHint = false;
            menu.push({ kind: "entry", entry: { desc: "X", fold: "icons", layout: ["bar"], submenu: [{ key: "f", desc: "F", icon: "x", cmd: "true" }] } });
          }
          if (at.step === 6) {
            at.floor = bar.wanted < 12 * Metrics.cell && menu.body.width === 2 * Config.theme.padding + 12 * Metrics.cell;
            Config.menu.keysHint = true;
            menu.push({ kind: "entry", entry: { desc: "Resize", layout: ["bar"], submenu: [{ key: "f", desc: "Full width", icon: "x", cmd: "true" }] }, width: 500 });
          }
          if (++at.step <= 8) return false;
          at.passed = at.fits && at.held && at.floor && menu.body.width === 500;
          if (!at.passed) console.info("# " + [at.width, at.grown, bar.wanted, at.fits, at.held, at.floor, menu.body.width].join(" | "));
          menu.hide();
          if (at.passed) root.acted = null;
          return at.passed;
        }
      },
      {
        name: "a level of a bar alone takes what its bar lays out, each part of its name rounded up as the layout does, so no action's label is cut",
        start: () => {
          root.acted = { step: 0 };
          menu.hide();
          menu.show();
          menu.push({ kind: "entry", entry: { desc: "Wallpaper", status: "tooltipped", layout: ["bar"], submenu: [{ key: "r", desc: "Random", cmd: "true" }] } });
        },
        until: () => {
          // The test font's widths are whole pixels: a value a proportional font draws fractionally wide.
          const at = root.acted;
          if (at.fits !== undefined) return at.fits;
          if (at.step === 2) bar.valueWidest = 40.5;
          if (++at.step <= 4) return false;
          at.fits = bar.wanted >= bar.implicitWidth;
          if (!at.fits) console.info("# " + [bar.wanted, bar.implicitWidth].join(" | "));
          menu.hide();
          return at.fits;
        }
      },
      {
        name: "a level of a bar alone keeps the widest its bar has shown, never narrower as a bar item's value shortens",
        start: () => {
          root.acted = { step: 0 };
          menu.hide();
          menu.show();
          menu.push({ kind: "entry", entry: { desc: "Volume", layout: ["bar"], bar: { right: ["tooltipped"] }, submenu: [{ key: "r", desc: "Raise", icon: "x", cmd: "true" }] } });
        },
        until: () => {
          const at = root.acted;
          if (at.passed !== undefined) return at.passed;
          const value = Plugins.get("tooltipped");
          if (at.step === 2) {
            at.width = menu.body.width;
            value.text = "a much longer value than before";
          }
          if (at.step === 4) {
            at.grown = menu.body.width > at.width ? menu.body.width : 0;
            value.text = "x";
          }
          if (++at.step <= 6) return false;
          at.passed = at.grown > 0 && menu.body.width === at.grown;
          if (!at.passed) console.info("# " + [at.width, at.grown, menu.body.width].join(" | "));
          value.text = Qt.binding(() => value.state.text ?? "");
          menu.hide();
          if (at.passed) root.acted = null;
          return at.passed;
        }
      },
      {
        name: "? on a level of a bar alone lists its keys on an island right above the bar, gone as it closes; a level with a body lists them there",
        until: () => {
          menu.hide();
          menu.show();
          menu.push({ kind: "entry", entry: { fold: "icons", layout: ["bar"], submenu: [{ key: "f", desc: "Full width", icon: "x", cmd: "true" }] } });
          menu.dispatch("?");
          const apart = menu.layout.join() === "keys,bar" && menu.hints.some(hint => hint.desc === "Full width");
          menu.dispatch("x");
          const closed = menu.layout.join() === "bar";
          menu.push({ kind: "entry", entry: { submenu: [{ key: "f", desc: "Full width", icon: "x", cmd: "true" }] } });
          menu.dispatch("?");
          const body = menu.layout.join() === "input,body,bar" && menu.hinted === menu.body;
          if (!apart || !closed || !body) console.info("# " + [apart, closed, body, menu.layout.join()].join(" | "));
          menu.hide();
          return apart && closed && body;
        }
      },
      {
        name: "a level of a bar alone passes clicks past its islands to the windows behind, its ? list too; the top level and a level with a body take them, to dismiss",
        until: () => {
          menu.hide();
          menu.show();
          const top = !menu.bodyless;
          menu.push({ kind: "entry", entry: { layout: ["bar"], submenu: [{ key: "s", desc: "Sub", icon: "x", submenu: [] }] } });
          const alone = menu.bodyless;
          menu.dispatch("?");
          const listing = menu.bodyless;
          menu.dispatch("x");
          menu.dispatch("s");
          const child = !menu.bodyless;
          menu.hide();
          return top && alone && listing && child;
        }
      },
      {
        name: "a click on a bar item of a level of a bar alone runs it and leaves no cursor on the bar, so one ESC leaves the level",
        until: () => {
          menu.hide();
          menu.show();
          menu.push({ kind: "entry", entry: { layout: ["bar"], submenu: [{ key: "f", desc: "Full width", icon: "x", cmd: "true", closes: false }],
            bar: { left: [{ key: "g", desc: "Go", icon: "x", cmd: "true", closes: false }] } } });
          const item = menu.bar.items.find(item => item.desc === "Go");
          if (item) menu.clickBar(item);
          const clicked = !!item && menu.open && !menu.cursorOnBar;
          menu.dispatch("Escape");
          const left = menu.open && menu.levels.length === 0;
          if (!clicked || !left) console.info("# " + [clicked, left, menu.levels.length].join(" | "));
          menu.hide();
          return clicked && left;
        }
      },
      {
        name: "a layout without an input shows no level's input and filters nothing",
        until: () => {
          menu.hide();
          menu.levels = [{ kind: "entry", entry: Object.assign({}, root.keyedLevel.entry, { list: "hides" }) }];
          const before = menu.input.input !== null && menu.body.slashFilters;
          Config.menu.layout = ["body", "bar"];
          const without = menu.input.input === null && !menu.body.slashFilters && !menu.dispatch("Tab") && !menu.inputFocused;
          Config.menu.layout = ["input", "body", "bar"];
          menu.levels = [];
          return before && without;
        }
      },
      {
        name: "a picker on a layout without an input still takes its arrows, as the filter's",
        until: () => {
          if (Plugins.get("many")?.items.length !== 10000) return false;
          menu.hide();
          Config.menu.layout = ["body", "bar"];
          menu.pickList("many");
          const was = menu.body.filter.current;
          const taken = menu.handleKey({ key: Qt.Key_Down, modifiers: Qt.NoModifier, text: "" });
          const moved = menu.body.filtering && menu.body.filter.current !== was;
          menu.hide();
          Config.menu.layout = ["input", "body", "bar"];
          return taken && moved;
        }
      },
      {
        name: "a picker says its range beside PgDn: on a layout without an input in its legend, as a docked list's 0 does, else in the input",
        until: () => {
          if (Plugins.get("many")?.items.length !== 10000) return false;
          const range = () => menu.body.legend.find(hint => hint.key === "Page_Down")?.what ?? "";
          menu.hide();
          Config.menu.layout = ["body", "bar"];
          menu.pickList("many");
          const first = range();
          menu.dispatch("Page_Down");
          const paged = range() === menu.body.filter.range[0]?.what && range() !== first;
          menu.hide();
          Config.menu.layout = ["input", "body", "bar"];
          menu.pickList("many");
          const withInput = range();
          const inPrompt = root.inputPrompt().keys.map(hint => MenuKeys.label(hint.key) + " " + hint.what).join();
          menu.hide();
          return first === Words.rangeOf(0, 9, 10000) && paged && withInput === "" && inPrompt === "PgDn " + first;
        }
      },
      {
        name: "↑ past the body's first row lands on the docked level's last row, ↓ past its last back on the body's first; nothing lies above it, and ←→ never cross",
        until: () => {
          const pin = root.docking(2);
          const key = code => menu.handleKey({ key: code, modifiers: Qt.NoModifier, text: "" });
          const onBody = key(Qt.Key_Down) && menu.body.cursor.current === "a" && key(Qt.Key_Left) && menu.focused === menu.body;
          const up = key(Qt.Key_Up) && menu.focused === pin && pin.cursor.current === "b-2" && pin.rows[1].current;
          const top = key(Qt.Key_Up) && key(Qt.Key_Up) && menu.focused === pin && pin.cursor.current === "a-1";
          const down = key(Qt.Key_Down) && key(Qt.Key_Down) && menu.focused === menu.body && menu.body.cursor.current === "a" && !pin.rows.some(row => row.current);
          return onBody && up && top && down && root.undocking();
        }
      },
      {
        name: "TAB visits the input of the island with the cursor, then each other on screen top to bottom, then the rows it left; S-TAB the reverse",
        until: () => {
          Config.menu.input = { desc: "Note", cmd: "true" };
          const pin = root.docking(2);
          const tab = { key: Qt.Key_Tab, modifiers: Qt.NoModifier, text: "\t" };
          const backtab = { key: Qt.Key_Backtab, modifiers: Qt.ShiftModifier, text: "" };
          const at = () => menu.inputFocused ? menu.input.input?.desc : menu.focused === menu.body ? "body" : menu.focused.island;
          const steps = [tab, tab, tab, backtab, backtab, backtab].map(key => menu.handleKey(key) && at());
          menu.dispatch("t");
          const fromPin = [tab, tab, tab].map(key => menu.handleKey(key) && at());
          Config.menu.input = null;
          if (steps.join() !== "Note,Add a task...,body,Add a task...,Note,body" || fromPin.join() !== "Add a task...,Note,t") console.info("# " + steps.join() + " / " + fromPin.join());
          return steps.join() === "Note,Add a task...,body,Add a task...,Note,body" && fromPin.join() === "Add a task...,Note,t" && pin.focused && root.undocking();
        }
      },
      {
        name: "a docked list's / and a bar's +N filter the whole list, naming its pins by their labels",
        until: () => {
          if (Lists.items("devices").length !== 2) return false;
          const pins = [{ match: "b-*", desc: "Bee" }];
          root.docking(1);
          menu.hide();
          Config.menu.entries = [Object.assign({}, Config.menu.entries[0], { pins })].concat(Config.menu.entries.slice(1));
          menu.show();
          const labels = model => model.filter.items.map(item => item.desc).join();
          menu.dispatch("t");
          const pinned = menu.dispatch("/") && labels(menu.modelOf("t")) === "Bee,a-1";
          root.undocking();
          menu.show();
          menu.bar.barOf([{ desc: "D", list: "devices", limit: 1, pins }]).find(item => item.key === "0")?.select();
          const barred = menu.level?.picking && labels(menu.body) === "Bee,a-1";
          if (!pinned || !barred) console.info("# " + [pinned, barred, labels(menu.body)].join(" | "));
          menu.hide();
          return pinned && barred;
        }
      },
      {
        name: "a key path through a docked entry runs what it runs undocked, closing the menu it opened",
        start: () => {
          root.docking(2);
          menu.hide();
          root.pathRan = menu.press("t 2");
          root.pathClosed = !menu.open;
        },
        until: () => root.pathRan && root.pathClosed && Plugins.get("picked")?.text === "b-2" && root.undocking()
      },
      {
        name: "a docked entry leaves the top level's rows for its island: its key gives it the cursor, where a digit runs its item",
        start: () => {
          const pin = root.docking(2);
          const left = !menu.body.items.some(item => item.key === "t") && pin.rows.length === 2 && pin.rows[1].key === "2";
          const focused = menu.dispatch("t") && menu.focused === pin && menu.levels.length === 0 && pin.focused && !menu.body.focused;
          root.acted = left && focused && menu.dispatch("1");
        },
        until: () => root.acted && Plugins.get("picked")?.text === "a-1" && root.undocking()
      },
      {
        name: "with a level docked, its digit at open runs its item, the cursor staying in the body",
        start: () => {
          root.acted = null;
          Quickshell.execDetached(["sh", "-c", "echo none > \"$XDG_RUNTIME_DIR/picked\""]);
        },
        until: () => {
          if (root.acted === null) {
            if (Plugins.get("picked")?.text !== "none") return false;
            root.docking(2);
            root.acted = menu.handleKey({ key: Qt.Key_2, modifiers: Qt.NoModifier, text: "2" }) && menu.focused === menu.body && menu.levels.length === 0;
            return false;
          }
          return root.acted && Plugins.get("picked")?.text === "b-2" && root.undocking();
        }
      },
      {
        name: "a docked level's letter acts only while it has the cursor; the top level's letters act from it too",
        until: () => {
          const plugin = Plugins.get("devices");
          if (!plugin) return false;
          let flipped = 0;
          plugin.actions = { flip: { icon: () => "", available: () => true, run: () => flipped++ } };
          root.docking(2);
          const key = (code, text) => ({ key: code, modifiers: Qt.NoModifier, text });
          menu.handleKey(key(Qt.Key_F, "f"));
          const unbound = flipped === 0 && menu.focused === menu.body && menu.levels.length === 0;
          menu.handleKey(key(Qt.Key_T, "t"));
          const pinned = menu.focused === menu.modelOf("t");
          const ran = menu.handleKey(key(Qt.Key_F, "f")) && flipped === 1;
          const opened = menu.handleKey(key(Qt.Key_A, "a")) && menu.level?.entry?.desc === "Audio";
          plugin.actions = {};
          if (!unbound || !pinned || !ran || !opened) console.info("# " + [flipped, unbound, pinned, ran, opened].join(" | "));
          return unbound && pinned && ran && opened && root.undocking();
        }
      },
      {
        name: "with a docked level's cursor its own key runs its row on that key, as the path t t does; t alone only gives it the cursor",
        start: () => {
          root.acted = null;
          Quickshell.execDetached(["sh", "-c", "echo none > \"$XDG_RUNTIME_DIR/picked\""]);
        },
        until: () => {
          if (root.acted === null) {
            if (Plugins.get("picked")?.text !== "none") return false;
            root.docking(2);
            menu.hide();
            Config.menu.entries = [Object.assign({}, Config.menu.entries[0], { submenu: [{ key: "t", desc: "New task", cmd: "echo new > \"$XDG_RUNTIME_DIR/picked\"" }] }), Config.menu.entries[1]];
            const focused = menu.press("t") && menu.open && menu.focused === menu.modelOf("t") && menu.levels.length === 0;
            menu.hide();
            root.acted = focused && menu.press("t t");
            return false;
          }
          return root.acted && Plugins.get("picked")?.text === "new" && root.undocking();
        }
      },
      {
        name: "a key path's digit runs the docked level's item, as the path through it does",
        start: () => {
          root.acted = null;
          Quickshell.execDetached(["sh", "-c", "echo none > \"$XDG_RUNTIME_DIR/picked\""]);
        },
        until: () => {
          if (root.acted === null) {
            if (Plugins.get("picked")?.text !== "none") return false;
            root.docking(2);
            menu.hide();
            root.acted = menu.press("1") && !menu.open;
            return false;
          }
          return root.acted && Plugins.get("picked")?.text === "a-1" && root.undocking();
        }
      },
      {
        name: "on a calendar docking a list, the bar names the view's RET only while the body has the cursor, the list's once it does",
        until: () => {
          menu.hide();
          if (!root.entries) root.entries = Config.menu.entries;
          Config.menu.entries = [{ key: "c", desc: "Calendar", view: "calendar", layout: ["input", { level: "e" }, "body", "bar"], submenu: [{ key: "e", desc: "Events", list: "devices", limit: 2 }] }];
          menu.show();
          menu.dispatch("c");
          const returns = () => menu.bar.legend.filter(key => key.key === "Return").map(key => key.what).join();
          const body = returns() === Words.events;
          menu.dispatch("e");
          menu.dispatch("Down");
          const pinned = menu.focused === menu.modelOf("e") && returns() === Words.pick;
          if (!body || !pinned) console.info("# " + returns());
          return body && pinned && root.undocking();
        }
      },
      {
        name: "a docked list's + acts only with its cursor, then giving it the input for its new task, as n + does",
        start: () => {
          root.docking(2, [{ key: "n", desc: "Notes", list: "refusing", submenu: [{ key: "+", desc: "New task...", action: "add" }] }]);
          root.acted = !menu.dispatch("+") && menu.focused === menu.body && !menu.inputFocused;
          menu.dispatch("n");
          menu.dispatch("+");
        },
        until: () => {
          const pin = menu.modelOf("n");
          const moved = !!pin && menu.focused === pin && menu.inputFocused && menu.asking?.island === "n" && !menu.inputEmpty;
          if (moved) menu.stepBack();
          return root.acted && moved && root.undocking();
        }
      },
      {
        name: "/ from the body filters the docked list, which takes the cursor, as its filter is typed in the input",
        until: () => {
          const pin = root.docking(2);
          const filtering = menu.handleKey({ key: Qt.Key_Slash, modifiers: Qt.NoModifier, text: "/" }) && menu.focused === pin && pin.filtering && !menu.inputEmpty;
          menu.stepBack();
          return filtering && !pin.filtering && root.undocking();
        }
      },
      {
        name: "? lists the keys no row shows on every island: the docked list's / beside the body's arrows, and the key of each docked level",
        until: () => {
          root.docking(2);
          const listed = menu.help.map(key => [].concat(key.key).join()).join(" ");
          return listed.includes("/") && menu.help.some(key => key.key === "t" && key.desc === "Tasks") && listed.includes("Up,Down,Left,Right") && root.undocking();
        }
      },
      {
        name: "Escape leaves a docked level's input for its island, its filter, then the docked level for the body, then closes; the keys moving stop a filter",
        until: () => {
          const pin = root.docking(2);
          menu.dispatch("t");
          const typing = menu.dispatch("Tab") && menu.inputFocused && menu.input.input.desc === "Add a task...";
          menu.stepBack();
          const island = !menu.inputFocused && menu.focused === pin;
          pin.startFilter();
          const filtering = pin.filtering;
          menu.stepBack();
          const filtered = filtering && !pin.filtering && menu.focused === pin;
          menu.stepBack();
          const body = menu.focused === menu.body && menu.open;
          menu.stepBack();
          const closed = !menu.open;
          root.docking(2);
          menu.dispatch("t");
          pin.startFilter();
          menu.focusIsland("body");
          return typing && island && filtered && body && closed && !pin.filtering && root.undocking();
        }
      },
      {
        name: "the bar is the cursor island's: its actions and legend, then its level's slots, so a docked level's is its keys alone; Ctrl still reaches the body's bar, and a docked level's actions neither act from the body nor show on its ?",
        until: () => {
          const plugin = Plugins.get("devices");
          if (!plugin) return false;
          let flipped = 0;
          plugin.actions = { flip: { icon: () => "", available: () => true, run: () => flipped++ } };
          root.docking(1);
          const shown = () => Array.from(bar.parts[0].children).filter(child => child.item?.desc).map(child => child.item.desc).join();
          const legend = () => Array.from(bar.parts[0].children).find(child => child.keys)?.keys.map(key => [].concat(key.key).join("+")).join() ?? "";
          const slots = () => JSON.stringify(menu.bar.slots) + Array.from(bar.rows[1].children).filter(child => child.item).length;
          const listed = () => menu.help.some(key => key.key === "f" && key.desc === "Flip");
          const [bodyActions, bodySlots, bodyLegend, ctrl] = [shown(), slots(), legend(), menu.holds.Ctrl.length];
          const body = bodyActions === "" && bodyLegend === "?" && !listed() && !menu.dispatch("f") && flipped === 0 && menu.focused === menu.body && slots().endsWith("3");
          menu.dispatch("t");
          const pinned = shown() === "Flip" && legend().split(",").includes("/") && legend().split(",").filter(key => key === "?").length === 1 && !listed()
            && menu.bar.items.length === 0 && slots().endsWith("0") && menu.holds.Ctrl.length === ctrl && menu.dispatch("Ctrl+Down") && menu.open && menu.focused.island === "t" && !menu.bar.empty;
          const pinnedLegend = legend();
          menu.stepBack();
          const back = shown() === "" && legend() === bodyLegend && slots() === bodySlots;
          if (!body || !pinned || !back) console.info("# " + [bodyActions, bodyLegend, listed(), flipped, pinnedLegend, shown()].join(" | "));
          plugin.actions = {};
          return body && pinned && back && root.undocking();
        }
      },
      {
        name: "the bar is empty only while no island the cursor may be on has anything for it, so the cursor moving never adds or removes it",
        until: () => {
          const was = [Config.menu.bar.left, Config.menu.bar.center, Config.menu.bar.right];
          Config.menu.bar.left = Config.menu.bar.center = Config.menu.bar.right = [];
          Config.menu.keysHint = false;
          root.docking(2);
          const onBody = !menu.bar.empty;
          menu.dispatch("t");
          const onPin = !menu.bar.empty;
          Config.menu.bar.left = was[0];
          Config.menu.bar.center = was[1];
          Config.menu.bar.right = was[2];
          Config.menu.keysHint = true;
          return onBody && onPin && root.undocking();
        }
      },
      {
        name: "under [ body {t} bar ] ↓ past the docked level's last row enters its bar, its keys alone, and Escape gives the cursor back to the docked level, then to the body",
        until: () => {
          root.docking(2);
          menu.hide();
          Config.menu.layout = ["body", { level: "t" }, "bar"];
          menu.show();
          const pin = menu.modelOf("t");
          menu.dispatch("t");
          const entered = menu.dispatch("Down") && menu.dispatch("Down") && menu.dispatch("Down") && menu.cursorOnBar && menu.focused === pin
            && menu.bar.items.length === 0 && menu.bar.cursorItem?.desc === "Flip" && menu.bar.cursorItem.enabled === false && !pin.rows.some(row => row.current);
          menu.stepBack();
          const toPin = !menu.cursorOnBar && menu.focused === pin;
          menu.stepBack();
          const toBody = menu.focused === menu.body;
          if (!entered || !toPin || !toBody) console.info("# " + [entered, toPin, toBody, (menu.bar.stops ?? []).map(stop => stop.id)].join(" | "));
          return entered && toPin && toBody && root.undocking();
        }
      },
      {
        name: "an island with nothing shows empty while one farther from the edge shows: a docked level stays put over an empty input as the keys move, and a filter fills the input",
        until: () => {
          root.docking(2);
          const shown = () => Places.shown(menu.layout.map(island => island === "input" ? menu.inputEmpty : island === "bar" ? menu.bar.empty : false));
          // Each island as tall whichever has the keys, so only which show moves the docked level.
          const pinY = () => Places.of([30, 60, 200, 40], shown(), menu.layout.indexOf("body"), 1000, 35, 4)[menu.layout.indexOf("t")].y;
          menu.hide();
          Config.menu.layout = [{ level: "t" }, "input", "body", "bar"];
          menu.show();
          const under = pinY();
          const empty = menu.inputEmpty;
          menu.dispatch("t");
          const held = empty && !menu.inputEmpty && pinY() === under;
          menu.push(root.bareLevel);
          const bare = menu.inputEmpty;
          menu.body.startFilter();
          const filtering = menu.body.filtering && !menu.inputEmpty;
          return held && bare && filtering && root.undocking();
        }
      },
      {
        name: "a right click on a docked level's row gives the docked level the keys, so stepping back from the item's menu returns to it",
        until: () => {
          const pin = root.docking(2);
          pinRow.level = pin;
          pinRow.item = { key: "1", desc: "A", actions: [{ key: "d", desc: "Delete", select: () => {} }] };
          pinRow.secondaryActivated();
          const opened = menu.level?.kind === "actions" && menu.focused === menu.body;
          menu.stepBack();
          const back = menu.levels.length === 0 && menu.focused === pin;
          pinRow.level = menu.body;
          return opened && back && root.undocking();
        }
      },
      {
        name: "a docked list setting no limit shows nine items, its legend offering / with the range its limit shows",
        start: () => root.docking(1, [{ key: "m", desc: "Many", list: "many" }]),
        until: () => {
          const pin = menu.modelOf("m");
          return pin?.rows.length === 9 && pin.legend.map(key => key.key + " " + key.what)[0] === "/ 1-9 of 10000" && !pin.legend.some(key => key.key === "0")
            && menu.modelOf("t").legend.map(key => key.key + " " + key.what).join().startsWith("/ 1 of 2") && root.undocking();
        }
      },
      {
        name: "a docked list past its limit shows its thumb beside rows as wide as its island, no hint among them; within it, nothing moves",
        start: () => {
          root.acted = null;
          root.docking(2, [{ key: "k", desc: "Keyed", list: "keyed", limit: 3 }]);
        },
        until: () => {
          const plugin = Plugins.get("keyed"), pin = menu.modelOf("k");
          if (!plugin || !pin) return false;
          const items = length => Array.from({ length }, (_, i) => ({ id: "i" + i, desc: "Item " + i, icon: Glyphs.search, detail: (i + 1) * 7 + " Dec" }));
          if (!root.acted) {
            root.acted = { was: plugin.items };
            plugin.items = items(5);
            pinView.level = pin;
            return false;
          }
          const rows = root.findAll(pinView, child => child instanceof MenuRow && child.visible);
          const plain = rows.length === 3 && rows.every(row => row.width === pinView.width) && pinView.implicitHeight === 3 * Metrics.row
            && !root.findIn(pinView, child => child instanceof KeyLegend && child.visible);
          if (!root.acted.five) {
            if (!plain || pin.shownFraction !== 3 / 5) return false;
            root.acted.five = true;
            plugin.items = items(3);
            return false;
          }
          if (!plain || pin.shownFraction !== 1) return false;
          plugin.items = root.acted.was;
          pinView.level = menu.body;
          root.acted = null;
          return root.undocking();
        }
      },
      {
        name: "a docked list filters on ten rows, or as many as it has, the tenth on 0, paging by ten; at rest again it holds its limit",
        start: () => root.docking(2, [{ key: "k", desc: "Keyed", list: "keyed", limit: 3 }]),
        until: () => {
          const plugin = Plugins.get("keyed"), pin = menu.modelOf("k");
          if (!plugin || !pin) return false;
          const was = plugin.items;
          const filtered = length => {
            plugin.items = Array.from({ length }, (_, i) => ({ id: "i" + i, desc: "Item " + i }));
            pin.startFilter();
            const seen = [pin.filterSlots, pin.rows.length, pin.filter.range.map(key => key.key + " " + key.what).join()];
            pin.stopFilter();
            return seen.join();
          };
          const few = filtered(5), many = filtered(14);
          menu.focusIsland("k");
          pin.startFilter();
          const zero = menu.bindings.find(binding => binding.key === "0")?.item?.id === "i9" && pin.rows[9].key === "0";
          menu.dispatch("Page_Down");
          const paged = pin.filter.range.map(key => key.key + " " + key.what).join() === "Page_Up 11-14 of 14" && pin.filterSlots === 10;
          pin.stopFilter();
          const rest = pin.rows.length === 3;
          plugin.items = was;
          if (many !== "10,10,Page_Down 1-10 of 14" || few !== "5,5," || !zero || !paged || !rest) console.info("# " + [many, few, zero, paged, rest].join(" | "));
          return many === "10,10,Page_Down 1-10 of 14" && few === "5,5," && zero && paged && rest && root.undocking();
        }
      },
      {
        name: "a docked list's thumb stays a line long, from the top, however long the list",
        start: () => {
          root.acted = null;
          root.docking(2, [{ key: "k", desc: "Keyed", list: "keyed", limit: 3 }]);
        },
        until: () => {
          const plugin = Plugins.get("keyed"), pin = menu.modelOf("k");
          if (!plugin || !pin) return false;
          if (!root.acted) {
            root.acted = { was: plugin.items };
            plugin.items = Array.from({ length: 200 }, (_, i) => ({ id: "i" + i, desc: "Item " + i }));
            pinView.level = pin;
            return false;
          }
          const thumb = root.findIn(pinView, child => child instanceof ScrollHint);
          const seen = thumb?.visible && thumb.y === 0 && thumb.height === Metrics.line && thumb.height < pinView.implicitHeight;
          plugin.items = root.acted.was;
          pinView.level = menu.body;
          root.acted = null;
          return seen && root.undocking();
        }
      },
      {
        name: "past a docked level's limit 0 opens nothing, / being its one way to the rest",
        until: () => {
          const pin = root.docking(1);
          menu.dispatch("t");
          const limited = pin.rows.length === 1 && !pin.legend.some(key => key.key === "0");
          return limited && !menu.dispatch("0") && menu.levels.length === 0 && menu.focused === pin && root.undocking();
        }
      },
      {
        name: "while a docked level shows, the level island with the cursor is outlined only if a docked level: none at rest, the docked level after its key, none on the input or a level opened from it",
        until: () => {
          const pin = root.docking(2);
          const rest = menu.focused === menu.body && menu.outlined === null;
          menu.dispatch("t");
          const pinned = menu.outlined === pin;
          menu.dispatch("Tab");
          const typing = menu.inputFocused && menu.outlined === null;
          menu.dispatch("Escape");
          const opened = menu.dispatch("a") && menu.level?.entry?.desc === "Audio" && menu.outlined === null;
          menu.stepBack();
          const back = menu.outlined === pin;
          root.undocking();
          menu.show();
          const unpinned = menu.outlined === null;
          menu.hide();
          return rest && pinned && typing && opened && back && unpinned;
        }
      },
      {
        name: "toggleEntry on a docked entry gives its island the keys, and hides the menu once it has them",
        until: () => {
          const pin = root.docking(2);
          menu.hide();
          menu.toggleEntry("t");
          const focused = menu.open && menu.focused === pin && menu.levels.length === 0;
          menu.toggleEntry("t");
          return focused && !menu.open && root.undocking();
        }
      },
      {
        name: "a docked Wi-Fi list scans while the menu shows, and a docked level leaving the layout gives the keys back to the body",
        until: () => {
          root.docking(2, [{ key: "w", desc: "Wi-Fi", list: "wifi" }]);
          const scanning = Lists.scanning;
          menu.dispatch("t");
          Config.menu.layout = ["input", "body", "bar"];
          return scanning && menu.focused === menu.body && root.undocking() && !Lists.scanning;
        }
      },
      {
        name: "an entry without a layout opens in the body, the docked levels stepping aside until Escape brings them back as they were; one with a layout replaces the islands until Escape, which restores them and the island with the keys",
        until: () => {
          const tasks = root.routing();
          const aside = menu.dispatch("a") && menu.level?.entry?.desc === "Audio" && menu.layout.join() === "input,body,bar" && menu.dockedLevels.length === 0 && !menu.modelOf("t");
          menu.stepBack();
          const kept = menu.layout.join() === "input,t,body,bar" && menu.modelOf("t") === tasks && menu.focused === menu.body;
          menu.dispatch("t");
          const replaced = menu.dispatch("o") && JSON.stringify(menu.layout) === "[\"input\",\"e\",\"body\",\"bar\"]" && !menu.modelOf("t") && menu.focused === menu.body;
          menu.stepBack();
          const restored = menu.levels.length === 0 && menu.layout.includes("t") && menu.focused === menu.modelOf("t");
          menu.stepBack();
          menu.dispatch("c");
          menu.stepBack();
          const body = menu.layout.includes("t") && menu.focused === menu.body;
          return aside && kept && replaced && restored && body && root.undocking();
        }
      },
      {
        name: "height = 5 holds a level of two rows at least five rows tall, menu.height a level setting none, a view fitting",
        until: () => {
          menu.hide();
          const rows = [{ key: "f", desc: "F", cmd: "true" }, { key: "g", desc: "G", cmd: "true" }];
          const held = height => {
            menu.levels = [{ kind: "entry", entry: { submenu: rows, height } }];
            return menu.body.minRows;
          };
          const least = held(5) === 5;
          const fits = held(undefined) === 0;
          Config.menu.height = 4;
          const inherited = held(undefined) === 4;
          menu.levels = [root.calendarLevel];
          const view = menu.body.minRows === 0;
          Config.menu.height = null;
          menu.levels = [];
          return least && fits && inherited && view;
        }
      },
      {
        name: "a menu's numbered rows and letters at height 4 are as tall as its body draws them, and two rows more add two rows",
        start: () => {
          menu.hide();
          const rows = ["1", "2", "a", "b"].map(key => ({ key, desc: key, icon: Glyphs.search, cmd: "true" }));
          menu.levels = [{ kind: "entry", entry: { submenu: rows, columns: 1, height: 4 } }];
        },
        until: () => {
          if (bodyView.implicitHeight !== menu.body.minHeight) return false;
          menu.levels = [{ kind: "entry", entry: { submenu: menu.level.entry.submenu, columns: 1, height: 6 } }];
          const more = menu.body.minHeight === bodyView.implicitHeight + 2 * Metrics.row;
          menu.levels = [];
          return more;
        }
      },
      {
        name: "a level's height counts rows as tall as a filled row draws, at the font as it changes",
        start: () => {
          root.acted = Metrics.row === filledRow.implicitHeight;
          Config.theme.fontSize = 14;
        },
        until: () => {
          const followed = Metrics.row === filledRow.implicitHeight && Metrics.row > 34;
          if (followed) Config.theme.fontSize = 11;
          return root.acted && followed;
        }
      },
      {
        name: "a level whose layout is no list opens in the body of the layout showing",
        until: () => {
          menu.hide();
          menu.levels = [{ kind: "entry", entry: { submenu: [], layout: {} } }];
          const body = menu.home === null && menu.layout.join() === "input,body,bar";
          menu.levels = [];
          return body;
        }
      },
      {
        name: "a docked level in an entry's layout shows on that level only, leaving its rows, taking the keys on its key there and showing its input; a level under it shows none, and Escape brings it back",
        until: () => {
          root.routing();
          menu.dispatch("c");
          const events = menu.modelOf("e");
          const left = menu.layout.join() === "input,e,body,bar" && !menu.body.items.some(item => item.key === "e") && events?.rows.length === 2;
          const focused = menu.dispatch("e") && menu.focused === events && menu.input.input?.desc === "Add an event..." && menu.input.draftKey === "[\"c\",\"e\"]";
          menu.stepBack();
          menu.dispatch("d");
          const under = !menu.dispatch("e") && menu.focused === menu.body && menu.layout.join() === "input,body,bar" && !menu.modelOf("e");
          menu.stepBack();
          const back = menu.level?.entry?.desc === "Calendar" && menu.modelOf("e") === events && menu.focused === menu.body;
          menu.toggleEntry("t");
          const toggled = menu.open && menu.levels.length === 0 && menu.focused === menu.modelOf("t");
          return left && focused && under && back && toggled && root.undocking();
        }
      },
      {
        name: "reopened from the input of a docked level, the menu rests on the body, its height before a held key its own",
        start: () => {
          const tasks = root.docking(2);
          menu.focusIsland(tasks.island);
          menu.focusOn("input");
          bodyView.restHeight = 999;
          menu.hide();
          menu.show();
        },
        until: () => {
          const rests = menu.focused === menu.body && !menu.inputFocused && !menu.cursorOnBar && bodyView.restHeight === bodyView.implicitHeight;
          if (rests) root.undocking();
          return rests;
        }
      },
      {
        name: "the calendars action opens its choices beside the month, which stays on its day, its keys yielding; a digit hides a calendar's events at once and stays, and Escape gives the month the cursor back",
        until: () => {
          if (Calendar.calendars.length === 0) return false;
          menu.hide();
          if (!root.entries) root.entries = Config.menu.entries;
          Config.menu.entries = [{ key: "c", desc: "Calendar", view: "calendar", submenu: [{ key: "l", desc: "Calendars...", action: "calendars" }] }];
          const day = new Date(2099, 0, 1);
          menu.press("c");
          const month = menu.body.viewModel;
          month.select(day);
          menu.dispatch("l");
          const over = menu.layout.join() === "input,choices,body,bar" && menu.actedOn === "body" && root.besideX(2560) > 0 && menu.body.viewModel === month && menu.focused === menu.choices
            && menu.choices.bodyActions.map(row => row.key + " " + row.desc + " " + row.dot).join() === "1 far #33b679" && menu.dispatch("Right") && !menu.dispatch("t")
            && Clock.dayKey(month.selected) === "2099-01-01";
          menu.dispatch("1");
          const hidden = Calendar.eventsOn(day).length === 0 && menu.choosing && menu.choices.bodyActions[0].icon === Glyphs.checkbox
            && menu.body.items.find(item => item.key === "l")?.detail === "0/1";
          menu.dispatch("1");
          menu.dispatch("Escape");
          const closed = !menu.choosing && menu.layout.join() === "input,body,bar" && menu.focused === menu.body && Calendar.eventsOn(day).length === 1
            && Clock.dayKey(month.selected) === "2099-01-01";
          if (!over || !hidden || !closed) console.info("# " + [over, hidden, closed, menu.layout.join(), Clock.dayKey(month.selected)].join(" | "));
          root.undocking();
          return over && hidden && closed;
        }
      },
      {
        name: "on a narrow menu, an action's choices leave a label of twelve characters whole past its key, checkbox and dot, the dot close to both, the level beneath wide enough",
        start: () => {
          root.acted = Config.menu.width;
          menu.hide();
          Config.menu.width = 60;
          menu.show();
          menu.push({ kind: "entry", entry: { submenu: [] }, width: 600 });
          menu.openChoices({ desc: "Pick..." }, { icon: () => "", available: () => true, multiple: true, choose: () => {},
            choices: () => [{ id: "a", desc: "Twelve chars", dot: "#33b679", active: true }] }, menu.body);
          pinView.level = menu.choices;
          pinView.width = menu.choices.width - 2 * Config.theme.padding;
          root.ran = "";
        },
        until: () => {
          const row = root.findAll(pinView, child => child instanceof MenuRow && child.visible && child.item.desc === "Twelve chars")[0];
          // A few polls on, once the row is laid out at its width.
          root.ran += ".";
          if (!row || row.width === 0 || root.ran.length < 4) return false;
          // The dot a row's spacing from its checkbox and its label, in no wider column.
          const dot = root.findAll(row, child => child instanceof Swatch && child.visible)[0];
          const icon = root.findAll(row, child => child instanceof Icon && child.visible)[0];
          const label = root.findAll(row, child => child instanceof Label && child.visible && child.text === "Twelve chars")[0];
          const gap = Config.theme.spacing;
          const hugs = !!dot && !!icon && !!label && Math.abs(dot.x - icon.x - icon.width - gap) < 1 && Math.abs(label.x - dot.x - dot.width - gap) < 1;
          const whole = menu.choosing && menu.choices.width < 600 && !row.cut && hugs;
          if (!whole) console.info("# " + [menu.choices.width, pinView.width, row.implicitWidth, hugs].join(" | "));
          pinView.level = menu.body;
          pinView.width = 300;
          menu.hide();
          Config.menu.width = root.acted;
          root.acted = null;
          return whole;
        }
      },
      {
        name: "an action's choices fit their longest label whole, bold and checked as the one in use, short of a third of the menu",
        start: () => {
          root.acted = Config.menu.width;
          menu.hide();
          Config.menu.width = 1800;
          menu.show();
          menu.openChoices({ desc: "Pick..." }, { icon: () => "", available: () => true, choose: () => {},
            choices: () => [{ id: "a", desc: "A label of thirty characters..", icon: Glyphs.search, active: true }, { id: "b", desc: "Short", icon: Glyphs.search }] }, menu.body);
          pinView.level = menu.choices;
          pinView.width = menu.choices.width - 2 * Config.theme.padding;
          root.ran = "";
        },
        until: () => {
          const row = root.findAll(pinView, child => child instanceof MenuRow && child.visible && child.item.id === "a")[0];
          root.ran += ".";
          if (!row || row.width === 0 || root.ran.length < 4) return false;
          const whole = menu.choosing && menu.choices.width > 30 * Metrics.cell && menu.choices.width < 600 && !row.cut;
          if (!whole) console.info("# " + [menu.choices.width, pinView.width, row.implicitWidth].join(" | "));
          pinView.level = menu.body;
          pinView.width = 300;
          menu.hide();
          Config.menu.width = root.acted;
          root.acted = null;
          return whole;
        }
      },
      {
        name: "a view beneath an action's choices takes no pointer, so a click or the wheel reaches nothing on it; with them closed it does",
        until: () => {
          menu.hide();
          if (!root.entries) root.entries = Config.menu.entries;
          Config.menu.entries = [{ key: "c", desc: "Calendar", view: "calendar", submenu: [{ key: "l", desc: "Calendars...", action: "calendars" }] }];
          menu.show();
          menu.dispatch("c");
          const loader = root.findIn(bodyView, child => child instanceof Loader && child.item !== null);
          // childAt ignores z, which the pointer follows.
          const covered = () => Array.from(loader?.children ?? []).some(child => child instanceof MouseArea && child.visible && child.z > loader.item.z
            && child.width === loader.width && child.height === loader.height && loader.height > 0);
          const open = !!loader && !covered();
          const opened = menu.dispatch("l") && menu.choosing && covered();
          menu.dispatch("Escape");
          const closed = !menu.choosing && !covered();
          if (!open || !opened || !closed) console.info("# " + [open, opened, closed].join(" | "));
          root.undocking();
          return open && opened && closed;
        }
      },
      {
        name: "an action's choices leave the view beneath as it was: ESC from them keeps the event in focus and its details open",
        until: () => {
          if (Calendar.calendars.length === 0) return false;
          menu.hide();
          if (!root.entries) root.entries = Config.menu.entries;
          Config.menu.entries = [{ key: "c", desc: "Calendar", view: "calendar", submenu: [{ key: "l", desc: "Calendars...", action: "calendars" }] }];
          menu.show();
          menu.dispatch("c");
          const month = menu.body.viewModel;
          month.select(new Date(2099, 0, 1));
          menu.dispatch("Return");
          menu.dispatch("Return");
          const focused = month.focused;
          const before = focused !== "" && month.details;
          menu.dispatch("l");
          menu.dispatch("Escape");
          const kept = !menu.choosing && month.focused === focused && month.details;
          if (!before || !kept) console.info("# " + [before, kept, focused, month.focused, month.details].join(" | "));
          root.undocking();
          return before && kept;
        }
      }
    ]
  }
}
