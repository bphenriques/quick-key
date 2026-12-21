import QtQuick
import Quickshell.Io
import Quickshell
import qs
import qs.builtins
import qs.services
import qs.ui
import qs.widgets.menu

Fixture {
  id: root

  property string socketPressed: ""
  property string socketAnswer: ""
  property bool asked: false

  tests: Suite {
    id: suite
    cases: [
      {
        name: "the filter's cursor stays on a row it shows when its item leaves the list",
        start: () => {
          probe.items = Array.from({ length: 10 }, (_, i) => ({ id: "i" + i, desc: "i" + i }));
          probe.move(8);
          probe.items = probe.items.filter(item => item.id !== "i8");
        },
        until: () => probe.rows.some(row => row.current && row.id === probe.item.id)
      },
      {
        name: "a tray app that only offers a menu opens it on its digit, never activated",
        until: () => {
          let activated = false;
          menu.hide();
          menu.show();
          menu.activate({ key: "1", desc: "Only menu", app: { onlyMenu: true, hasMenu: true, menu: null }, select: () => activated = true }, "1");
          const opened = menu.level?.kind === "menu" && !activated;
          menu.hide();
          return opened;
        }
      },
      {
        name: "the filter finds a label with accents typed without them",
        until: () => {
          probe.items = [{ id: "c", desc: "Café" }, { id: "t", desc: "Tea" }];
          probe.search("cafe");
          const found = probe.found.length === 1 && probe.item.id === "c";
          probe.search("CAFÉ");
          return found && probe.found.length === 1;
        }
      },
      {
        name: "the filter's legend names its arrows alone, leaving the verb to Return",
        until: () => {
          probe.search("");
          probe.items = [{ id: "a", desc: "A", verb: "tick" }, { id: "b", desc: "B", verb: "tick" }];
          return probe.legend.map(key => key.what).join() === Words.move;
        }
      },
      {
        name: "nothing matching quotes the words typed, so a stray / reads as typed",
        until: () => {
          probe.items = [{ id: "t", desc: "Tea" }];
          probe.search("/the ");
          return probe.emptyText === "Nothing matches \"/the\"";
        }
      },
      {
        name: "the filter finds an item whose label the source gave as a number",
        until: () => {
          probe.items = Lists.items("numbered");
          probe.search("7");
          return probe.found.length === 1 && probe.item.id === 7;
        }
      },
      {
        name: "an app's stream lists as a device does: its name, its volume and meter, the wheel over it a step, its mute said beside it; with none playing, nothing to pick or change",
        until: () => {
          const node = { id: 7, properties: { "application.name": "Player" }, audio: { volume: 0.4, muted: false } };
          const item = Lists.stream(node, node);
          item.adjust(true);
          Audio.toggleMute(node);
          const after = Lists.stream(node, null);
          return item.desc === "Player" && item.active && item.detail === "40%" && item.meter === 0.4 && Math.abs(node.audio.volume - 0.45) < 1e-9
            && after.detail === Words.muted && !after.active && Lists.items("streams").length === 0 && Lists.empty("streams") === Words.emptyStreams
            && !Actions.builtin.streamVolume.available() && !Actions.builtin.streamMute.available();
        }
      },
      {
        name: "a stream that names no icon takes its app's desktop entry's, found by its binary",
        until: () => {
          const binary = { "application.name": "Fixture player", "application.process.binary": "fixture-player" };
          return Lists.appIcon(binary) === "fixture-player-icon" && Lists.appIcon(Object.assign({ "application.icon-name": "own" }, binary)) === "own"
            && Lists.appIcon({ "application.name": "Unknown", "application.process.binary": "unknown" }) === "";
        }
      },
      {
        name: "without its daemon, power profiles are offered nowhere: the action dims, the list is empty, the status shows nothing",
        until: () => !Power.profilesPresent && !Actions.builtin.powerProfile.available() && Lists.items("powerProfiles").length === 0 && Lists.empty("powerProfiles") === Words.noPowerProfiles
          && Statuses.builtin.powerProfile.glyph() === "" && Statuses.value(Statuses.builtin.powerProfile, Statuses.builtin.powerProfile.fields()).detail === ""
      },
      {
        name: "with no clock.format, the clock says the day and the time, never the year",
        until: () => !Clock.text.includes(String(Clock.date.getFullYear())) && Clock.text.includes(Clock.time(Clock.date))
      },
      {
        name: "the clock shows a glyph of its own, so a bar showing the date and the next event tells them apart",
        until: () => Statuses.of("clock").glyph === Glyphs.clock && Glyphs.clock !== Glyphs.calendar && Statuses.of("calendar").glyph === Glyphs.calendar
      },
      {
        name: "without layouts to switch between, the keyboard layout status and action show nothing, so a bar hides them",
        until: () => KeyboardLayout.names.length < 2 && Statuses.of("keyboardLayout").glyph === "" && Statuses.of("keyboardLayout").text === "" && Actions.builtin.keyboardLayout.icon() === ""
      },
      {
        name: "without an adapter, the bluetooth status is not ready, so one appearing after startup is its first state, not a change to pop up",
        until: () => !Bluez.present && !Statuses.of("bluetooth").ready
      },
      {
        name: "the load and memory statuses read /proc: the three averages, and the share of memory in use with its meter",
        until: () => /^\d+\.\d\d$/.test(Statuses.of("load").fields.fifteen ?? "") && Statuses.of("load").detail === Statuses.of("load").fields.one
          && Statuses.of("memory").meter > 0 && Statuses.of("memory").meter < 1 && Statuses.of("memory").detail === Math.round(Statuses.of("memory").meter * 100) + "%"
      },
      {
        name: "pinned items keep their digits, dimmed while absent; the rest follow",
        until: () => JSON.stringify(menu.body.numbered("devices", [{ match: "b-*", desc: "Bee" }, { match: "z-*", desc: "Zed" }])
          .map(item => [item.key, item.desc, item.enabled !== false])) === '[["1","Bee",true],["2","Zed",false],["3","a-1",true]]'
      },
      {
        name: "an action brings its icon and pairing, and dims with nothing to act on",
        until: () => {
          const [play, track, awake] = menu.body.itemsOf({ kind: "entry", entry: { submenu: [
            { key: "p", desc: "Play", action: "playPause" },
            { key: ["Left", "Right"], desc: "Track", action: "track", icon: "T" },
            { key: "k", desc: "Keep awake", action: "keepAwake" }
          ] } });
          return play.enabled === false && play.icon === Glyphs.playPause && track.paired && track.icon === "T" && awake.enabled && !awake.active;
        }
      },
      {
        name: "keep awake's enable turns it on whatever it was, where toggle would flip it",
        until: () => {
          KeepAwake.enable();
          KeepAwake.enable();
          const on = KeepAwake.enabled;
          KeepAwake.toggle();
          return on && !KeepAwake.enabled;
        }
      },
      {
        name: "an entry's action may be one of the plugin its level lists, its icon and value as a built-in one's; a name the plugin lacks dims",
        until: () => {
          const plugin = Plugins.get("devices");
          if (!plugin) return false;
          let ran = 0;
          plugin.actions = { flip: { icon: () => Glyphs.search, detail: () => "on", available: () => true, run: () => ran++ } };
          menu.hide();
          menu.push({ kind: "entry", entry: { list: "devices", submenu: [{ key: "f", desc: "Flip", action: "flip" }, { key: "g", desc: "Gone", action: "gone" }] } });
          const [flip, gone] = menu.body.actions;
          menu.dispatch("f");
          menu.hide();
          plugin.actions = {};
          return flip.icon === Glyphs.search && flip.detail === "on" && flip.enabled && !gone.enabled && ran === 1;
        }
      },
      {
        name: "a plugin's empty list says why, in its words",
        start: () => menu.push({ kind: "entry", entry: { list: "nothing" } }),
        until: () => menu.body.emptyText === "Nothing found"
      },
      {
        name: "an empty list's words sit where a row's label would, the body as tall as one row",
        timeout: 5000,
        until: () => {
          const words = root.findIn(bodyView, child => child instanceof Label && child.text === "Nothing found");
          return words?.visible && words.height === Metrics.row && words.verticalAlignment === Text.AlignVCenter && bodyView.implicitHeight === Metrics.row;
        }
      },
      {
        name: "a plugin's empty list that gives no reason says the one Words gives every such list",
        start: () => menu.push({ kind: "entry", entry: { list: "unexplained" } }),
        until: () => menu.body.emptyText === Words.emptyList && Words.emptyList === "No items"
      },
      {
        name: "a hidden label takes its tone at once, so a surface opens on it settled",
        timeout: 0,
        start: () => {
          easedLabel.visible = false;
          easedLabel.tone = "alert";
        },
        until: () => Qt.colorEqual(easedLabel.color, Tone.color("alert"))
      },
      {
        name: "choices draw in theme.raised at the surface's opacity, their outline unchanged, unset the background",
        until: () => {
          const flat = Qt.colorEqual(Config.colors.raised, Config.colors.background) && Qt.colorEqual(choicesSurface.color, flatSurface.color)
            && Qt.colorEqual(flatSurface.color, Qt.alpha(Config.colors.background, Config.theme.surfaceOpacity));
          Config.theme.raised = "#123456";
          const lifted = Qt.colorEqual(choicesSurface.color, Qt.alpha("#123456", Config.theme.surfaceOpacity))
            && Qt.colorEqual(choicesSurface.border.color, flatSurface.border.color) && choicesSurface.radius === flatSurface.radius;
          Config.theme.raised = "";
          return flat && lifted;
        }
      },
      {
        name: "a tip shows once the pointer rests",
        start: () => tip.wanted = true,
        until: () => tip.opacity === 1
      },
      {
        name: "a tip whose surface hides is gone at once, not fading out unseen",
        timeout: 0,
        start: () => {
          tipHost.visible = false;
          tip.wanted = false;
        },
        until: () => tip.opacity === 0
      },
      {
        name: "a row cut to fit shows it whole in its tip while the cursor is on it, over its neighbours, nothing moving",
        start: () => {
          filledRow.width = 120;
          filledRow.item = { key: "1", desc: root.neighbour, icon: Glyphs.search, current: true };
        },
        until: () => {
          const shown = root.findIn(filledRow, child => child instanceof Tip);
          return filledRow.cut && shown?.text === root.neighbour && shown.opacity === 1 && filledRow.width === 120 && filledRow.implicitHeight === Metrics.row;
        }
      },
      {
        name: "a cut row the cursor leaves hides its tip",
        start: () => filledRow.item = { key: "1", desc: root.neighbour, icon: Glyphs.search },
        until: () => root.findIn(filledRow, child => child instanceof Tip)?.opacity === 0
      },
      {
        name: "a row shown whole has no tip under the cursor",
        start: () => {
          filledRow.width = filledRow.implicitWidth;
          filledRow.item = { key: "1", desc: "x", icon: Glyphs.search, current: true };
        },
        until: () => !filledRow.cut && root.tipOf(filledRow) === ""
      },
      {
        name: "a row's long label gives way to its detail, which stays whole",
        start: () => {
          filledRow.width = 240;
          filledRow.item = { key: "1", desc: root.neighbour, detail: "tomorrow", icon: Glyphs.search };
        },
        until: () => {
          const labels = root.findAll(filledRow, child => child instanceof Label && child.visible);
          const whole = labels.some(label => label.text === "tomorrow" && !label.truncated) && labels.some(label => label.text === root.neighbour && label.truncated);
          if (whole) filledRow.item = { key: "1", desc: "x", icon: Glyphs.search };
          return whole;
        }
      },
      {
        name: "a plugin's tooltip is its status's hover text on a bar and a row, over the one either gives, on several lines",
        start: () => {
          barItem.item = { desc: "T", icon: Glyphs.search, status: "tooltipped" };
          pinRow.item = { key: "t", desc: "T", status: "tooltipped" };
        },
        until: () => root.tipOf(barItem) === "one\ntwo" && root.tipOf(pinRow) === "one\ntwo"
      },
      {
        name: "a part of a wheel notch is dropped as its surface hides",
        start: () => {
          wheel.delta = 60;
          wheel.visible = false;
        },
        until: () => wheel.delta === 0
      },
      {
        name: "a line on the socket runs its call with the rest of the line, answers it and closes",
        start: () => caller.connected = true,
        until: () => root.socketPressed === "a 2" && root.socketAnswer === "true" && !caller.connected
      },
      {
        name: "the bundled client sends its arguments as one line and prints the answer",
        start: () => send.run(["menu", "press", "b", "3"]),
        until: () => send.code === 0 && send.output === "true\n" && root.socketPressed === "b 3"
      },
      {
        name: "the bundled client says so and fails when no shell listens",
        start: () => send.run(["menu", "press", "b", "3"], { WAYLAND_DISPLAY: "nowhere" }),
        until: () => send.code === 1 && send.output.startsWith("quick-key-send: no quick-key listens on ")
      },
      {
        name: "the bundled client refuses a socket path too long for Unix",
        start: () => send.run(["menu", "press", "b", "3"], { XDG_RUNTIME_DIR: "/" + "x".repeat(120) }),
        until: () => send.code === 2 && send.output.startsWith("quick-key-send: the socket's path is too long")
      },
      {
        name: "the bundled client fails with no XDG_RUNTIME_DIR, never guessing a folder",
        start: () => send.run(["menu", "press", "b", "3"], { XDG_RUNTIME_DIR: "" }),
        until: () => send.code === 2 && send.output.startsWith("quick-key-send: XDG_RUNTIME_DIR is unset")
      },
      {
        name: "a call that throws is answered with its error, and the client fails with it",
        start: () => send.run(["menu", "broken"]),
        until: () => send.code === 1 && send.output === "quick-key-send: no menu\n"
      },
      {
        name: "a second shell on the display leaves the socket to the first",
        start: () => {
          root.socketAnswer = "";
          second.active = true;
        },
        until: () => {
          // Asked once the second has had time to take the socket, which it must not.
          if (suite.waited < 1000) return false;
          if (!root.asked) {
            root.asked = true;
            caller.connected = true;
          }
          return root.socketAnswer === "true";
        }
      }
    ]
  }

  SocketTrigger {
    id: trigger
    targets: ({
        menu: {
          press: path => {
            root.socketPressed = path;
            return true;
          },
          broken: () => {
            throw new Error("no menu");
          }
        }
      })
  }

  // A binding's client: a line once connected, then the answer.
  Socket {
    id: caller
    path: trigger.path
    onConnectedChanged: if (connected) {
      write("menu press a 2\n");
      flush();
    }
    parser: SplitParser {
      onRead: line => root.socketAnswer = line
    }
  }

  // As a binding spawns it.
  Process {
    id: send
    property string output: ""
    property int code: -1

    function run(args, env = {}) {
      code = -1;
      output = "";
      command = ["quick-key-send"].concat(args);
      environment = env;
      running = true;
    }

    stdout: StdioCollector {
      onStreamFinished: send.output = text
    }
    stderr: StdioCollector {
      onStreamFinished: if (text) send.output = text
    }
    onExited: code => send.code = code
  }

  // A second shell on the same display.
  LazyLoader {
    id: second
    active: false

    SocketTrigger {
      targets: ({})
    }
  }
}
