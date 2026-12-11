import QtQuick
import Quickshell
import qs
import qs.builtins
import qs.services
import qs.ui
import qs.widgets.menu

Fixture {
  id: root

  property var typingLegend: []
  // What a fixture action taking text was sent, and gives back.
  property var asked: []
  property string given: ""
  // Once it matched the bar's.
  property real promptLine: 0

  tests: Suite {
    id: suite
    cases: [
      {
        name: "while an input has the caret, the keys letters and digits would type dim, on rows, bar actions and the legend; TAB back lights them, and a filter lights its own digits alone",
        until: () => {
          const plugin = Plugins.get("keyed");
          if (!plugin) return false;
          const was = plugin.items;
          plugin.items = Array.from({ length: 10 }, (_, i) => ({ id: "i" + i }));
          menu.hide();
          menu.show();
          menu.push(root.keyedLevel);
          const lit = () => [menu.body.yielded(menu.body.rows[0]) ? "1 dim" : "1", menu.bar.actions.some(action => action.item.key === "f" && action.model.yielded(action.item)) ? "f dim" : "f",
            menu.bar.legend.find(hint => hint.key === "?")?.dim ? "? dim" : "?"].join();
          const rest = lit();
          menu.focusOn("input");
          const typing = menu.inputFocused && lit();
          menu.focusOn("body");
          const back = lit();
          const pinned = root.pinning(2);
          menu.focusIsland("t");
          pinned.startFilter();
          const audio = () => menu.body.bodyActions.some(row => row.key === "a" && menu.body.yielded(row));
          const filtering = menu.focused === pinned && pinned.filtering && audio() && menu.bindings.find(binding => binding.key === "1")?.island === "t";
          menu.hide();
          Config.menu.entries = root.entries;
          Config.menu.layout = ["input", "body", "bar"];
          plugin.items = was;
          if (!(rest === "1,f,?" && typing === "1 dim,f dim,? dim" && back === rest && filtering)) console.info("# " + [rest, typing, back, filtering].join(" | "));
          return rest === "1,f,?" && typing === "1 dim,f dim,? dim" && back === rest && filtering;
        }
      },
      {
        name: "a view's legend key carrying its own dim still dims while the input has the caret: the calendar's RET, lit at rest",
        until: () => {
          menu.levels = [];
          menu.push({ kind: "entry", entry: { view: "calendar", input: { desc: "Add an event", cmd: "true" } } });
          const ret = () => menu.bar.legend.find(hint => MenuKeys.label(hint.key) === "RET");
          if (!ret()) return false;
          const rest = ret().dim === true;
          menu.focusOn("input");
          const typing = menu.inputFocused && ret()?.dim === true;
          menu.focusOn("body");
          menu.levels = [];
          return !rest && typing;
        }
      },
      {
        name: "an input's key gives it the keys, and its text reaches its command",
        start: () => {
          menu.push({ kind: "entry", entry: { submenu: [], input: { desc: "Add", cmd: "printf '%s\\n' > \"$XDG_RUNTIME_DIR/picked\"" } } });
          menu.handleKey({ key: Qt.Key_Tab, modifiers: Qt.NoModifier, text: "\t" });
          menu.input.submit("  typed  ", false);
        },
        until: () => menu.inputFocused && Plugins.get("picked")?.text === "typed"      },
      {
        name: "an input with the keys leaves the level's legend as it was, and sent in the background closes the menu",
        start: () => {
          menu.levels = [];
          menu.push({ kind: "entry", entry: { view: "calendar", input: { desc: "Add an event", cmd: "printf '%s\\n' > \"$XDG_RUNTIME_DIR/picked\"" } } });
          menu.handleKey({ key: Qt.Key_Tab, modifiers: Qt.NoModifier, text: "\t" });
          root.typingLegend = menu.body.legend.map(key => MenuKeys.label(key.key));
          menu.input.submit("closing", true);
        },
        until: () => root.typingLegend.length > 0 && !root.typingLegend.includes("ESC") && menu.levels.length === 0 && Plugins.get("picked")?.text === "closing"
      },
      {
        name: "an input without a command takes nothing, even on a list a plugin gives, so the menu stays and the input keeps its text",
        until: () => {
          menu.levels = [];
          menu.push({ kind: "entry", entry: { list: "devices", input: { desc: "Add" } } });
          return Plugins.get("devices") !== null && menu.input.submit("kept", true) === false && menu.levels.length === 1;
        }
      },
      {
        name: "an action taking text opens the input on its key, its placeholder, glyphs and swatch as typed, the bar showing the input's keys alone, ESC only with text to clear",
        start: () => {
          root.asked = [];
          Plugins.get("keyed").actions = { note: { icon: () => "", available: () => true, send: text => root.asked.push(text) && text !== "no",
            prompt: typed => ({ desc: "Note...", glyphs: typed.startsWith("!") ? [Glyphs.check] : [], swatch: "#ff8c00", given: root.given }) } };
          menu.levels = [];
          menu.push({ kind: "entry", entry: { key: "k", list: "keyed", submenu: [{ key: "n", desc: "Note...", action: "note" }] } });
          menu.dispatch("n");
          root.inputPrompt().text = "! high";
        },
        until: () => {
          const prompt = root.inputPrompt();
          prompt.text = "";
          const empty = menu.bar.legend.map(key => key.key).join() === "Return";
          prompt.text = "! high";
          return empty && menu.inputFocused && !menu.inputEmpty && menu.input.draftKey === "[\"k\",\"n\"]" && prompt.placeholder === "Note..." && prompt.glyphs.join() === Glyphs.check
            && prompt.swatch === "#ff8c00" && menu.bar.actions.length === 0 && menu.bar.legend.map(key => key.key).join() === "Return,Escape";
        }
      },
      {
        name: "RET sends its text and leaves the input open and empty; refused, the text stays; ESC clears, then leaves",
        until: () => {
          const prompt = root.inputPrompt();
          prompt.sent(false);
          const sent = root.asked.join() === "! high" && prompt.text === "" && menu.inputFocused && menu.input.input?.action;
          prompt.text = "no";
          prompt.sent(false);
          const kept = prompt.text === "no";
          prompt.stepBack();
          prompt.stepBack();
          return sent && kept && !menu.inputFocused && menu.asking === null && menu.body.legend.some(key => key.key === "?");
        }
      },
      {
        name: "text its action gives back fills the empty input, selected; an unsent text comes back on its key, a filter starting empty",
        until: () => {
          root.given = "Back";
          menu.dispatch("n");
          const field = root.fieldOf(root.inputPrompt());
          const back = field.text === "Back" && field.selectedText === "Back";
          root.given = "";
          root.inputPrompt().text = "unsent";
          menu.stepBack();
          menu.body.startFilter();
          const filter = root.inputPrompt().text === "";
          menu.stepBack();
          menu.dispatch("n");
          const again = root.inputPrompt().text === "unsent";
          root.inputPrompt().clear();
          menu.stepBack();
          return back && filter && again;
        }
      },
      {
        name: "a bar key's level opened while an action's text is typed gives the keys back to the body on ESC, not to an input gone",
        until: () => {
          menu.levels = [];
          menu.push({ kind: "entry", entry: { key: "k", list: "keyed", submenu: [{ key: "n", desc: "Note...", action: "note" }],
            bar: { left: [{ key: "l", desc: "L", submenu: [{ key: "q", desc: "Q", cmd: "true" }] }] } } });
          menu.dispatch("n");
          const opened = menu.asking !== null && menu.dispatch("Ctrl+l") && menu.levels.length === 2;
          menu.stepBack();
          return opened && menu.levels.length === 1 && !menu.inputFocused && menu.asking === null;
        }
      },
      {
        name: "over IPC, an action taking text is sent the rest of the call, and needs some; an unknown action is refused, naming those there are",
        until: () => {
          const keyed = Plugins.get("keyed");
          root.asked = [];
          return keyed.callAction("note  Buy  milk ") === "" && root.asked.join() === "Buy  milk" && keyed.callAction("note") === "note needs text"
            && keyed.callAction("nope") === "no such action: nope; one of note" && root.asked.length === 1;
        }
      },
      {
        name: "an action taking text dims where the layout shows no input",
        until: () => {
          const entry = { key: "n", desc: "Note...", action: "note" };
          const shown = menu.body.available(entry);
          Config.menu.layout = ["body", "bar"];
          const dims = !menu.body.available(entry);
          Config.menu.layout = ["input", "body", "bar"];
          Plugins.get("keyed").actions = {};
          menu.levels = [];
          return shown && dims;
        }
      },
      {
        name: "a new task is typed in the input, and a failed add gives its text back to it selected, the level saying which failed",
        start: () => {
          menu.levels = [];
          menu.push({ kind: "entry", entry: { list: "refusing", submenu: [{ key: "n", desc: "New task...", action: "add" }] } });
          menu.dispatch("n");
          root.inputPrompt().text = "Buy milk";
          root.inputPrompt().sent(false);
        },
        until: () => {
          const field = root.fieldOf(root.inputPrompt());
          return menu.inputFocused && field.text === "Buy milk" && field.selectedText === "Buy milk" && Plugins.get("refusing").error.startsWith("Could not add \"Buy milk\"");
        }
      },
      {
        name: "ESC in it clears the text, then leaves the input; the failed text cleared stays gone on its key",
        until: () => {
          root.inputPrompt().stepBack();
          const cleared = root.inputPrompt().text === "" && menu.asking !== null;
          root.inputPrompt().stepBack();
          const left = menu.asking === null && !menu.inputFocused;
          menu.dispatch("n");
          const gone = menu.asking !== null && root.inputPrompt().text === "";
          root.inputPrompt().stepBack();
          return cleared && left && gone && menu.asking === null;
        }
      },
      {
        name: "an add failing with the menu closed keeps its reason and text over the next opening, its text selected; the opening after clears them",
        start: () => {
          menu.dispatch("n");
          root.inputPrompt().text = "Buy eggs";
          root.inputPrompt().sent(true);
        },
        until: () => {
          const refusing = Plugins.get("refusing");
          if (refusing.error === "") return false;
          menu.show();
          menu.push({ kind: "entry", entry: { list: "refusing", submenu: [{ key: "n", desc: "New task...", action: "add" }] } });
          menu.dispatch("n");
          const kept = root.fieldOf(root.inputPrompt()).selectedText === "Buy eggs" && refusing.error.startsWith("Could not add \"Buy eggs\"");
          root.inputPrompt().clear();
          menu.hide();
          menu.show();
          const cleared = refusing.error === "" && refusing.givenBack === "";
          menu.hide();
          return kept && cleared;
        }
      },
      {
        name: "in the body Tab and Shift+Tab both move to a level's one input, and back",
        until: () => {
          menu.levels = [{ kind: "entry", entry: { submenu: [], input: { desc: "Add", cmd: "true" } } }];
          menu.focusOn("body");
          const tab = { key: Qt.Key_Tab, modifiers: Qt.NoModifier, text: "\t" };
          const backtab = { key: Qt.Key_Backtab, modifiers: Qt.ShiftModifier, text: "" };
          const back = menu.handleKey(backtab) && menu.inputFocused && menu.handleKey(backtab) && !menu.inputFocused;
          return back && menu.handleKey(tab) && menu.inputFocused && menu.handleKey(tab) && !menu.inputFocused;
        }
      },
      {
        name: "each input keeps its own unsent text",
        until: () => {
          const first = { kind: "entry", entry: { submenu: [], input: { desc: "First", cmd: "true" } } };
          menu.levels = [first];
          menu.input.keepDraft("one");
          menu.push({ kind: "entry", entry: { submenu: [], input: { desc: "Second", cmd: "true" } } });
          const second = menu.input.draft;
          menu.levels = [first];
          return second === "" && menu.input.draft === "one";
        }
      },
      {
        name: "an input keeps its unsent text as its label changes",
        until: () => {
          menu.levels = [{ kind: "entry", entry: { key: "d", submenu: [], input: { desc: "Before", cmd: "true" } } }];
          menu.input.keepDraft("kept");
          menu.levels = [{ kind: "entry", entry: { key: "d", submenu: [], input: { desc: "After", cmd: "true" } } }];
          return menu.input.draft === "kept";
        }
      },
      {
        name: "the input is the focused island's, as the keys move between islands",
        until: () => {
          Config.menu.input = { desc: "Note", cmd: "true" };
          root.pinning(2);
          const visit = menu.visit;
          const top = menu.input.input.desc === "Note";
          menu.dispatch("t");
          const tasks = menu.input.input.desc === "Add a task..." && menu.input.draftKey === "[\"t\"]" && menu.visit === visit;
          menu.stepBack();
          const back = menu.input.input.desc === "Note";
          menu.hide();
          Config.menu.input = null;
          return visit !== "" && top && tasks && back && root.unpinning();
        }
      },
      {
        name: "a prompt's island is as tall as the bar's, and three lines of text keep it one line tall",
        timeout: 5000,
        until: () => {
          // As Menu pads islands: half the theme's padding for the input, a quarter for the bar; once laid out at the font the case before restored.
          if (!root.promptLine && iconItem.implicitHeight === Metrics.row && linePrompt.implicitHeight + Config.theme.padding === iconItem.implicitHeight + Config.theme.padding / 2) {
            root.promptLine = linePrompt.implicitHeight;
            linePrompt.text = "one\ntwo\nthree";
            return false;
          }
          return root.promptLine > 0 && linePrompt.text.startsWith("one") && linePrompt.implicitHeight === root.promptLine;
        }
      },
      {
        name: "a prompt's glyph starts where its key does, as wide as its ink, its text still as it gives up the keys",
        start: () => {
          root.acted = Array.from(linePrompt.children).find(child => child instanceof TextArea).x;
          linePrompt.key = "TAB";
          linePrompt.focused = false;
        },
        until: () => {
          const slot = linePrompt.children[0];
          const glyph = Array.from(slot.children).find(child => child instanceof Icon);
          const key = Array.from(slot.children).find(child => child instanceof KeyHint);
          const ink = Metrics.glyphWidth(Glyphs.prompt, Metrics.line);
          const still = key.visible && Array.from(linePrompt.children).find(child => child instanceof TextArea).x === root.acted;
          if (still) linePrompt.focused = true;
          return still && glyph.x === key.x && ink > 0 && ink < Metrics.line && Math.abs(glyph.width - ink) < 0.5;
        }
      },
      {
        name: "reopened, the input shows its draft, nothing selected, the caret at its end and hidden while the body has the keys",
        start: () => {
          menu.hide();
          Config.menu.input = { desc: "Note", cmd: "true" };
          menu.show();
          root.inputPrompt().set("a draft", true);
          // Typed in, then the keys back to the body as the close gives them.
          root.fieldOf(root.inputPrompt()).forceActiveFocus();
          bodyView.forceActiveFocus();
          menu.hide();
          menu.show();
        },
        until: () => {
          const field = root.fieldOf(root.inputPrompt());
          const settled = field.text === "a draft" && field.selectedText === "" && field.cursorPosition === field.length && !field.cursorVisible;
          if (settled) {
            root.inputPrompt().clear();
            menu.hide();
            Config.menu.input = null;
          }
          return settled;
        }
      },
      {
        name: "a text longer than the input stays one line, the caret in view at its end and at its start",
        start: () => {
          menu.hide();
          Config.menu.input = { desc: "Note", cmd: "true" };
          menu.show();
          menu.focusOn("input");
          root.inputPrompt().set("a much longer line of text ".repeat(20));
        },
        // In view at its end, the caret moves to the start, which must come into view too.
        until: () => {
          const field = root.fieldOf(root.inputPrompt());
          const area = field.parent.parent;
          const caret = field.cursorRectangle;
          const inView = field.lineCount === 1 && caret.x >= area.contentX && caret.right <= area.contentX + area.width;
          if (inView && field.cursorPosition === field.length) field.cursorPosition = 0;
          else if (inView && field.cursorPosition === 0) {
            field.clear();
            menu.hide();
            Config.menu.input = null;
            return true;
          }
          return false;
        }
      },
      {
        name: "S-RET in the input breaks no line and sends nothing",
        until: () => {
          menu.hide();
          Config.menu.input = { desc: "Note", cmd: "true" };
          menu.show();
          menu.focusOn("input");
          const prompt = root.inputPrompt();
          prompt.set("a line");
          // An object, as a key event is: a plain one reaches the handler copied.
          const event = Qt.createQmlObject("import QtQuick; QtObject { property int key: Qt.Key_Return; property int modifiers: Qt.ShiftModifier; property bool accepted }", root);
          Array.from(prompt.children).find(child => child instanceof TextArea).keyPressed(event);
          const kept = event.accepted && prompt.text === "a line" && menu.inputFocused;
          if (!kept) console.info("# " + [event.accepted, prompt.text, menu.inputFocused].join(" | "));
          prompt.clear();
          menu.hide();
          Config.menu.input = null;
          return kept;
        }
      },
      {
        name: "an action's choices hang beside the body, leaving the input showing, its key dimmed and taking nothing",
        until: () => {
          if (Calendar.calendars.length === 0) return false;
          menu.hide();
          if (!root.entries) root.entries = Config.menu.entries;
          Config.menu.entries = [{ key: "l", desc: "Calendars...", action: "calendars" }];
          Config.menu.input = { desc: "Note", cmd: "true" };
          menu.show();
          const over = menu.dispatch("l") && menu.choosing && menu.layout.join() === "input,choices,body,bar" && menu.actedOn === "body" && root.besideX(2560) > 0 && !menu.inputEmpty && menu.input.yielded && !menu.dispatch("Tab") && !menu.inputFocused;
          menu.dispatch("Escape");
          const back = !menu.choosing && !menu.inputEmpty && !menu.input.yielded;
          if (!over || !back) console.info("# " + [over, back, menu.inputEmpty].join(" | "));
          Config.menu.input = null;
          return over && back && root.unpinning();
        }
      },
      {
        name: "? over an action's choices lists only keys that act there, on their island, the level beneath staying in sight and dim",
        until: () => {
          if (Calendar.calendars.length === 0) return false;
          menu.hide();
          if (!root.entries) root.entries = Config.menu.entries;
          Config.menu.entries = [{ key: "l", desc: "Calendars...", action: "calendars" }];
          Config.menu.input = { desc: "Run", cmd: "true" };
          menu.show();
          const keys = () => menu.hints.reduce((all, hint) => all.concat(MenuKeys.names(hint.key)), []);
          const typing = ["Tab", "Ctrl+Shift+Return"];
          menu.dispatch("?");
          const atRest = typing.every(key => keys().includes(key)) && menu.hinted === menu.body;
          menu.dispatch("x");
          menu.dispatch("l");
          menu.dispatch("?");
          const over = menu.choosing && menu.held === "Help" && !keys().some(key => typing.includes(key)) && keys().includes("Escape") && menu.hinted === menu.choices
            && menu.body.bodyActions.length > 0 && menu.body.bodyActions.every(row => menu.body.yielded(row));
          if (!atRest || !over) console.info("# " + [atRest, over, keys().join()].join(" | "));
          menu.hide();
          Config.menu.input = null;
          return atRest && over && root.unpinning();
        }
      }
    ]
  }
}
