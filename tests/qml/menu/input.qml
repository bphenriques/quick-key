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
  property int visitStep: 0
  property int newStep: 0
  property string newHold: ""
  // The agent's visit as it changes: "watched", "unwatched", "ended".
  property var visitLog: []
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
        name: "an input's key gives it the keys, its text reaches its command, and its after runs, given nothing, once the command succeeds",
        start: () => {
          menu.push({ kind: "entry", entry: { submenu: [], input: { desc: "Add", cmd: "printf '%s\\n' > \"$XDG_RUNTIME_DIR/picked\"", after: "echo \"done $#\" > \"$XDG_RUNTIME_DIR/followed\"" } } });
          menu.handleKey({ key: Qt.Key_Tab, modifiers: Qt.NoModifier, text: "\t" });
          menu.input.submit("  typed  ", false);
        },
        until: () => menu.inputFocused && Plugins.get("picked")?.text === "typed" && Plugins.get("followed")?.text === "done 0"
      },
      {
        name: "an input naming a plugin gives it its text, its context beside it and the text shown as typed, the level's legend staying as it was; in the background the menu closes",
        start: () => {
          menu.levels = [];
          menu.push({ kind: "entry", entry: { view: "calendar", input: { desc: "Add an event", plugin: "agent", context: "Calendar" } } });
          menu.handleKey({ key: Qt.Key_Tab, modifiers: Qt.NoModifier, text: "\t" });
          root.typingLegend = menu.body.legend.map(key => MenuKeys.label(key.key));
          menu.input.submit("typed", true);
        },
        until: () => root.typingLegend.length > 0 && !root.typingLegend.includes("ESC") && menu.levels.length === 0 && Plugins.get("agent")?.exchanges[0]?.prompt === "typed" && Plugins.get("agent")?.exchanges[0]?.reply.endsWith("[Calendar]")
      },
      {
        name: "an input whose plugin did not load takes nothing, so the menu stays and the input keeps its text",
        until: () => {
          menu.levels = [];
          menu.push({ kind: "entry", entry: { submenu: [], input: { desc: "Add", plugin: "gone" } } });
          return menu.input.submit("kept", true) === false && menu.levels.length === 1;
        }
      },
      {
        name: "an input on a list whose plugin takes no text keeps its text, and the menu stays",
        until: () => {
          menu.levels = [];
          menu.push({ kind: "entry", entry: { list: "devices", input: { desc: "Add" } } });
          return Plugins.get("devices") !== null && menu.input.submit("kept", true) === false && menu.levels.length === 1;
        }
      },
      {
        name: "a new task's row has the keys, and a failed add gives its text back to it selected, the level saying which failed",
        start: () => {
          menu.levels = [];
          menu.push({ kind: "entry", entry: { list: "refusing", submenu: [{ key: "n", desc: "New task...", action: "add" }] } });
          menu.dispatch("n");
          const row = root.findIn(root.bodyView, child => child instanceof Prompt);
          row.text = "Buy milk";
          row.sent(false);
        },
        until: () => {
          const row = root.findIn(root.bodyView, child => child instanceof Prompt);
          return root.fieldOf(row).activeFocus && row.text === "Buy milk" && root.fieldOf(row).selectedText === "Buy milk" && Plugins.get("refusing").error.startsWith("Could not add Buy milk");
        }
      },
      {
        name: "ESC in it clears the text, then leaves the row",
        until: () => {
          const row = root.findIn(root.bodyView, child => child instanceof Prompt);
          row.stepBack();
          const cleared = row.text === "" && Plugins.get("refusing").draft === "" && menu.editor === menu.body;
          row.stepBack();
          return cleared && menu.editor === null && !root.findIn(root.bodyView, child => child instanceof Prompt);
        }
      },
      {
        name: "an add failing with the menu closed keeps its reason and row over the next opening, its text selected; the opening after clears them",
        start: () => {
          menu.dispatch("n");
          const row = root.findIn(root.bodyView, child => child instanceof Prompt);
          row.text = "Buy eggs";
          row.sent(true);
        },
        until: () => {
          const refusing = Plugins.get("refusing");
          if (refusing.error === "") return false;
          menu.show();
          menu.push({ kind: "entry", entry: { list: "refusing" } });
          const row = root.findIn(root.bodyView, child => child instanceof Prompt);
          const kept = !!row && root.fieldOf(row).selectedText === "Buy eggs" && refusing.error.startsWith("Could not add Buy eggs");
          menu.hide();
          menu.show();
          const cleared = refusing.error === "" && !refusing.editing;
          refusing.edit("");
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
        name: "every message of a visit carries the input's context, each shown as typed; expanding holds the visit, and stepping back returns to the level with the input focused",
        timeout: 5000,
        until: () => {
          const agent = Plugins.get("agent");
          if (!agent || agent.busy) return false;
          switch (root.visitStep) {
          case 0:
            menu.hide();
            menu.show();
            menu.push({ kind: "entry", entry: { submenu: [], input: { desc: "Add", plugin: "agent", context: "Tasks" } } });
            root.visitStep = menu.input.submit("one", false) ? 1 : -1;
            return false;
          case 1:
            root.visitStep = agent.turn?.question === "one" && agent.turn?.text.endsWith("[Tasks]") && menu.input.submit("two", false) ? 2 : -1;
            return false;
          case 2:
            if (agent.turn?.question !== "two" || !agent.turn?.text.endsWith("[Tasks]")) return false;
            const token = menu.input.lastVisit;
            menu.input.expand();
            // Under the panel, the menu keeps its level and the visit.
            const held = agent.shown && !menu.open && menu.inStack && menu.input.lastVisit === token;
            Panels.back();
            root.visitStep = held && menu.open && menu.levels.length === 1 && menu.inputFocused && menu.input.lastVisit === token && agent.turn?.question === "two" ? 3 : -1;
            return false;
          }
          menu.hide();
          return root.visitStep === 3;
        }
      },
      {
        name: "C-l in an input to an agent starts a new conversation, its legend offering it only while the input shows one, and its island stops holding the answer's height",
        timeout: 5000,
        until: () => {
          const agent = Plugins.get("agent");
          if (!agent || agent.busy) return false;
          const offered = () => root.inputPrompt().keys.some(key => key.key === "Ctrl+l");
          switch (root.newStep) {
          case 0:
            menu.hide();
            menu.show();
            menu.push({ kind: "entry", entry: { submenu: [], input: { desc: "Ask", plugin: "agent" } } });
            menu.focusOn("input");
            root.newHold = menu.input.holdKey ?? "";
            root.newStep = !offered() && root.newHold !== "" && menu.input.submit("one", false) ? 1 : -1;
            return false;
          case 1:
            if (agent.turn?.question !== "one") return false;
            const shown = offered() && root.inputPrompt().placeholder !== "Ask" && menu.input.holdKey === root.newHold;
            const taken = menu.handleKey({ key: Qt.Key_L, modifiers: Qt.ControlModifier, text: "\x0c" });
            root.newStep = shown && taken && agent.exchanges.length === 0 && agent.turn === null && root.inputPrompt().placeholder === "Ask" && !offered() && menu.input.holdKey !== root.newHold && menu.input.holdKey !== "" ? 2 : -1;
            return false;
          }
          menu.hide();
          return root.newStep === 2;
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
        name: "C-r in the top input to a plugin that recalls lists its conversations on a level over it, filtering, and ? names it",
        timeout: 5000,
        until: () => {
          menu.hide();
          Config.menu.input = { desc: "Ask", plugin: "agent" };
          menu.show();
          menu.focusOn("input");
          const named = menu.help.some(key => key.key === "Ctrl+r") && root.inputPrompt().keys.some(key => key.key === "Ctrl+r");
          const listed = named && menu.input.recall() && menu.levels.length === 1 && menu.level.picking && menu.level.entry.list === "agent" && menu.body.filtering;
          menu.hide();
          Config.menu.input = null;
          return listed;
        }
      },
      {
        name: "C-r in a level's input does nothing, past conversations being the top input's",
        until: () => {
          menu.hide();
          menu.show();
          menu.push({ kind: "entry", entry: { submenu: [], input: { desc: "Add a task...", plugin: "agent", context: "tasks" } } });
          menu.focusOn("input");
          const unlisted = !menu.help.some(key => key.key === "Ctrl+r") && !root.inputPrompt().keys.some(key => key.key === "Ctrl+r");
          const ignored = !menu.handleKey({ key: Qt.Key_R, modifiers: Qt.ControlModifier, text: "\x12" }) && !menu.input.recall() && menu.levels.length === 1;
          menu.hide();
          return unlisted && ignored;
        }
      },
      {
        name: "the input is the focused island's, and the visit outlasts the keys moving between islands, never the menu closing",
        until: () => {
          const agent = Plugins.get("agent");
          if (!agent) return false;
          Config.menu.input = { desc: "Ask", plugin: "agent" };
          root.pinning(2);
          const visit = menu.visit;
          const asking = menu.input.input.desc === "Ask" && agent.watched;
          menu.dispatch("t");
          const tasks = menu.input.input.desc === "Add a task..." && menu.input.draftKey === "[\"t\"]" && agent.watched && menu.visit === visit;
          menu.stepBack();
          const back = menu.input.input.desc === "Ask" && agent.watched;
          menu.hide();
          const ended = !agent.watched;
          Config.menu.input = null;
          return visit !== "" && asking && tasks && back && ended && root.unpinning();
        }
      },
      {
        name: "opening a level ends the input's visit, where the keys moving to a docked level and back do not",
        until: () => {
          const agent = Plugins.get("agent");
          if (!agent) return false;
          Config.menu.input = { desc: "Ask", plugin: "agent" };
          root.pinning(2);
          const visit = menu.input.lastVisit;
          menu.dispatch("t");
          menu.stepBack();
          const kept = visit !== "" && menu.input.lastVisit === visit && agent.watched;
          menu.dispatch("a");
          const ended = menu.input.lastVisit !== visit && !agent.watched;
          menu.stepBack();
          const again = menu.input.lastVisit === visit && agent.watched && agent.displayed;
          Config.menu.input = null;
          return kept && ended && again && root.unpinning();
        }
      },
      {
        name: "opening an entry with a layout of its own ends the input's visit, as its levels and layout change at once",
        until: () => {
          const agent = Plugins.get("agent");
          if (!agent) return false;
          Config.menu.input = { desc: "Ask", plugin: "agent" };
          root.routing();
          const asking = agent.watched;
          menu.dispatch("c");
          const ended = menu.input.plugin === null && !agent.watched;
          Config.menu.input = null;
          return asking && ended && root.unpinning();
        }
      },
      {
        name: "C-t in the top input steps to the next agent, wrapping, the draft carried and the next named; the choice holds over a close, and one no longer listed gives way to the config's",
        until: () => {
          const agent = Plugins.get("agent"), other = Plugins.get("other");
          if (!agent || !other) return false;
          const step = () => menu.handleKey({ key: Qt.Key_T, modifiers: Qt.ControlModifier, text: "\x14" });
          const next = () => root.inputPrompt().keys.find(key => key.key === "Ctrl+t")?.what;
          const asks = () => root.inputPrompt().keys[root.inputPrompt().keys.length - 1]?.what;
          menu.hide();
          Config.menu.input = { desc: "Ask {title}...", plugin: "agent" };
          menu.show();
          menu.focusOn("input");
          root.inputPrompt().text = "draft";
          const says = () => root.inputPrompt().placeholder;
          const first = menu.input.plugin === agent && next() === other.title && asks() === agent.title && says() === "Ask " + agent.title + "...";
          const stepped = step() && menu.input.plugin === other && root.inputPrompt().text === "draft" && next() === agent.title && asks() === other.title && says() === "Ask " + other.title + "..." && other.watched && !agent.watched;
          menu.hide();
          menu.show();
          menu.focusOn("input");
          const held = menu.input.plugin === other && root.inputPrompt().text === "draft";
          const wrapped = step() && menu.input.plugin === agent;
          Kept.set("menu.agent", "devices");
          const unlisted = menu.input.plugin === agent;
          menu.hide();
          root.inputPrompt().text = "";
          Kept.set("menu.agent", "");
          Config.menu.input = null;
          if (!(first && stepped && held && wrapped && unlisted)) console.info("# " + [first, stepped, held, wrapped, unlisted].join());
          return first && stepped && held && wrapped && unlisted;
        }
      },
      {
        name: "C-t in a level's input does nothing, its agent the config's whatever the top input chose",
        until: () => {
          const agent = Plugins.get("agent");
          if (!agent || !Plugins.get("other")) return false;
          Kept.set("menu.agent", "other");
          menu.hide();
          menu.show();
          menu.push({ kind: "entry", entry: { submenu: [], input: { desc: "Add a task...", plugin: "agent" } } });
          menu.focusOn("input");
          const fixed = menu.input.plugin === agent && !root.inputPrompt().keys.some(key => key.key === "Ctrl+t");
          const ignored = !menu.handleKey({ key: Qt.Key_T, modifiers: Qt.ControlModifier, text: "\x14" }) && menu.input.plugin === agent;
          menu.hide();
          Kept.set("menu.agent", "");
          return fixed && ignored;
        }
      },
      {
        name: "an answer finishing while a docked level has the keys is notified and marked unread, and shows above the input, read, once Escape gives the body the keys",
        start: () => {
          Config.menu.input = { desc: "Ask", plugin: "agent" };
          root.pinning(2);
          root.acted = null;
        },
        until: () => {
          const agent = Plugins.get("agent");
          if (!agent || agent.busy && root.acted === null) return false;
          if (root.acted === null) {
            root.acted = menu.input.submit("pinned", false) && menu.dispatch("t") && agent.watched && !agent.displayed;
            return false;
          }
          if (agent.busy) return false;
          if (!agent.unread || !Plugins.get("notified")?.text.startsWith("agent|pinned")) return false;
          menu.stepBack();
          const shown = agent.displayed && agent.turn?.question === "pinned" && agent.turn.phase === "done" && !agent.unread;
          Config.menu.input = null;
          return root.acted && shown && root.unpinning();
        }
      },
      {
        name: "opening an entry with a layout of its own from a top level asking ends the visit once, never watching again on the way",
        until: () => {
          const agent = Plugins.get("agent");
          if (!agent) return false;
          Config.menu.input = { desc: "Ask", plugin: "agent" };
          root.routing();
          root.visitLog = [];
          menu.dispatch("c");
          const log = root.visitLog.join();
          if (log !== "unwatched,ended") console.info("# " + log);
          Config.menu.input = null;
          return log === "unwatched,ended" && root.unpinning();
        }
      },
      {
        name: "a level opened from a docked level whose input asks ends its visit",
        until: () => {
          const agent = Plugins.get("agent");
          if (!agent) return false;
          root.pinning(1);
          menu.hide();
          Config.menu.entries = [Object.assign({}, Config.menu.entries[0], { input: { desc: "Ask", plugin: "agent" } }), Config.menu.entries[1]];
          menu.show();
          menu.dispatch("t");
          const asking = menu.input.plugin === agent && agent.watched;
          menu.dispatch("0");
          const ended = menu.level?.picking && !agent.watched;
          return asking && ended && root.unpinning();
        }
      },
      {
        name: "the keys moving to a docked level and back, and Ask's panel opening over the menu and closing, end no visit",
        until: () => {
          const agent = Plugins.get("agent");
          if (!agent) return false;
          Config.menu.input = { desc: "Ask", plugin: "agent" };
          root.pinning(2);
          root.visitLog = [];
          menu.dispatch("t");
          menu.stepBack();
          menu.input.expand();
          Panels.back();
          const kept = root.visitLog.length === 0 && menu.open && agent.watched && agent.displayed;
          Config.menu.input = null;
          return kept && root.unpinning();
        }
      },
      {
        name: "an answer finishing while another agent's panel covers the menu is notified and marked unread, and read once the menu shows it again",
        start: () => {
          Config.menu.input = { desc: "Ask", plugin: "agent" };
          menu.hide();
          menu.show();
          root.acted = null;
        },
        until: () => {
          const agent = Plugins.get("agent");
          const other = Plugins.get("other");
          if (!agent || !other || agent.busy && root.acted === null) return false;
          if (root.acted === null) {
            const sent = menu.input.submit("covered", false) && agent.displayed;
            other.show();
            root.acted = sent && !menu.open && menu.inStack && agent.watched && !agent.displayed;
            return false;
          }
          if (agent.busy || !Plugins.get("notified")?.text.startsWith("agent|covered")) return false;
          const unread = agent.unread;
          Panels.back();
          const read = menu.open && agent.displayed && !agent.unread;
          Config.menu.input = null;
          menu.hide();
          return root.acted && unread && read;
        }
      },
      {
        name: "an answer finishing while the menu is closed stays unread as it opens again, the new visit not showing it",
        start: () => {
          Config.menu.input = { desc: "Ask", plugin: "agent" };
          menu.hide();
          menu.show();
          root.acted = null;
        },
        until: () => {
          const agent = Plugins.get("agent");
          if (!agent || agent.busy && root.acted === null) return false;
          if (root.acted === null) {
            root.acted = menu.input.submit("closed", false);
            menu.hide();
            return false;
          }
          if (agent.busy || !agent.unread) return false;
          menu.show();
          const unread = agent.displayed && agent.unread;
          Config.menu.input = null;
          menu.hide();
          return root.acted && unread;
        }
      },
      {
        name: "a one-line prompt's island is as tall as the bar's, and three lines grow it by two",
        timeout: 5000,
        until: () => {
          // As Menu pads islands: half the theme's padding for the input, a quarter for the bar; once laid out at the font the case before restored.
          if (!root.promptLine && iconItem.implicitHeight === Metrics.row && linePrompt.implicitHeight + Config.theme.padding === iconItem.implicitHeight + Config.theme.padding / 2) {
            root.promptLine = linePrompt.implicitHeight;
            linePrompt.text = "one\ntwo\nthree";
          }
          return root.promptLine > 0 && Math.abs(linePrompt.implicitHeight - root.promptLine - 2 * Math.ceil(Metrics.line)) < 1;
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
        name: "C-t steps to the next agent at once, past the last to the first, the draft carried, and the legend names the one it steps to",
        until: () => {
          const agent = Plugins.get("agent");
          const other = Plugins.get("other");
          const what = plugin => plugin.keys.find(key => key.key === "Ctrl+t")?.what;
          const named = what(agent) === "other" && what(other) === "agent";
          agent.show();
          agent.draft = "carried";
          const stepped = agent.act("Ctrl+t") && other.shown && !menu.open && other.draft === "carried" && agent.draft === "";
          const wrapped = other.act("Ctrl+t") && agent.shown && agent.draft === "carried" && Panels.owners.length === 1;
          agent.draft = "";
          Panels.close();
          return named && stepped && wrapped;
        }
      },
      {
        name: "an action's choices hang beside the body, leaving the input showing, its key dimmed and taking nothing, and the answer above it and its visit going on",
        start: () => {
          menu.hide();
          if (!root.entries) root.entries = Config.menu.entries;
          Config.menu.entries = [{ key: "l", desc: "Calendars...", action: "calendars" }];
          Config.menu.input = { desc: "Ask", plugin: "agent" };
          menu.show();
          root.acted = menu.input.submit("chosen", false);
        },
        until: () => {
          const agent = Plugins.get("agent");
          if (!root.acted || agent.busy || agent.turn?.question !== "chosen" || Calendar.calendars.length === 0) return false;
          root.visitLog = [];
          const kept = () => menu.input.plugin === agent && !menu.inputEmpty && agent.watched && agent.displayed && agent.turn?.question === "chosen";
          const over = menu.dispatch("l") && menu.choosing && menu.layout.join() === "input,choices,body,bar" && menu.actedOn === "body" && root.besideX(2560) > 0 && kept() && menu.input.yielded && !menu.dispatch("Tab") && !menu.inputFocused;
          menu.dispatch("Escape");
          const back = !menu.choosing && kept() && !menu.input.yielded && root.visitLog.length === 0;
          if (!over || !back) console.info("# " + [over, back, root.visitLog.join(), menu.input.plugin === agent, menu.inputEmpty, agent.watched, agent.displayed].join(" | "));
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

  Connections {
    target: Plugins.get("agent")

    function onWatchedChanged() {
      root.visitLog = root.visitLog.concat([target.watched ? "watched" : "unwatched"]);
    }

    function onVisitEnded() {
      root.visitLog = root.visitLog.concat(["ended"]);
    }
  }
}
