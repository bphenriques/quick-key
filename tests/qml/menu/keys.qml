import QtQuick
import Quickshell
import qs
import qs.builtins
import qs.services
import qs.ui
import qs.widgets.menu

Fixture {
  id: root

  property int orderStep: 0
  property bool pressed: false

  readonly property var startFilter: () => menu.body.startFilter()
  readonly property var cursorDown: () => menu.dispatch("Down")
  readonly property var cursorCapital: () => menu.dispatch("Down") && menu.dispatch("Right")

  // By precedence: the level it opens on, what is done first, the key, and what it runs.
  readonly property var keyed: [
    ["? lists the keys", keyedLevel, null, "?", "help"],
    ["while the help shows, a row's letter only closes it", keyedLevel, () => menu.hold("Help"), "f", "help closed"],
    ["while the help shows, ? closes it too", keyedLevel, () => menu.hold("Help"), "?", "help closed"],
    ["Escape goes back a level", keyedLevel, null, "Escape", "back"],
    ["Escape on an empty input gives the keys to the body, staying on the level", keyedLevel, () => menu.focusOn("input"), "Escape", "body"],
    ["a view takes its keys before the level's rows", calendarLevel, null, "Right", "view"],
    ["Tab moves to the input", keyedLevel, null, "Tab", "input"],
    ["Tab with no input does nothing", bareLevel, null, "Tab", "nothing"],
    ["a row's letter runs it", keyedLevel, null, "f", "row"],
    ["a digit runs its listed item", keyedLevel, null, "1", "item"],
    ["a digit past the list does nothing", keyedLevel, null, "5", "nothing"],
    ["/ filters the list", keyedLevel, null, "/", "filter"],
    ["/ runs a row bound to it rather than filter", slashLevel, null, "/", "row"],
    ["Alt and a digit open its item's own menu", keyedLevel, null, "Alt+1", "item menu"],
    ["Ctrl and a letter run the bar's entry", keyedLevel, null, "Ctrl+x", "bar"],
    ["Ctrl and a letter the body binds run the body's row", keyedLevel, null, "Ctrl+y", "row"],
    ["Ctrl and a digit run the bar list's item", keyedLevel, null, "Ctrl+1", "item"],
    ["Ctrl, Alt and a digit open the bar item's own menu", keyedLevel, null, "Ctrl+Alt+1", "item menu"],
    ["a bar letter without Ctrl does nothing", keyedLevel, null, "x", "nothing"],
    ["while filtering, a digit runs the row shown", keyedLevel, startFilter, "1", "item"],
    ["while filtering, Alt and a digit open its item's own menu", keyedLevel, startFilter, "Alt+1", "item menu"],
    ["while filtering, a letter is left to the text", keyedLevel, startFilter, "f", "nothing"],
    ["↓ moves a cursor onto the list where no row binds it", keyedLevel, null, "Down", "cursor 1"],
    ["Return runs the cursor's item", keyedLevel, cursorDown, "Return", "item"],
    ["Alt+Return opens the cursor's item's own menu", keyedLevel, cursorDown, "Alt+Return", "item menu"],
    ["a level binding ↓ runs its row rather than move the cursor", downLevel, null, "Down", "row"],
    ["Escape with a cursor goes back at once", keyedLevel, cursorDown, "Escape", "back"],
    ["→ on a list level moves nothing", keyedLevel, null, "Right", "nothing"],
    ["↓ moves a cursor onto a grid's first row", gridLevel, null, "Down", "cursor f"],
    ["→ moves the grid's cursor by one", gridLevel, cursorDown, "Right", "cursor R"],
    ["↓ moves the grid's cursor by its columns", gridLevel, cursorDown, "Down", "cursor g"],
    ["Return runs the grid's row as its letter would", gridLevel, cursorDown, "Return", "row"],
    ["Return runs a capital's row too, the cursor being the deliberate step", gridLevel, cursorCapital, "Return", "capital"]
  ]

  // Told by what changed; the keyed item closes the menu, which is how a run of it shows.
  function outcome(handled, was) {
    if (ran) return ran;
    if (!menu.open) return "item";
    if (menu.level?.kind === "actions" && menu.levels.length > was.depth) return "item menu";
    if (menu.held !== was.held) return menu.held === "Help" ? "help" : "help closed";
    if (menu.body.viewModel && menu.body.viewModel.selected.getTime() !== was.day) return "view";
    if (menu.body.filtering !== was.filtering) return "filter";
    if (menu.levels.length < was.depth) return "back";
    if (menu.inputFocused) return "input";
    if (was.input) return "body";
    if (menu.body.cursor.current !== was.cursor) return "cursor " + (menu.body.cursorItem?.key ?? "none");
    return handled ? "taken" : "nothing";
  }

  // Through the key map, as typing does.
  function pressOn(level, before, name) {
    menu.hide();
    menu.show();
    menu.push(level);
    if (before) before();
    ran = "";
    const was = { held: menu.held, day: menu.body.viewModel?.selected.getTime(), filtering: menu.body.filtering, depth: menu.levels.length, input: menu.inputFocused, cursor: menu.body.cursor.current };
    const did = outcome(menu.dispatch(name), was);
    menu.hide();
    return did;
  }

  tests: Suite {
    id: suite
    cases: [
      {
        name: "keys show Emacs-style",
        until: () => MenuKeys.label(["Ctrl+Left", "Ctrl+Right"], true) === "C-←→" && MenuKeys.label("Return") === "RET" && MenuKeys.label("Alt+k") === "M-k"
      },
      {
        name: "keys are named as entries declare them: Shift only picks the capital, a modifier alone has no name",
        until: () => JSON.stringify([
          { key: Qt.Key_A, modifiers: Qt.ShiftModifier, text: "A" },
          { key: Qt.Key_Left, modifiers: Qt.ControlModifier, text: "" },
          { key: Qt.Key_C, modifiers: Qt.ControlModifier | Qt.AltModifier, text: "\u0003" },
          { key: Qt.Key_Question, modifiers: Qt.ShiftModifier, text: "?" },
          { key: Qt.Key_Question, modifiers: Qt.ControlModifier | Qt.ShiftModifier, text: "\u001f" },
          { key: Qt.Key_Shift, modifiers: Qt.ShiftModifier, text: "" },
          { key: Qt.Key_Return, modifiers: Qt.ShiftModifier, text: "\r" },
          { key: Qt.Key_Enter, modifiers: Qt.NoModifier, text: "\r" }
        ].map(event => MenuKeys.name(event))) === '["A","Ctrl+Left","Ctrl+Alt+c","?","Ctrl+?","","Return","Return"]'
      },
      {
        name: "/ filters the level's list in place, its rows held, and a digit runs its row as at rest",
        start: () => {
          menu.push({ kind: "entry", title: "Devices", entry: { list: "devices" } });
          menu.dispatch("/");
        },
        until: () => {
          if (!root.pressed && menu.body.filtering && menu.body.filterSlots === 2 && menu.body.rows.length === 2) root.pressed = menu.dispatch("2");
          return root.pressed && Plugins.get("picked")?.text === "b-2";
        }
      },
      {
        name: "a bar entry with a list and a key is one item, opening its level on Ctrl and its key; one without a key shows each item",
        start: () => {
          root.acted = null;
          menu.hide();
          menu.push({ kind: "entry", entry: { submenu: [], bar: { left: [{ key: "b", desc: "Fruits", status: "clicked", list: "devices", submenu: [{ key: "p", desc: "Peel", cmd: "true" }] }],
            right: [{ desc: "Devices", list: "devices" }] } } });
        },
        until: () => {
          if (root.acted === null) {
            if (Lists.items("devices").length !== 2) return false;
            root.acted = JSON.stringify([menu.bar.slots.left.map(item => [item.key, item.desc, item.status]), menu.bar.slots.right.map(item => item.desc)]);
            menu.handleKey({ key: Qt.Key_B, modifiers: Qt.ControlModifier, text: "" });
          }
          const opened = root.acted === '[[["b","Fruits","clicked"]],["a-1","b-2"]]' && menu.level?.entry?.desc === "Fruits" && menu.body.rows.length === 2;
          // Cleared for the cases after, which wait on it being null.
          if (opened) root.acted = null;
          return opened;
        }
      },
      {
        name: "Ctrl reaches the bar: its entry by its key",
        start: () => {
          menu.hide();
          menu.handleKey({ key: Qt.Key_X, modifiers: Qt.ControlModifier, text: "" });
        },
        until: () => Plugins.get("picked")?.text === "bar"
      },
      {
        name: "a digit with Ctrl picks from the bar's list",
        start: () => menu.handleKey({ key: Qt.Key_1, modifiers: Qt.ControlModifier, text: "" }),
        until: () => Plugins.get("picked")?.text === "a-1"
      },
      {
        name: "past its limit, a bar's list shows the whole list on 0, on a level of its own filtering from the start",
        start: () => menu.handleKey({ key: Qt.Key_0, modifiers: Qt.ControlModifier, text: "" }),
        until: () => {
          if (root.pressed && menu.level?.picking && menu.body.filtering && menu.body.filterSlots === 9 && menu.body.rows.length === 2) root.pressed = !menu.dispatch("2");
          return !root.pressed && Plugins.get("picked")?.text === "b-2";
        }
      },
      {
        name: "Escape on an empty filter gives the level back at rest; a level opened to pick goes back to the input it came from, focused, or to the panel it opened over",
        until: () => {
          menu.hide();
          menu.show();
          menu.push({ kind: "entry", entry: { list: "devices" } });
          menu.body.startFilter();
          const filtered = menu.body.filtering;
          menu.stepBack();
          const rest = !menu.body.filtering && menu.levels.length === 1;
          menu.focusOn("input");
          menu.pickList("devices");
          const picking = menu.levels.length === 2 && menu.body.filtering && !menu.inputFocused;
          menu.stepBack();
          const refocused = menu.levels.length === 1 && menu.inputFocused;
          menu.hide();
          // The suite stands in for a plugin's panel the picker opens over.
          Panels.open(root);
          Picker.pick("devices");
          const fromPanel = menu.open && menu.levels.length === 1 && menu.body.filtering;
          menu.stepBack();
          const shownAgain = !menu.open && Panels.top === root;
          Panels.close();
          return filtered && rest && picking && refocused && fromPanel && shownAgain;
        }
      },
      {
        name: "Escape goes back a level and closes at the top, or at a level opened on its own; Backspace never goes back",
        until: () => {
          const escape = { key: Qt.Key_Escape, modifiers: Qt.NoModifier, text: "\u001b" };
          menu.hide();
          menu.show();
          menu.handleKey({ key: Qt.Key_A, modifiers: Qt.NoModifier, text: "a" });
          const backspace = !menu.handleKey({ key: Qt.Key_Backspace, modifiers: Qt.NoModifier, text: "\b" }) && menu.levels.length === 1;
          menu.handleKey(escape);
          const up = menu.open && menu.levels.length === 0;
          menu.handleKey(escape);
          const closed = !menu.open;
          menu.press("a");
          menu.handleKey(escape);
          const direct = !menu.open;
          menu.hide();
          return backspace && up && closed && direct;
        }
      },
      {
        name: "a list level's own entries sit on its bar and a menu's are its rows; / filters a list unless its level binds it, the legend saying so while it holds more than nine",
        until: () => {
          if (Plugins.get("many")?.items.length !== 10000) return false;
          menu.hide();
          menu.show();
          const top = menu.body.bodyActions.length > 0 && menu.body.barActions.length === 0 && !menu.body.slashFilters;
          menu.push({ kind: "entry", entry: { list: "many", submenu: [{ key: "m", desc: "Mute", cmd: "true" }] } });
          const content = menu.body.content && menu.body.barActions.length === 1 && menu.body.bodyActions.length === 0 && !menu.bar.empty;
          const legend = menu.body.legend.map(key => MenuKeys.label(key.key) + " " + key.what).join() === "/ 1-9 of 10000,? keys";
          const listed = menu.help.some(key => key.key === "/");
          menu.handleKey({ key: Qt.Key_Slash, modifiers: Qt.NoModifier, text: "/" });
          const filtering = menu.body.filtering && menu.body.barActions.length === 0;
          menu.hide();
          menu.push({ kind: "entry", entry: { list: "many", submenu: [{ key: "/", desc: "Slash", cmd: "true" }] } });
          const bound = !menu.body.slashFilters && menu.body.legend.map(key => key.key).join() === "?";
          menu.push({ kind: "entry", entry: { submenu: [{ key: "m", desc: "Mute", cmd: "true" }] } });
          const bare = !menu.body.content && menu.body.legend.map(key => key.key).join() === "?";
          menu.hide();
          return top && content && legend && listed && filtering && bound && bare;
        }
      },
      {
        name: "on a layout without a bar a list level's own entries stay its rows, RET named on ? as their legend shows nowhere",
        until: () => {
          if (Plugins.get("many")?.items.length !== 10000) return false;
          menu.hide();
          Config.menu.layout = ["input", "body"];
          menu.push({ kind: "entry", entry: { list: "many", submenu: [{ key: "m", desc: "Mute", cmd: "true" }] } });
          const rows = menu.body.bodyActions.length === 1 && menu.body.barActions.length === 0;
          const named = menu.help.some(key => key.key === "Return" && key.desc === Words.helpRun);
          menu.hide();
          Config.menu.layout = ["input", "body", "bar"];
          return rows && named;
        }
      },
      {
        name: "an empty list offers no / to filter it, on ? or in the legend",
        until: () => {
          menu.hide();
          menu.push({ kind: "entry", entry: { list: "unexplained" } });
          const offered = menu.help.some(key => key.key === "/") || menu.body.legend.some(key => key.key === "/");
          menu.hide();
          return !offered && !menu.body.filtering;
        }
      },
      {
        name: "the wheel steps a pair on any keys, up as its second",
        until: () => {
          const plugin = Plugins.get("devices");
          if (!plugin) return false;
          const steps = [];
          plugin.actions = { step: { pair: true, icon: () => "", available: () => true, run: up => steps.push(up) } };
          menu.hide();
          menu.push({ kind: "entry", entry: { list: "devices", submenu: [{ key: ["Left", "Right"], desc: "Step", action: "step" }] } });
          menu.act(menu.body.actions[0], true);
          menu.act(menu.body.actions[0], false);
          menu.hide();
          plugin.actions = {};
          return JSON.stringify(steps) === "[true,false]";
        }
      },
      {
        name: "a list of 10000 opens and filters, printing how long each took",
        until: () => {
          if (Plugins.get("many")?.items.length !== 10000) return false;
          menu.hide();
          let start = Date.now();
          menu.pickList("many");
          const opened = menu.body.rows.length;
          const open = Date.now() - start;
          start = Date.now();
          menu.body.filter.search("item 99");
          const filtered = menu.body.rows.length;
          const filter = Date.now() - start;
          start = Date.now();
          for (let i = 0; i < 100; i++) menu.body.filter.move(1);
          const move = (Date.now() - start) / 100;
          console.info("# 10000 items: open " + open + " ms, filter " + filter + " ms, move " + move + " ms");
          return opened === 9 && filtered === 9;
        }
      },
      {
        name: "the filter keeps the rows whose label holds every word, case aside; a digit never types",
        start: () => menu.body.filter.search("99 ITEM"),
        until: () => menu.body.filter.found.length === 280 && menu.body.rows[0].desc === "Item 99" && menu.body.filter.range[0]?.what === "1-9 of 280" && menu.dispatch("5") && menu.body.filter.query === "99 ITEM"
      },
      {
        name: "nothing matching says so, in the rows' place",
        start: () => menu.body.filter.search("plumb"),
        until: () => menu.body.rows.length === 0 && menu.body.emptyText === "Nothing matches \"plumb\""
      },
      {
        name: "a / typed into an empty filter, as to start one, types nothing; past the first character it is typed",
        until: () => {
          const prompt = root.inputPrompt();
          menu.body.filter.search("");
          prompt.text = "/";
          const swallowed = prompt.focused && prompt.text === "" && menu.body.filter.query === "" && menu.body.emptyText === "";
          prompt.text = "a/";
          const typed = prompt.text === "a/" && menu.body.filter.query === "a/";
          prompt.text = "";
          if (!(swallowed && typed)) console.info("# " + [swallowed, typed, prompt.text, menu.body.filter.query].join(" | "));
          return swallowed && typed;
        }
      },
      {
        name: "while filtering, the digits label the page of rows holding the cursor, its row lit",
        start: () => {
          menu.body.filter.search("");
          menu.body.filter.move(10);
        },
        until: () => menu.body.filter.index === 10 && menu.body.filter.first === 9 && menu.body.rows[0].desc === "Item 9" && menu.body.rows[1].key === "2" && menu.body.rows[1].desc === "Item 10" && menu.body.rows[1].current
      },
      {
        name: "while filtering, PgDn shows the next page of rows, the cursor on its first, and PgUp the one before; the range follows",
        until: () => {
          // Items 999 to 8999 by thousands, then 9990-9999: nineteen, so the last page is one row.
          menu.body.filter.search("item 999");
          const range = () => menu.body.filter.range.map(hint => hint.key + " " + hint.what).join();
          const named = MenuKeys.name({ key: Qt.Key_PageDown, modifiers: Qt.NoModifier, text: "" }) === "Page_Down";
          const atFirst = range() === "Page_Down 1-9 of 19";
          const down = menu.dispatch("Page_Down") && menu.body.filter.index === 9 && menu.body.rows[0].desc === "Item 9990" && menu.body.rows[0].current;
          const second = range() === "Page_Down 10-18 of 19";
          const last = menu.dispatch("Page_Down") && menu.body.rows.length === 1 && menu.body.rows[0].current && range() === "Page_Up 19 of 19";
          const up = menu.dispatch("Page_Up") && menu.dispatch("Page_Up") && menu.body.filter.index === 0 && menu.body.rows.length === 9 && menu.body.rows[0].current;
          return named && atFirst && down && second && last && up;
        }
      },
      {
        name: "the cursor stays on its item as the list changes",
        start: () => {
          Quickshell.execDetached(["sh", "-c", `echo '{"items": [{"id": "a"}, {"id": "b"}, {"id": "c"}]}' > "$XDG_RUNTIME_DIR/ordered"`]);
          menu.hide();
          menu.pickList("ordered");
        },
        until: () => {
          if (root.orderStep === 0 && menu.body.filter.items.length === 3) {
            menu.body.filter.move(1);
            root.orderStep = 1;
            Quickshell.execDetached(["sh", "-c", `echo '{"items": [{"id": "z"}, {"id": "a"}, {"id": "b"}, {"id": "c"}]}' > "$XDG_RUNTIME_DIR/ordered"`]);
          }
          return root.orderStep === 1 && menu.body.filter.items.length === 4 && menu.body.filter.item?.id === "b" && menu.body.filter.index === 2;
        }
      },
      {
        name: "while filtering, an item's verb names Return, and Alt opens its own menu, whose keys run its plugin's actions and step back",
        start: () => {
          menu.hide();
          menu.pickList("acting");
        },
        until: () => {
          if (root.acted === null && menu.body.rows.length === 1) {
            const legend = menu.body.legend.map(key => MenuKeys.label(key.key) + " " + key.what).join(", ");
            const counted = menu.body.filter.range.length;
            menu.dispatch("Alt+1");
            const own = menu.level.kind === "actions" && menu.body.items[0].key === "d" && menu.bar.slots.left[0].desc === "A";
            menu.dispatch("d");
            root.acted = legend === "1 open, ↑ move, RET open, M-RET menu" && counted === 0 && own && menu.level.picking && menu.body.filtering;
          }
          return root.acted === true && Plugins.get("picked")?.text === "a d";
        }
      },
      {
        name: "at rest, Alt with an item's digit opens its own menu too",
        until: () => {
          menu.hide();
          menu.push({ kind: "entry", entry: { list: "acting" } });
          if (menu.body.rows.length !== 1) return false;
          menu.handleKey({ key: Qt.Key_1, modifiers: Qt.AltModifier, text: "" });
          const opened = menu.level.kind === "actions";
          menu.hide();
          return opened;
        }
      },
      {
        name: "at rest the arrows move a cursor from the item in use and stop at the last row shown, digits staying on their items; the legend names Return, ? the arrows",
        until: () => {
          const plugin = Plugins.get("keyed");
          if (!plugin) return false;
          const was = plugin.items;
          plugin.items = Array.from({ length: 12 }, (_, i) => ({ id: "i" + i, verb: "open", active: i === 2, actions: [{ key: "d" }] }));
          menu.hide();
          menu.show();
          menu.push(root.bareLevel);
          const listed = menu.help.some(key => key.desc === Words.helpMove);
          menu.dispatch("Down");
          const moved = menu.body.cursorItem?.id === "i3" && menu.body.rows[3].current && menu.body.legend.map(key => MenuKeys.label(key.key) + " " + key.what).join(", ") === "/ 1-9 of 12, ? keys, RET open, M-RET menu";
          for (let i = 0; i < 20; i++) menu.dispatch("Down");
          const stopped = menu.body.cursorItem?.key === "9" && menu.body.rows[0].id === "i0" && menu.body.rows[0].key === "1";
          menu.push(root.downLevel);
          const bound = !menu.help.some(key => key.desc === Words.helpMove);
          menu.hide();
          plugin.items = was;
          return listed && moved && stopped && bound;
        }
      },
      {
        name: "a key path never moves the cursor",
        until: () => {
          menu.hide();
          const ran = menu.press("t Down") || menu.press("Down");
          const none = !menu.body.cursorItem;
          menu.hide();
          return !ran && none;
        }
      },
      {
        name: "at the top the arrows move over the entries as laid out, ↓ past the last row onto the bar's first stop and ↑ back, Return opens one as its letter would, and Escape back keeps its row",
        until: () => {
          menu.hide();
          menu.show();
          const xOf = children => Array.from(children).find(child => child.item?.key === "x");
          const moved = menu.dispatch("Down") && menu.body.cursor.current === "a" && menu.dispatch("Right") && menu.body.cursor.current === "t";
          // Only the menu's bar shows the cursor, never a panel's strip of statuses.
          barItem.item = menu.bar.items.find(item => item.key === "x");
          const onBar = menu.dispatch("Down") && menu.cursorOnBar && menu.bar.cursorItem?.key === "x" && !menu.body.bodyActions[1].current
            && xOf(bar.parts[1].children)?.current && !barItem.current && menu.dispatch("Right") && menu.bar.cursorItem?.desc === "Volume" && menu.dispatch("Left");
          const up = menu.dispatch("Up") && !menu.cursorOnBar && menu.body.cursor.current === "t" && menu.body.bodyActions[1].current && !xOf(bar.parts[1].children)?.current
            && menu.dispatch("Left");
          if (!moved || !onBar || !up) console.info("# " + [moved, onBar, up, (menu.bar.stops ?? []).map(stop => stop.id)].join(" | "));
          const opened = menu.dispatch("Return") && menu.level?.entry?.desc === "Audio" && !menu.body.cursorItem;
          menu.stepBack();
          const kept = menu.level === null && menu.body.cursor.current === "a";
          menu.hide();
          return moved && onBar && up && opened && kept;
        }
      },
      {
        name: "at the top Return opens a capital's level as its letter would",
        until: () => {
          menu.hide();
          if (!root.entries) root.entries = Config.menu.entries;
          Config.menu.entries = [{ key: "a", desc: "Audio", submenu: [] }, { key: "A", desc: "Audio input", submenu: [] }];
          menu.show();
          const opened = menu.dispatch("Down") && menu.dispatch("Right") && menu.body.cursor.current === "A" && menu.dispatch("Return") && menu.level?.entry?.desc === "Audio input";
          menu.hide();
          Config.menu.entries = root.entries;
          return opened;
        }
      },
      {
        name: "? lists the keys no row shows, and any key closes the list",
        start: () => {
          menu.hold("");
          menu.handleKey({ key: Qt.Key_Question, modifiers: Qt.ShiftModifier, text: "?" });
        },
        until: () => {
          if (MenuKeys.label(menu.hints[menu.hints.length - 1]?.key ?? "") !== "ESC") return false;
          menu.handleKey({ key: Qt.Key_X, modifiers: Qt.NoModifier, text: "x" });
          return menu.held === "";
        }
      },
      {
        name: "? lists only keys that act: a hold while it lists something, the arrows each pair a level leaves free, RET on a grid, M-1 while an item has its own menu; every level's bar shows ?",
        until: () => {
          menu.hide();
          menu.push({ kind: "entry", entry: { list: "acting" } });
          if (menu.body.rows.length !== 1) return false;
          const listed = level => {
            menu.levels = level ? [level] : [];
            return menu.help.map(key => key.key).join();
          };
          const hinted = () => menu.body.legend.some(key => key.key === "?");
          return listed(null).startsWith("Ctrl+,") && !listed(null).includes("Super+") && hinted() && listed({ kind: "entry", entry: { list: "acting" } }) === "Up,Down,Alt+1,/,Escape"
            && hinted() && listed({ kind: "entry", entry: { list: "devices" } }) === "Up,Down,/,Escape"
            && listed(null).includes(",Up,Down,Left,Right,Return,") && listed(root.gridLevel) === "Up,Down,Left,Right,Return,Escape"
            && listed({ kind: "entry", entry: { submenu: [{ key: ["Left", "Right"], desc: "Step", cmd: ["true", "true"] }] } }) === "Up,Down,Return,Escape";
        }
      },
      {
        name: "? names the holds by what they list, short enough for a narrow level",
        until: () => {
          menu.levels = [];
          return menu.help.find(key => key.key === "Ctrl+")?.desc === "Hold: Ctrl keys" && Words.helpCompositor === "Hold: shortcuts";
        }
      },
      {
        name: "menu.keysHint off leaves ? off the bar, and ? still lists the keys",
        until: () => {
          menu.hide();
          Config.menu.keysHint = false;
          menu.levels = [];
          const hidden = !menu.body.legend.some(key => key.key === "?") && menu.dispatch("?") && menu.held === "Help";
          menu.dispatch("?");
          Config.menu.keysHint = true;
          return hidden && menu.held === "" && menu.body.legend.some(key => key.key === "?");
        }
      },
      {
        name: "on a calendar level, ? lists the arrows its legend leaves to the grid, and the year's keys; in its events, the month's and today's too, not the week's ↑↓",
        until: () => {
          menu.hide();
          menu.push(root.calendarLevel);
          const labels = keys => keys.map(key => MenuKeys.label(key.key, true));
          const listed = labels(menu.help).join().startsWith("←→,↑↓,C-↑↓,") && !labels(menu.body.legend).includes("←→") && !labels(menu.body.legend).includes("C-↑↓");
          // In the events ↑↓ move the focus, which the legend says, so ? leaves out the week's; C-←→ and t still act, which it does not.
          menu.body.viewModel.focus({ id: "event", key: "2026-11-12", day: new Date(2026, 10, 12), event: { allDay: true } });
          const events = labels(menu.help).join().startsWith("←→,C-←→,C-↑↓,t,") && !menu.help.some(key => key.desc === Words.helpWeek)
            && menu.body.legend.some(key => key.what === Words.event);
          menu.hide();
          return listed && events;
        }
      },
      {
        name: "a level's legend shows the keys of its ? list it names in its bar, after its own, in its order and once; one ? lists not now shows nowhere",
        until: () => {
          menu.hide();
          const shown = () => menu.body.legend.map(key => MenuKeys.label(key.key, true) + " " + (key.what ?? key.desc));
          menu.push(root.calendarLevel);
          const own = shown();
          menu.levels = [];
          menu.push({ kind: "entry", entry: Object.assign({ legend: ["Ctrl+Down", "Escape", "Ctrl+Up", "Ctrl+"] }, root.calendarLevel.entry) });
          const chosen = shown();
          menu.hide();
          return chosen.join() === own.concat(["C-↑↓ Move a year", "ESC Back"]).join();
        }
      },
      {
        name: "a level lays its actions out in its own columns, else menu.body.columns",
        until: () => {
          menu.hide();
          menu.push({ kind: "entry", entry: { submenu: [], columns: 1 } });
          const own = menu.body.columns === 1;
          menu.hide();
          return own && menu.body.columns === Config.menu.columns;
        }
      },
      {
        name: "a key path runs from the top level as typing it would, and menu keys lists every path",
        start: () => {
          menu.hide();
          root.pathRan = menu.press("Ctrl+x") && !menu.press("a nope");
        },
        until: () => {
          const map = menu.keyPaths();
          // A bar entry's own level is listed too, as a row's is.
          const was = Config.menu.bar.left;
          Config.menu.bar.left = [{ key: "q", desc: "Session", submenu: [{ key: "R", desc: "Reboot", cmd: "true" }] }];
          const nested = menu.keyPaths().includes("  - `Ctrl+q R` Reboot");
          Config.menu.bar.left = was;
          return root.pathRan && nested && map.includes("- `Ctrl+x` X") && map.includes("- `Ctrl+Down` `Ctrl+Up` Volume") && map.includes("  - `a Ctrl+v` Vee") && map.includes("- `Ctrl+1` `Ctrl+0` Devices") && Plugins.get("picked")?.text === "bar";
        }
      },
      {
        name: "a key path starts from rest whatever the open menu holds: the input focused, ? showing",
        until: () => {
          menu.hide();
          menu.show();
          menu.focusOn("input");
          const typing = menu.press("a") && menu.level?.entry?.desc === "Audio" && !menu.inputFocused;
          menu.hold("Help");
          const helping = menu.press("a a") && menu.levels.length === 2 && menu.held === "";
          menu.hide();
          return typing && helping;
        }
      },
      {
        name: "a key path ends at a key that closes the menu, leaving no level for its next opening",
        until: () => {
          menu.hide();
          return !menu.press("a Ctrl+v a") && !menu.open && menu.levels.length === 0;
        }
      },
      {
        name: "a key path ending on an action closes the menu it opened, unless the entry keeps it open or the menu was open before",
        until: () => {
          const plugin = Plugins.get("devices");
          if (!plugin) return false;
          let ran = 0;
          plugin.actions = { flip: { icon: () => Glyphs.search, available: () => true, run: () => ran++ } };
          menu.hide();
          menu.press("t f");
          const closed = !menu.open;
          menu.press("t k");
          const kept = menu.open && menu.levels.length === 1;
          menu.press("t f");
          const stayed = menu.open && menu.levels.length === 1;
          menu.hide();
          plugin.actions = {};
          return ran === 3 && closed && kept && stayed;
        }
      },
      {
        name: "a lone command closes the menu; a pair, a toggle, an action and a plugin's activate keep it open; closes says otherwise",
        until: () => {
          const plugin = Plugins.get("devices");
          if (!plugin) return false;
          let ran = 0;
          plugin.actions = { flip: { icon: () => Glyphs.search, available: () => true, run: () => ran++ } };
          const entries = [
            { key: "c", desc: "Cmd", cmd: "true" }, { key: ["Left", "Right"], desc: "Pair", cmd: ["true", "true"] },
            { key: "w", desc: "Toggle", cmd: "true", activeWhen: "wifi" }, { key: "f", desc: "Flip", action: "flip" }, { key: "p", desc: "Plugin", status: "clicked" },
            { key: "C", desc: "Cmd kept", cmd: "true", closes: false }, { key: "F", desc: "Flip closing", action: "flip", closes: true },
            { key: "P", desc: "Plugin closing", status: "clicked", closes: true }
          ];
          const stays = ["c", "Right", "w", "f", "p", "C", "F", "P"].map(name => {
            menu.hide();
            menu.show();
            menu.push({ kind: "entry", entry: { list: "devices", submenu: entries } });
            menu.dispatch(name);
            return menu.open;
          });
          menu.hide();
          plugin.actions = {};
          if (stays.join() !== "false,true,true,true,true,true,false,false") console.info("# " + stays.join());
          return ran === 2 && stays.join() === "false,true,true,true,true,true,false,false";
        }
      },
      {
        name: "a pick of an action's choices honours its entry's closes, and a key path ending on one stays where the entry sets closes = false",
        until: () => {
          const plugin = Plugins.get("devices");
          if (!plugin) return false;
          const chosen = [];
          plugin.actions = { flip: { icon: () => Glyphs.search, available: () => true, choices: () => [{ id: "a", desc: "A" }, { id: "b", desc: "B" }], choose: id => chosen.push(id) } };
          const picks = ["s", "S"].map(name => {
            menu.hide();
            menu.show();
            menu.push({ kind: "entry", entry: { list: "devices", submenu: [{ key: "s", desc: "Sort", action: "flip" }, { key: "S", desc: "Sort closing", action: "flip", closes: true }] } });
            menu.dispatch(name);
            const opened = menu.choosing;
            menu.dispatch("1");
            return opened && !menu.choosing ? menu.open : null;
          });
          menu.hide();
          menu.press("t k 2");
          const kept = menu.open && !menu.choosing;
          menu.hide();
          menu.press("t f 2");
          const closed = !menu.open;
          menu.hide();
          plugin.actions = {};
          if (picks.join() !== "true,false" || !kept || !closed) console.info("# " + [picks.join(), kept, closed].join(" | "));
          return picks.join() === "true,false" && kept && closed && chosen.join() === "a,a,b,b";
        }
      },
      {
        name: "a key path ending on a list pick closes the menu it opened",
        start: () => {
          menu.hide();
          root.pathRan = menu.press("t 2");
          root.pathClosed = !menu.open;
        },
        until: () => root.pathRan && root.pathClosed && Plugins.get("picked")?.text === "b-2"
      },
      {
        name: "a held pair steps on the level it was pressed on, never into the one it opened, and a held letter or digit acts once, as Return on the cursor's row does",
        until: () => {
          const plugin = Plugins.get("devices");
          if (!plugin) return false;
          let ran = 0;
          let steps = 0;
          plugin.actions = { flip: { icon: () => Glyphs.search, available: () => true, run: () => ran++ }, step: { pair: true, icon: () => "", available: () => true, run: () => steps++ } };
          const key = (key, text, repeat) => ({ key, modifiers: Qt.NoModifier, text, isAutoRepeat: repeat });
          menu.hide();
          menu.show();
          menu.handleKey(key(Qt.Key_A, "a", false));
          menu.handleKey(key(Qt.Key_A, "a", true));
          const held = menu.levels.length === 1;
          menu.handleKey(key(Qt.Key_A, "a", false));
          const pressed = menu.levels.length === 2;
          menu.hide();
          menu.push({ kind: "entry", entry: { list: "devices", submenu: [{ key: "f", desc: "Flip", action: "flip" }, { key: "9", desc: "Nine", action: "flip" },
            { key: ["Left", "Right"], desc: "Step", action: "step" }] } });
          for (const repeat of [false, true, true]) {
            menu.handleKey(key(Qt.Key_F, "f", repeat));
            menu.handleKey(key(Qt.Key_9, "9", repeat));
            menu.handleKey(key(Qt.Key_Right, "", repeat));
          }
          menu.hide();
          plugin.actions = {};
          // Held, Return acts once on the cursor's row, a capital's too.
          const awake = KeepAwake.enabled;
          menu.push({ kind: "entry", entry: { submenu: [{ key: "I", desc: "Awake", action: "keepAwake" }] } });
          menu.dispatch("Down");
          for (const repeat of [false, true]) menu.handleKey({ key: Qt.Key_Return, modifiers: Qt.NoModifier, text: "\r", isAutoRepeat: repeat });
          const once = KeepAwake.enabled !== awake;
          if (KeepAwake.enabled !== awake) KeepAwake.toggle();
          menu.hide();
          return held && pressed && ran === 2 && steps === 3 && once;
        }
      },
      {
        name: "an entry showing a plugin, without a command, activates it as a click does",
        start: () => {
          menu.hide();
          menu.press("Ctrl+k");
        },
        until: () => Plugins.get("picked")?.text === "clicked"
      },
      {
        name: "toggleEntry on a bar list's digit runs its item",
        start: () => {
          menu.hide();
          menu.toggleEntry("1");
        },
        until: () => Plugins.get("picked")?.text === "a-1"
      },
      {
        name: "Ctrl reaches the bar from the input too, as what the text leaves",
        start: () => {
          root.acted = null;
          Quickshell.execDetached(["sh", "-c", "echo none > \"$XDG_RUNTIME_DIR/picked\""]);
        },
        until: () => {
          if (root.acted === null) {
            if (Plugins.get("picked")?.text !== "none") return false;
            Config.menu.input = { desc: "Ask", cmd: "true" };
            menu.hide();
            menu.show();
            menu.focusOn("input");
            root.acted = menu.inputFocused && menu.handleKey({ key: Qt.Key_X, modifiers: Qt.ControlModifier, text: "" });
            Config.menu.input = null;
            return false;
          }
          return root.acted && Plugins.get("picked")?.text === "bar";
        }
      },
      {
        name: "the keyed plugin lists one item with a menu of its own, and runs the actions the table's rows name",
        until: () => {
          const plugin = Plugins.get("keyed");
          if (!plugin) return false;
          plugin.items = [{ id: "one", closes: true, actions: [{ key: "d" }] }];
          plugin.actions = { row: { icon: () => "", available: () => true, run: () => root.ran = "row" }, bar: { icon: () => "", available: () => true, run: () => root.ran = "bar" } };
          return Lists.items("keyed").length === 1;
        }
      }
    ].concat(root.keyed.map(([what, level, before, name, expected]) => ({
      name: what,
      timeout: 0,
      until: () => {
        const did = root.pressOn(level, before, name);
        if (did !== expected) console.info("# " + name + " did " + did);
        return did === expected;
      }
    })))
  }
}
