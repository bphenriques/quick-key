import QtQuick
import Quickshell
import qs
import qs.services
import qs.ui
import qs.ui.conversation

// Each case a plugin and an agent (agent.py) of its own; qs.ui is imported for them.
ShellRoot {
  id: root

  property bool submitted: false
  property bool retried: false
  property bool refused: false
  // A case's steps, a poll each.
  property var acted: null
  property string leftRunning: ""
  property bool blocked: false
  property bool renewed: false
  property bool wasReset: false
  property string picked: ""

  Connections {
    target: Picker

    function onRequested(list) {
      root.picked = list;
    }
  }
  property int visitStep: 0
  property bool failedSent: false
  property int streamStep: 0
  property real byeAt: 0
  property int resumeStep: 0
  property bool listedOnce: false
  property bool recalledOnce: false
  property var lateStep: ({})
  property real resumerAt: 0
  property bool resumed: false
  property string defaultNotify: ""
  // What the prompt said of the image as C-v ran its command.
  property string imageReading: ""
  // The files in an image folder, as `ls` lists them; null until asked.
  property var stored: null
  // The thumbnail clicked, by its place.
  property int opened: -1
  property int sweepStep: 0
  // Whether an answer's thumbnail was clicked, once C-i had opened another.
  property bool clicked: false
  // What C-v said of an image that failed to read.
  property string noted: ""
  // Whether a sweep ran while an image was read, as `cat` finds its trace.
  property var swept: null
  // Whether C-c, or C-l then a send, ended a turn waiting on its images at once.
  property var cut: null
  property var resent: null
  // Attachments of 6, 82 and 16 bytes, as the image command prints them, the agent telling them apart by type and size.
  readonly property var jpeg: ({ hash: "a".repeat(64), mime: "image/jpeg", bytes: 6, w: 4, h: 3, data: "/9j/4AAQ" })
  readonly property var png: ({ hash: "9c39e9cf71c78f4144deb7e989757d3418e8fa59dbd7e5b42994687e6f56d579", mime: "image/png", bytes: 82, w: 1, h: 1, data: "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABAQMAAAAl21bKAAAAA1BMVEX/AAAZ4gk3AAAACklEQVQI12NgAAAAAgAB4iG8MwAAAABJRU5ErkJggg==" })
  // The agent's drawings (agent.py's `draw`), by hash.
  readonly property string wide: "2f7fc7910add653d462b17c3acbbdafe02aad35495c81652d25d8dfee30eb635"
  readonly property string tall: "f63b15375d622610a2a1eb1e4bfdef73408f817666a8de0f9ec7529d2a036106"
  readonly property var webp: ({ hash: "b".repeat(64), mime: "image/webp", bytes: 16, w: 32, h: 9, data: "UklGRhAgAABXRUJQVlA4IA==" })

  // Once the plugin has loaded; then whether `done` holds for it.
  function asked(name, done) {
    const ask = Plugins.get(name);
    if (!ask) return false;
    if (!ask.exchanges.length) ask.send("hello");
    return done(ask);
  }

  // Then whether `done` holds for the next.
  function stoppedThenSent(name, done) {
    const ask = Plugins.get(name);
    if (!ask) return false;
    if (!lateStep[name]) lateStep[name] = ask.send("slow", "") ? 1 : -1;
    else if (lateStep[name] === 1 && ask.activity === "thinking") {
      ask.stop();
      lateStep[name] = ask.send("next", "") ? 2 : -1;
    }
    return lateStep[name] === 2 && !ask.busy && ask.exchanges[0].stopped && ask.exchanges[1]?.reply === "next" && done(ask);
  }

  function within(item, test) {
    for (let i = 0; i < item.children.length; i++) {
      const child = item.children[i];
      const found = test(child) ? child : within(child, test);
      if (found) return found;
    }
    return null;
  }

  // A turn as the menu's island draws it, a prompt, and a conversation without turns.
  FloatingWindow {
    implicitWidth: 300
    implicitHeight: 200

    Exchange {
      id: compact
      width: 300
      lines: 3
      table: true
      text: "A paragraph long enough to wrap across this narrow turn more than once, and then some more.\n\n| a | b |\n|---|---|\n| 1 | 2 |"
    }

    // Thumbnails of files that are not there, so none decodes.
    Exchange {
      id: pictured
      width: 600
      question: "these"
      images: [{ path: "/absent/a.t.jpg", width: 100, height: 400 }, { path: "/absent/b.t.jpg", width: 3200, height: 900 }, { path: "/absent/c.t.jpg", width: 1200, height: 900 }]
      replyImages: [{ path: "/absent/d.t.jpg", width: 640, height: 480 }]
      onOpened: index => root.opened = index
    }

    Exchange {
      id: counted
      width: 600
      lines: 3
      question: "these"
      images: pictured.images.slice(0, 2)
      replyImages: pictured.replyImages
    }

    // An answer that is an image alone, then words.
    Exchange {
      id: drawnOnly
      width: 300
      copyable: true
      replyImages: pictured.replyImages
    }

    Exchange {
      id: approving
      width: 300
      kind: "permission"
    }

    Prompt {
      id: retry
      width: 300
    }

    Prompt {
      id: named
      width: 300
    }

    Prompt {
      id: held
      width: 400
      holdsKeys: true
      keys: [{ key: "", what: "Qwen" }]
    }

    Thread {
      id: unstarted
      width: 300
      height: 200
      emptyText: "New conversation"
    }
  }

  Suite {
    // Each case steps an agent's turns behind guards.
    wait: 5000
    cases: [
      {
        name: "a question's images are thumbnails in its bubble, sized from their pixels before they decode, between square and 16:9; compact, a count",
        until: () => {
          const line = Metrics.thumbnailHeight;
          const sized = (width, wide) => {
            const thumbnail = root.within(pictured, child => child.sourceWidth === width);
            return !!thumbnail && thumbnail.visible && thumbnail.height === line && thumbnail.width === Math.round(line * wide);
          };
          const shown = root.within(counted, child => child.sourceWidth !== undefined && child.visible);
          return line === Math.round(4 * Metrics.line) && sized(100, 1) && sized(3200, 16 / 9) && sized(1200, 4 / 3)
            && !shown && !!root.within(counted, child => child.text === "these · 2 images" && child.visible);
        }
      },
      {
        name: "an answer offers its copy glyph only while it has words to copy",
        until: () => {
          const copy = () => root.within(drawnOnly, child => child.glyph === Glyphs.copy)?.visible;
          const none = copy() === false;
          drawnOnly.text = "words";
          return none && copy() === true;
        }
      },
      {
        name: "a copy turns the answer's copy glyph to a check until the next key",
        until: () => {
          const ask = Plugins.get("keyed");
          if (!ask) return false;
          ask.exchanges = [{ prompt: "p", reply: "r", error: "", stopped: false }];
          const copied = ask.act("Ctrl+C") && ask.copied === 0;
          ask.act("x");
          drawnOnly.copied = true;
          const check = root.within(drawnOnly, child => child.glyph === Glyphs.check)?.visible;
          drawnOnly.copied = false;
          ask.exchanges = [];
          return copied && ask.copied === -1 && check === true;
        }
      },
      {
        name: "without a terminal to open, C-o keeps the conversation and is not offered",
        until: () => {
          const ask = Plugins.get("sealed");
          if (!ask) return false;
          if (!ask.exchanges.length) {
            ask.exchanges = [{ prompt: "p", reply: "r", error: "", stopped: false }];
            ask.act("Ctrl+o");
          }
          return ask.exchanges.length === 1 && !ask.canMove;
        }
      },
      {
        name: "a compact line is the answer's blocks as plain text: a heading indented too, code as written, a table's rows as columns, a rule dropped",
        until: () => Markup.plain("  ## Setup\n##not one") === "Setup\n##not one"
          && Markup.plain("Use **this**:\n\n```sh\nmake `x`\n```\n\n| A | B |\n|---|---|\n| [one](u) | 2 |\n\n---\n\n> quoted *word*") === "Use this:\nmake `x`\nA  B\none  2\nquoted word"
      },
      {
        name: "a key runs only while it shows, C-C copying the last answer; Escape stays the prompt's and Tab types nothing",
        until: () => {
          const ask = Plugins.get("keyed");
          if (!ask) return false;
          ask.exchanges = [{ prompt: "p", reply: "r", error: "", stopped: false }];
          const prompts = !ask.act("Escape") && ask.act("Tab");
          return prompts && !ask.act("Ctrl+y") && ask.act("Ctrl+C") && Quickshell.clipboardText === "r" && ask.act("Ctrl+l") && ask.exchanges.length === 0;
        }
      },
      {
        name: "C-r shows and runs only while the conversation is empty, as the menu's input shows it only while its text is",
        until: () => {
          const ask = Plugins.get("keyed");
          if (!ask) return false;
          const offered = () => ask.keys.some(key => key.key === "Ctrl+r" && key.shows());
          const empty = offered();
          ask.exchanges = [{ prompt: "p", reply: "r", error: "", stopped: false }];
          const talked = !offered() && !ask.act("Ctrl+r") && !ask.listing;
          ask.exchanges = [];
          return empty && talked;
        }
      },
      {
        name: "C-? lists the keys the bar leaves out, as ? does elsewhere; any key but a modifier alone closes it, typing nothing",
        until: () => {
          const ask = Plugins.get("keyed");
          const listed = ask.act("Ctrl+?") && ask.helping && ask.help.some(key => key.key === "Shift+Return") && ask.keys.some(key => key.key === "Ctrl+?" && key.shows());
          const kept = !ask.act("") && ask.helping;
          return listed && kept && ask.act("x") && !ask.helping && !ask.act("x");
        }
      },
      {
        name: "menu.keysHint off leaves C-? off the bar, and C-? still lists the keys",
        until: () => {
          const ask = Plugins.get("keyed");
          const hint = () => ask.keys.find(key => key.key === "Ctrl+?");
          Config.menu.keysHint = false;
          const hidden = hint().hidden && ask.act("Ctrl+?") && ask.helping && ask.act("x");
          Config.menu.keysHint = true;
          return hidden && !hint().hidden;
        }
      },
      {
        name: "an answer renders as rich text of the kit's own: its HTML escaped, a link and an image by their text, a table's header bold",
        until: () => {
          const html = Markup.html("<img src=x onerror=y> [site](https://example.com) ![pic](https://example.com/a.png)\n\n| A | B |\n|---|---|\n| 1 | 2 |");
          return html.includes("&lt;img src=x onerror=y&gt;") && html.includes("site") && html.includes("pic") && !/<a |<img|href|src=["h]/.test(html) && html.includes("<b>A</b>");
        }
      },
      {
        name: "an answer is drawn in pieces of whole blocks as written, a fence, a loose list and a table each whole, and a fence still streaming in runs to the end",
        until: () => {
          const blocks = Markup.split("# Plan\npara line\nmore\n\n```\na\n\nb\n```\n- x\n\n- y\n\n| a | b |\n|---|---|\n| 1 | 2 |\n\n```\nopen\n\nstill", 0);
          const pieces = Markup.split("aaa\n\nb\n\ncc\n\nd", 3);
          return JSON.stringify(blocks) === JSON.stringify(["# Plan", "para line\nmore", "```\na\n\nb\n```", "- x\n\n- y", "| a | b |\n|---|---|\n| 1 | 2 |", "```\nopen\n\nstill"]) && JSON.stringify(pieces) === JSON.stringify(["aaa", "b\n\ncc", "d"]);
        }
      },
      {
        name: "the session it opens is kept, and an approval, which blocks it on permission, is answered by the user with C-y, and stays as a step",
        until: () => root.asked("approved", ask => {
          if (ask.approval === "rm") {
            root.blocked = ask.phase === "blocked" && ask.busy && ask.describe(ask.exchanges[0]).kind === "permission";
            ask.act("Ctrl+y");
          }
          return root.blocked && ask.session === "s1" && ask.exchanges[0].reply === "allow" && ask.describe(ask.exchanges[0]).steps[0] === "Allowed: rm";
        })
      },
      {
        name: "an approval shows the agent's title as given, compact or not, never as Markdown (Hermes sends commands unquoted)",
        until: () => ["Clean build files: rm -rf *.o *.tmp", "Print a greeting: echo \"[ok](\" ;curl x|sh; echo \")\""].every(title => [0, 2].every(lines => {
          approving.lines = lines;
          approving.text = title;
          return !!root.within(approving, child => child.visible && child.text === title && child.maximumLineCount !== undefined)
            && !root.within(approving, child => child.visible && child.textFormat === TextEdit.RichText);
        }))
      },
      {
        name: "stopping while it waits on an approval answers the request cancelled",
        until: () => root.asked("asked", ask => {
          if (ask.approval === "rm") ask.stop();
          return !ask.busy && ask.exchanges[0].stopped && Plugins.get("s6log")?.text === "permission cancelled";
        })
      },
      {
        name: "approvals asked at once are each answered in turn, and one offered only for good is cancelled, saying so",
        until: () => root.asked("twice", ask => {
          if (ask.approval) ask.answerApproval(true);
          return !ask.busy && ask.exchanges[0].reply === "allow cancelled" && JSON.stringify(ask.exchanges[0].steps) === JSON.stringify(["Allowed: one", ask.words.notOnce("two")]);
        })
      },
      {
        name: "a turn sent right after a stop waits for the stopped one, so none of its last words land in it",
        until: () => root.stoppedThenSent("late", ask => Plugins.get("s8log")?.text === "initialize")
      },
      {
        name: "an agent deaf to the stop is stopped, and the turn waiting on it starts it again",
        timeout: 8000,
        until: () => root.stoppedThenSent("deaf", ask => Plugins.get("s9log")?.text === "load s9")
      },
      {
        name: "once gone, an agent that resumes but cannot load resumes the session, not a new one",
        until: () => root.asked("resumer", ask => {
          if (!root.resumerAt && !ask.busy && ask.exchanges[0].reply === "hello" && ask.send("bye", "")) root.resumerAt = Date.now();
          if (!root.resumed && root.resumerAt && !ask.busy && Date.now() - root.resumerAt > 1500) root.resumed = ask.send("again", "");
          return root.resumed && !ask.busy && ask.exchanges[2].reply === "again" && Plugins.get("s10log")?.text === "resume s10" && ask.session === "s10";
        })
      },
      {
        name: "an input's text starts a new conversation answered in the background, and its after runs once answered",
        until: () => {
          const ask = Plugins.get("answered");
          if (!ask) return false;
          if (!root.submitted) {
            ask.session = "old";
            ask.exchanges = [{ prompt: "old", reply: "r", error: "", stopped: false }];
            ask.submit("new", "echo done > \"$XDG_RUNTIME_DIR/followed\"");
            root.submitted = true;
          }
          return ask.exchanges.length === 1 && ask.exchanges[0].reply === "new" && ask.session === "s2" && !ask.shown && ask.unread && Plugins.get("followed")?.text === "done";
        }
      },
      {
        name: "an answer while the panel is hidden is told by its title and its first line as plain text",
        until: () => {
          const ask = Plugins.get("notifier");
          if (!ask) return false;
          if (!ask.exchanges.length) ask.send("## **Bold** and `code`\n\nmore");
          return Plugins.get("notified")?.text === "Helper|Bold and code";
        }
      },
      {
        name: "notify names the plugin as {name}, quoted for the shell, which the default tags with, so two agents keep a notification each",
        start: () => {
          Plugins.get("tagged'$x").send("hello");
          root.defaultNotify = Qt.createComponent("plugins/ask/Settings.qml").createObject(root).notify;
        },
        until: () => Plugins.get("tag")?.text === "tagged'$x" && root.defaultNotify.includes("x-dunst-stack-tag:{name} ")
      },
      {
        name: "notify gives {image} the answer's first image's file, quoted, and nothing to an answer without one",
        start: () => Plugins.get("painter").send("draw"),
        until: () => {
          const ask = Plugins.get("painter");
          if (ask.exchanges.length === 1 && !ask.busy) ask.send("plain");
          return Plugins.get("painted")?.text === ask.store + root.wide + ".png||";
        }
      },
      {
        name: "stepping back leaves a run going and C-c stops it, which the agent hears; C-r lists nothing meanwhile",
        until: () => root.asked("stopped", ask => {
          if (ask.busy && ask.activity === "thinking" && !root.leftRunning) {
            root.refused = ask.submit("more", "") === false && !ask.act("Ctrl+r") && !ask.recall();
            ask.show();
            Panels.back();
            root.leftRunning = !ask.shown && ask.busy ? "yes" : "no";
            ask.act("Ctrl+c");
          }
          return root.refused && root.leftRunning === "yes" && ask.exchanges[0].stopped && !ask.busy && Plugins.get("trapped")?.text === "stopped";
        })
      },
      {
        name: "an input's new conversation drops a failed turn's prompt put back for a retry, and keeps text typed since",
        until: () => {
          const cleared = Plugins.get("cleared");
          const kept = Plugins.get("kept");
          if (!cleared || !kept) return false;
          for (const [ask, draft] of [[cleared, "failed"], [kept, "typed"]]) {
            ask.exchanges = [{ prompt: "failed", reply: "", error: "No answer", stopped: false }];
            ask.draft = draft;
            ask.submit("new", "");
          }
          return cleared.draft === "" && kept.draft === "typed";
        }
      },
      {
        name: "a new conversation mid-turn stops it and drops its prompt rather than putting it back",
        until: () => {
          const ask = Plugins.get("renewed");
          if (!ask) return false;
          if (!root.renewed) root.renewed = ask.send("going");
          if (ask.busy && ask.activity === "thinking") {
            ask.reset();
            root.wasReset = true;
          }
          return root.wasReset && !ask.busy && ask.exchanges.length === 0 && ask.draft === "";
        }
      },
      {
        name: "while the menu shows its input, its turn shows there, unread stays off, and the next send continues the conversation; a new visit starts fresh",
        until: () => {
          const ask = Plugins.get("visitor");
          if (!ask) return false;
          if (root.visitStep === 0) {
            ask.startVisit();
            ask.display(true);
            root.visitStep = ask.submit("one", "") ? 1 : 0;
          } else if (root.visitStep === 1 && ask.turn?.text === "one") {
            root.visitStep = ask.submit("two", "") && ask.busy && ask.turn?.phase === "working" && ask.turn.question === "two" ? 2 : -1;
          } else if (root.visitStep === 2 && ask.turn?.text === "two" && ask.turn.phase === "done") {
            root.visitStep = ask.exchanges.length === 2 && !ask.unread ? 3 : -1;
            ask.endVisit();
            root.visitStep = ask.turn === null && ask.submit("three", "") ? root.visitStep + 1 : -1;
          }
          return root.visitStep === 4 && !ask.busy && ask.exchanges.length === 1 && ask.unread;
        }
      },
      {
        name: "the panel's prompt keeps room for the widest agent's title, so stepping between them never moves the text",
        start: () => {
          named.keys = [{ key: "", what: "a" }];
          named.keysWidth = 120;
        },
        until: () => {
          const ask = Plugins.get("keyed");
          const legend = root.within(named, child => child instanceof KeyLegend);
          return !!ask && legend?.width === 120 && ask.agents.length > 1 && ask.titleChars === Math.max(...ask.agents.map(name => Plugins.get(name)?.title.length ?? 0));
        }
      },
      {
        name: "the panel's prompt holds its note's widest while there is a draft, so a note that shrinks never re-wraps it; cleared, it lets go",
        start: () => {
          root.acted = { step: 0 };
          held.set("a long draft");
        },
        // A step a poll, as the legend lays out after its keys change.
        until: () => {
          const at = root.acted;
          const legend = root.within(held, child => child instanceof KeyLegend);
          if (at.step === 1) {
            at.narrow = legend.width;
            held.keys = [{ key: "", what: "3 images 2.9 MB · Qwen" }];
          }
          if (at.step === 3) {
            at.wide = legend.width;
            held.keys = [{ key: "", what: "Qwen" }];
          }
          if (at.step === 5) {
            at.kept = legend.width;
            held.clear();
          }
          if (++at.step <= 7) return false;
          const passed = at.wide > at.narrow && at.kept === at.wide && legend.width === at.narrow;
          if (!passed) console.info("# " + [at.narrow, at.wide, at.kept, legend.width].join(" | "));
          return passed;
        }
      },
      {
        name: "a prompt put back for a retry is selected, so typing replaces it and Return sends it whole",
        start: () => retry.set("fail now", true),
        until: () => retry.text === "fail now" && root.within(retry, child => child.selectedText !== undefined)?.selectedText === "fail now"
      },
      {
        name: "a conversation without turns says so at the bottom, where its turns appear",
        until: () => {
          const empty = root.within(unstarted, child => child.text === "New conversation");
          return !!empty && empty.visible && empty.y > 0 && empty.y + empty.height === unstarted.height;
        }
      },
      {
        name: "a failed answer shows in alert where the menu shows it, and stays out of the panel's prompt",
        until: () => {
          const ask = Plugins.get("unanswered");
          if (!ask) return false;
          if (!root.failedSent) {
            ask.startVisit();
            root.failedSent = ask.submit("lost", "");
          }
          const done = ask.turn?.phase === "error" && ask.draft === "";
          if (done) ask.endVisit();
          return done;
        }
      },
      {
        name: "after a failed answer the prompt under it says the input's own label, after an answer Reply, and nothing while an approval waits",
        until: () => {
          const ask = Plugins.get("unanswered");
          const failed = ask?.exchanges.length ? ask.describe(ask.exchanges[ask.exchanges.length - 1]) : null;
          return failed?.phase === "error" && Words.next(failed.phase, "Ask...") === "Ask..." && Words.next("done", "Ask...") === Words.replyPrompt && Words.next("blocked", "Ask...") === "";
        }
      },
      {
        name: "an answer that is a table stays marked, so the menu opens the panel on it",
        start: () => {
          Plugins.get("chooser").startVisit();
          Plugins.get("chooser").submit("a table", "");
        },
        until: () => {
          const ask = Plugins.get("chooser");
          const done = ask.turn?.table === true && ask.turn.phase === "done";
          if (done) ask.endVisit();
          return done;
        }
      },
      {
        name: "a compact answer holding a table still wraps, its last line ending in the ellipsis rather than cut through a letter",
        until: () => {
          const brief = root.within(compact, child => child.maximumLineCount === 3);
          return brief !== null && brief.lineCount === 3 && brief.truncated && brief.contentWidth <= brief.width;
        }
      },
      {
        name: "expanded over what opened it, stepping back shows that again, and closing hides both",
        until: () => {
          const ask = Plugins.get("expander");
          if (!ask) return false;
          // The suite stands in for the menu the panel opens over.
          Panels.open(root);
          ask.expand();
          const shown = ask.shown;
          Panels.back();
          const stepped = !ask.shown && Panels.top === root;
          ask.expand();
          Panels.close();
          return shown && stepped && !ask.shown && Panels.top === null;
        }
      },
      {
        name: "asking again what failed keeps its after",
        until: () => {
          const ask = Plugins.get("retried");
          if (!ask) return false;
          if (!root.retried) {
            ask.exchanges = [{ prompt: "again", reply: "", error: "No answer", stopped: false, after: "echo done > \"$XDG_RUNTIME_DIR/refollowed\"" }];
            root.retried = ask.send("again", "");
          }
          return ask.exchanges.length === 1 && ask.exchanges[0].reply === "again" && Plugins.get("refollowed")?.text === "done";
        }
      },
      {
        name: "an answer streams in; the agent stays between turns, and once it is gone the next turn loads the session; a tool toolMatch names runs toolRun",
        until: () => {
          const ask = Plugins.get("streamer");
          if (!ask) return false;
          const log = Plugins.get("s4log")?.text ?? "";
          switch (root.streamStep) {
          case 0:
            root.streamStep = ask.send("stream", "") ? 1 : -1;
            break;
          case 1:
            if (ask.busy && ask.exchanges[0].reply === "one ") root.streamStep = 2;
            break;
          case 2:
            if (!ask.busy) root.streamStep = ask.exchanges[0].reply === "one two three" && ask.send("again", "") ? 3 : -1;
            break;
          case 3:
            if (!ask.busy && log === "initialize" && ask.send("bye", "")) root.streamStep = 4;
            break;
          case 4:
            if (!ask.busy && !root.byeAt) root.byeAt = Date.now();
            if (root.byeAt && Date.now() - root.byeAt > 1000) root.streamStep = ask.send("tool", "") ? 5 : -1;
            break;
          }
          return root.streamStep === 5 && !ask.busy && ask.exchanges[ask.exchanges.length - 1].reply === "added" && log === "load s4" && Plugins.get("synced")?.text === "synced";
        }
      },
      {
        name: "recall lists the agent's conversations in the picker, every page, as it orders them, each to resume and the last activity on its right",
        until: () => {
          const ask = Plugins.get("recaller");
          if (!ask) return false;
          if (!root.recalledOnce) root.recalledOnce = ask.recall();
          const [old, older] = ask.items;
          return root.picked === "recaller" && !ask.listing && ask.items.length === 2 && old.desc === "An old question" && old.verb === "resume" && old.enabled
            && old.detail === Clock.recent(new Date("2026-11-01T10:00:00Z")) && older.desc === "older" && ask.recalls;
        }
      },
      {
        name: "resuming one replays its history as the conversation, lit in the list, and the next turn carries it on",
        until: () => {
          const ask = Plugins.get("recaller");
          if (root.resumeStep === 0) {
            ask.select("old");
            root.resumeStep = ask.stage === "resuming" && ask.shown ? 1 : -1;
          } else if (root.resumeStep === 1 && !ask.busy) {
            root.resumeStep = ask.exchanges.length === 1 && ask.exchanges[0].prompt === "what was it?" && ask.exchanges[0].reply === "from before" && ask.items[0].active && ask.send("next", "") ? 2 : -1;
          }
          return root.resumeStep === 2 && !ask.busy && ask.session === "old" && ask.exchanges.length === 2 && ask.exchanges[1].reply === "next";
        }
      },
      {
        name: "a conversation cleared, then resumed, is loaded again, its history replayed",
        start: () => {
          Plugins.get("recaller").reset();
          Plugins.get("recaller").select("old");
        },
        until: () => Plugins.get("recaller").stage === "idle" && Plugins.get("recaller").exchanges[0]?.reply === "from before"
      },
      {
        name: "a conversation that fails to load says why, rather than starting a new one in its place",
        start: () => Plugins.get("recaller").select("gone"),
        until: () => {
          const ask = Plugins.get("recaller");
          return ask.stage === "idle" && ask.exchanges.length === 0 && ask.error === "Resource not found" && ask.session === "";
        }
      },
      {
        name: "an agent that ends before listing says why, and the list is empty",
        until: () => {
          const ask = Plugins.get("unlisted");
          if (!ask) return false;
          if (!root.listedOnce) root.listedOnce = ask.recall();
          return !ask.listing && ask.items.length === 0 && ask.error !== "";
        }
      },
      {
        name: "C-v with text in the clipboard pastes it, attaching nothing",
        start: () => Quickshell.clipboardText = "words",
        until: () => !Plugins.get("imager").act("Ctrl+v") && Plugins.get("imager").images.length === 0 && Plugins.get("imager").attached === ""
      },
      {
        name: "C-v with only an image attaches what the image command prints, given imageSize, the prompt saying so while it runs, then its size",
        start: () => {
          Quickshell.clipboardText = "";
          Plugins.get("imager").act("Ctrl+v");
          root.imageReading = Plugins.get("imager").attached;
        },
        until: () => root.imageReading === "Image..." && Plugins.get("imager").images[0]?.mime === "image/png" && Plugins.get("imager").attached === "Image 82 B"
      },
      {
        name: "a turn carries the image as an ACP image block; the exchange keeps its file by hash, never its data, dropped once the turn ends",
        start: () => Plugins.get("imager").send("what is it"),
        until: () => {
          const ask = Plugins.get("imager");
          const last = ask.exchanges[0];
          return !ask.busy && last?.reply === "what is it image/png 82" && JSON.stringify(last.images) === JSON.stringify([{ hash: "9c39e9cf71c78f4144deb7e989757d3418e8fa59dbd7e5b42994687e6f56d579", mime: "image/png", bytes: 82, w: 1, h: 1 }])
            && !last.steps && ask.images.length === 0 && ask.sending.length === 0
            && !JSON.stringify(ask.kept).includes("iVBOR") && !JSON.stringify(Kept.value("imager")).includes("iVBOR");
        }
      },
      {
        name: "Escape drops the images with the draft, leaving the draft to the prompt, and steps back only once both are gone",
        start: () => Plugins.get("imager").act("Ctrl+v"),
        until: () => {
          const ask = Plugins.get("imager");
          if (!ask.images.length) return false;
          const images = ask.images.concat(ask.images);
          ask.draft = "typed";
          const withDraft = !ask.act("Escape") && ask.images.length === 0;
          ask.draft = "";
          ask.images = images;
          return withDraft && ask.act("Escape") && ask.images.length === 0 && !ask.act("Escape");
        }
      },
      {
        name: "an image alone is a turn, carrying no text",
        start: () => Plugins.get("imager").act("Ctrl+v"),
        until: () => {
          const ask = Plugins.get("imager");
          if (ask.images.length && ask.exchanges.length === 1 && !ask.send("")) return false;
          const last = ask.exchanges[1];
          return !ask.busy && last?.prompt === "" && last.reply.trim() === "image/png 82" && ask.images.length === 0;
        }
      },
      {
        name: "C-v adds an image each time, the prompt saying how many and their size together",
        until: () => {
          const ask = Plugins.get("imager");
          if (ask.images.length < 3 && !ask.reading) ask.act("Ctrl+v");
          return ask.images.length === 3 && ask.attached === "3 images 246 B";
        }
      },
      {
        name: "C-v at eight images attaches none, saying so",
        until: () => {
          const ask = Plugins.get("imager");
          if (ask.images.length < 8 && !ask.reading) ask.act("Ctrl+v");
          return ask.images.length === 8 && ask.act("Ctrl+v") && !ask.reading && ask.images.length === 8 && ask.attached === "8 images at most";
        }
      },
      {
        name: "C-V drops the last image, on the bar only while one is attached",
        until: () => {
          const ask = Plugins.get("imager");
          const offered = () => ask.keys.some(key => key.key === "Ctrl+V" && key.shows());
          const last = ask.images[6];
          const dropped = offered() && ask.act("Ctrl+V") && ask.images.length === 7 && ask.images[6] === last && ask.attached === "7 images 574 B";
          ask.images = ask.images.slice(0, 1);
          const one = ask.act("Ctrl+V") && ask.images.length === 0;
          return dropped && one && !offered() && !ask.act("Ctrl+V") && ask.attached === "";
        }
      },
      {
        name: "the bar shows C-v and C-V as one legend while an image is attached, C-v alone without one; C-? lists each",
        until: () => {
          const ask = Plugins.get("imager");
          const legends = () => (ask.barKeys ?? []).filter(entry => MenuKeys.matches(entry.key, "Ctrl+v") || MenuKeys.matches(entry.key, "Ctrl+V"));
          const alone = legends();
          ask.images = [root.png];
          const paired = legends();
          ask.images = [];
          const listed = ["Ctrl+v", "Ctrl+V"].every(name => ask.help.some(entry => entry.key === name && entry.desc));
          return alone.length === 1 && alone[0].key === "Ctrl+v" && alone[0].what === "image" && paired.length === 1
            && MenuKeys.label(paired[0].key, true) === "C-v/V" && paired[0].what === "image" && listed;
        }
      },
      {
        name: "a turn carries its images as blocks in the order attached, after its text, the exchange keeping each in that order",
        start: () => Plugins.get("imager").images = [root.jpeg, root.png, root.webp],
        until: () => {
          const ask = Plugins.get("imager");
          if (ask.images.length === 3 && ask.exchanges.length === 2) ask.send("order");
          const last = ask.exchanges[2];
          return !ask.busy && last?.reply === "order image/jpeg 6 image/png 82 image/webp 16" && last.images.map(image => image.mime).join() === "image/jpeg,image/png,image/webp" && !JSON.stringify(last).includes("/9j/");
        }
      },
      {
        name: "a failed turn puts all its images back with its prompt, in order",
        start: () => Plugins.get("imager").images = [root.jpeg, root.png],
        until: () => {
          const ask = Plugins.get("imager");
          if (ask.images.length === 2 && ask.exchanges.length === 3) ask.send("fail");
          if (ask.busy || !ask.exchanges[3]?.error) return false;
          const back = ask.draft === "fail" && ask.images.map(image => image.mime).join() === "image/jpeg,image/png";
          ask.draft = "";
          ask.dropImages();
          return back;
        }
      },
      {
        name: "C-i opens the newest turn's first image with `view`, given its file; on the bar only while the conversation has images",
        start: () => Plugins.get("imager").act("Ctrl+i"),
        until: () => {
          const ask = Plugins.get("imager");
          const offered = name => Plugins.get(name).keys.some(key => key.key === "Ctrl+i" && key.shows());
          return Plugins.get("viewed")?.text === ask.store + "a".repeat(64) + ".jpeg" && offered("imager") && !offered("keyed") && !Plugins.get("keyed").act("Ctrl+i");
        }
      },
      {
        name: "a click on a thumbnail opens that image",
        start: () => root.within(pictured, child => child.sourceWidth === 3200).activated(),
        until: () => root.opened === 1
      },
      {
        name: "an answer's thumbnails sit in its bubble, a click counting past the question's; compact, they overflow",
        start: () => root.within(pictured, child => child.sourceWidth === 640).activated(),
        until: () => root.opened === 3 && counted.overflows && !root.within(counted, child => child.sourceWidth === 640 && child.visible)
      },
      {
        name: "an agent's images, in a tool's result (sent twice) and its message, are written by hash and kept with the answer in order, once each, before it ends",
        start: () => Plugins.get("drawer").send("draw"),
        until: () => {
          const ask = Plugins.get("drawer");
          const last = ask.exchanges[0];
          if (ask.busy || !last) return false;
          if (root.stored === null) {
            root.stored = "";
            ask.call("ls", [ask.store], (code, output) => root.stored = output);
          }
          const drawn = ask.describe(last);
          return last.reply === "drawn" && last.error === "" && drawn.images.length === 0
            && JSON.stringify(drawn.replyImages.map(image => [image.path, image.width, image.height])) === JSON.stringify([[ask.store + root.wide + ".t.jpg", 2, 1], [ask.store + root.tall + ".t.jpg", 1, 2]])
            && !JSON.stringify(ask.kept).includes("iVBOR") && root.stored === [root.wide + ".png", root.wide + ".t.jpg", root.tall + ".png", root.tall + ".t.jpg", ""].join("\n");
        }
      },
      {
        name: "an answer that is an image alone is an answer, ending once the image is written",
        start: () => Plugins.get("drawer").send("only"),
        until: () => {
          const ask = Plugins.get("drawer");
          const last = ask.exchanges[1];
          return !ask.busy && last?.error === "" && last.reply === "" && ask.describe(last).replyImages[0]?.path === ask.store + root.tall + ".t.jpg";
        }
      },
      {
        name: "C-i opens the newest turn's first image, an answer's too, and a click on another that one",
        start: () => Plugins.get("drawer").act("Ctrl+i"),
        until: () => {
          const ask = Plugins.get("drawer");
          const viewed = Plugins.get("drawn")?.text?.trim();
          if (viewed === ask.store + root.tall + ".png" && !root.clicked) {
            root.clicked = true;
            ask.view(0, 0);
          }
          return root.clicked && viewed === ask.store + root.tall + ".png " + ask.store + root.wide + ".png";
        }
      },
      {
        name: "resuming shows the agent's replayed images with its answer, written by hash",
        start: () => {
          root.stored = null;
          Plugins.get("drawer").select("drawn");
        },
        until: () => {
          const ask = Plugins.get("drawer");
          const first = ask.exchanges[0];
          if (ask.busy || first?.reply !== "drawn") return false;
          return first.prompt === "what was it?" && JSON.stringify(ask.describe(first).replyImages.map(image => image.path)) === JSON.stringify([ask.store + root.wide + ".t.jpg", ask.store + root.tall + ".t.jpg"])
            && ask.describe(first).images.length === 0 && !first.steps;
        }
      },
      {
        name: "the default image command writes the clipboard's image in the plugin's folder by its hash, shrunk to imageSize, with a thumbnail",
        start: () => Plugins.get("pasted").call("magick -size 3136x1568 xc:red \"$1/clip.png\" && mv \"$1/clip.png\" \"$1/clip\"; :", [Quickshell.env("XDG_RUNTIME_DIR")], () => Plugins.get("pasted").act("Ctrl+v")),
        until: () => {
          const ask = Plugins.get("pasted");
          const image = ask.images[0];
          if (!image) return false;
          if (root.stored === null) {
            root.stored = "";
            ask.call("ls", [ask.store], (code, output) => root.stored = output);
          }
          return [image.mime, image.w, image.h].join() === "image/png,1568,784" && image.data.startsWith("iVBOR") && ask.store.endsWith("/quick-key/" + Quickshell.shellId + "/pasted/")
            && root.stored === image.hash + ".png\n" + image.hash + ".t.jpg\n";
        }
      },
      {
        name: "C-l deletes the image files nothing names: the conversation's it leaves and any stray, not an image attached",
        start: () => {
          const ask = Plugins.get("pasted");
          ask.call("touch \"$1/stray.png\"; :", [ask.store]);
          ask.send("look");
          root.stored = null;
        },
        until: () => {
          const ask = Plugins.get("pasted");
          const sent = ask.exchanges[0]?.images?.[0]?.hash;
          if (root.sweepStep === 0 && !ask.busy && sent && !ask.images.length) {
            root.sweepStep = 1;
            ask.call("magick -size 64x48 xc:blue \"$1/clip.png\" && mv \"$1/clip.png\" \"$1/clip\"; :", [Quickshell.env("XDG_RUNTIME_DIR")], () => ask.act("Ctrl+v"));
          } else if (root.sweepStep === 1 && ask.images.length === 1) {
            root.sweepStep = ask.act("Ctrl+l") ? 2 : -1;
          } else if (root.sweepStep === 2 && root.stored === null) {
            root.stored = "";
            // After the sweep's own command, which ran first.
            Qt.callLater(() => ask.call("sleep 0.5; ls", [ask.store], (code, output) => root.stored = output));
          }
          const kept = ask.images[0]?.hash;
          return root.sweepStep === 2 && kept !== sent && root.stored === kept + ".png\n" + kept + ".t.jpg\n";
        }
      },
      {
        name: "resuming writes the replayed images by hash and shows them, their data dropped; one replayed without it or as an SVG is a dim line, never written; the rest are swept",
        start: () => {
          const ask = Plugins.get("pasted");
          ask.dropImages();
          root.stored = null;
          ask.select("old");
        },
        until: () => {
          const ask = Plugins.get("pasted");
          const first = ask.exchanges[0];
          if (ask.busy || !first?.images) return false;
          if (root.stored === null) {
            root.stored = "";
            ask.call("sleep 0.5; ls", [ask.store], (code, output) => root.stored = output);
          }
          const png = "9c39e9cf71c78f4144deb7e989757d3418e8fa59dbd7e5b42994687e6f56d579";
          return first.prompt === "what was it?" && first.reply === "from before" && JSON.stringify(first.images) === JSON.stringify([{ hash: png, mime: "image/png", bytes: 82, w: 1, h: 1 }])
            && JSON.stringify(first.steps) === JSON.stringify(["2 images (not kept)"]) && !JSON.stringify(ask.exchanges).includes("iVBOR")
            && ask.describe(first).images[0].path === ask.store + png + ".t.jpg" && root.stored === png + ".png\n" + png + ".t.jpg\n";
        }
      },
      {
        name: "the default image command refuses an image of a type it does not decode, writing nothing",
        start: () => {
          const ask = Plugins.get("pasted");
          root.stored = null;
          const svg = "PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHdpZHRoPSIyIiBoZWlnaHQ9IjIiPjxyZWN0IHdpZHRoPSIyIiBoZWlnaHQ9IjIiIGZpbGw9InJlZCIvPjwvc3ZnPg==";
          ask.call(ask.settings.image, [ask.settings.imageSize, ask.store, "-", "image/svg+xml"], code => ask.call("ls", [ask.store], (listed, output) => root.stored = code + "|" + output), svg);
        },
        until: () => {
          const png = "9c39e9cf71c78f4144deb7e989757d3418e8fa59dbd7e5b42994687e6f56d579";
          return root.stored === "1|" + png + ".png\n" + png + ".t.jpg\n";
        }
      },
      {
        name: "an image attached before the agent said it takes none fails that turn, saying so; then C-v, one key off the bar, says so too",
        start: () => Plugins.get("imageless").act("Ctrl+v"),
        until: () => {
          const ask = Plugins.get("imageless");
          if (ask.images.length && !ask.exchanges.length) ask.send("hello");
          if (ask.busy || ask.exchanges[0]?.error !== "Plain takes no images") return false;
          const pastes = ask.keys.filter(key => key.key === "Ctrl+v");
          return pastes.length === 1 && pastes[0].hidden && ask.act("Ctrl+v") && ask.images.length === 0 && ask.attached === "Plain takes no images";
        }
      },
      {
        name: "C-v says when the clipboard's image fails to read, and when the clipboard holds none",
        start: () => {
          const ask = Plugins.get("pasted");
          ask.dropImages();
          ask.call("echo garbage > \"$1/clip\"; :", [Quickshell.env("XDG_RUNTIME_DIR")], () => ask.act("Ctrl+v"));
        },
        until: () => {
          const ask = Plugins.get("pasted");
          if (root.noted === "" && ask.attached === "Image failed") {
            root.noted = ask.attached;
            ask.call("rm -f \"$1/clip\"; :", [Quickshell.env("XDG_RUNTIME_DIR")], () => ask.act("Ctrl+v"));
          }
          return root.noted === "Image failed" && !ask.reading && ask.attached === "No image in the clipboard" && ask.images.length === 0;
        }
      },
      {
        name: "the default image command turns the clipboard's image upright and strips its metadata before it is sent",
        start: () => {
          const ask = Plugins.get("pasted");
          root.stored = null;
          ask.call("magick -size 3136x1568 xc:red -orient RightTop -set comment secret \"$1/clip.png\" && mv \"$1/clip.png\" \"$1/clip\"; :", [Quickshell.env("XDG_RUNTIME_DIR")], () => ask.act("Ctrl+v"));
        },
        until: () => {
          const ask = Plugins.get("pasted");
          const image = ask.images[0];
          if (!image) return false;
          if (root.stored === null) {
            root.stored = "";
            ask.call("magick identify -format '%[orientation]|%c' \"png:$1[0]\"; :", [ask.store + image.hash + ".png"], (code, output) => root.stored = output);
          }
          return image.w === 784 && image.h === 1568 && root.stored === "TopLeft|";
        }
      },
      {
        name: "C-l while C-v reads an image sweeps nothing, so the file being written stays",
        start: () => {
          const ask = Plugins.get("slow");
          Quickshell.clipboardText = "";
          ask.call("rm -f \"$1/swept\"; :", [Quickshell.env("XDG_RUNTIME_DIR")], () => {
            ask.act("Ctrl+v");
            ask.renew();
          });
        },
        until: () => {
          const ask = Plugins.get("slow");
          if (ask.reading || !ask.images.length) return false;
          if (root.swept === null) {
            root.swept = "";
            ask.call("cat \"$1/swept\" 2>/dev/null; echo end; :", [Quickshell.env("XDG_RUNTIME_DIR")], (code, output) => root.swept = output);
          }
          return root.swept === "end\n";
        }
      },
      {
        name: "a send while C-v reads an image is refused, so the image is never left behind",
        start: () => {
          const ask = Plugins.get("slow");
          ask.dropImages();
          ask.act("Ctrl+v");
          root.refused = ask.reading && !ask.send("now");
        },
        until: () => {
          const ask = Plugins.get("slow");
          return root.refused && !ask.reading && ask.images.length === 1 && ask.exchanges.length === 0;
        }
      },
      {
        name: "C-c while an answered turn waits on its images ends it at once, answered, its images drawn once written",
        start: () => Plugins.get("sketcher").send("draw"),
        until: () => {
          const ask = Plugins.get("sketcher");
          if (ask.closing && root.cut === null) {
            ask.act("Ctrl+c");
            root.cut = !ask.busy && !ask.keys.find(key => key.key === "Ctrl+c").shows();
          }
          const last = ask.exchanges[0];
          return root.cut === true && ask.writing === 0 && last.reply === "drawn" && !last.stopped && ask.describe(last).replyImages.length === 1;
        }
      },
      {
        name: "C-l while a turn waits on its images starts a new conversation at once, the images landing later leaving it be",
        start: () => Plugins.get("sketcher").send("draw"),
        until: () => {
          const ask = Plugins.get("sketcher");
          if (ask.closing && root.resent === null) {
            ask.act("Ctrl+l");
            root.resent = ask.send("next");
          }
          return root.resent === true && !ask.busy && ask.writing === 0 && ask.exchanges.length === 1 && ask.exchanges[0].reply === "next" && ask.exchanges[0].error === "";
        }
      },
      {
        name: "what C-v said goes with the next send, and with a new conversation",
        start: () => {
          const ask = Plugins.get("pasted");
          ask.imageNote = ask.words.noImage;
          root.refused = !ask.send("noted") || ask.attached !== "";
          ask.imageNote = ask.words.noImage;
          ask.renew();
        },
        until: () => !root.refused && Plugins.get("pasted").attached === ""
      },
      {
        name: "an answer is told and marked unread only while neither its panel nor its input shows it",
        timeout: 15000,
        start: () => {
          root.acted = { step: 0, unread: [] };
          Plugins.get("witness").show();
          Plugins.get("witness").send("shown");
        },
        until: () => {
          const ask = Plugins.get("witness");
          const acted = root.acted;
          if (!ask.busy && acted.step < 3) {
            acted.unread.push(ask.unread);
            if (acted.step === 0) {
              Panels.close();
              ask.startVisit();
              ask.display(true);
              acted.step = ask.submit("watched", "") ? 1 : 4;
            } else if (acted.step === 1) {
              ask.endVisit();
              acted.step = ask.send("closed") ? 2 : 4;
            } else acted.step = 3;
          }
          return acted.step === 3 && acted.unread.join() === "false,false,true" && Plugins.get("witnessed")?.text === "closed";
        }
      },
      {
        name: "its status shows its icon only while it has something to report",
        until: () => Plugins.get("idle")?.icon === "" && Plugins.get("idle").settings.icon !== ""
      }
    ]
  }
}
