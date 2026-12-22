import QtQuick
import Quickshell
import qs
import qs.builtins
import qs.services
import qs.ui
import qs.widgets.menu

Fixture {
  id: root

  property var watched: []
  // Of the plugin whose watch repeats its line.
  property int repeats: 0

  // Where the pop-up (Osd, which needs a session) settles.
  property string brightnessAtReady: ""
  readonly property bool brightnessReady: Statuses.of("brightness").ready
  onBrightnessReadyChanged: if (brightnessReady) brightnessAtReady = JSON.stringify([Brightness.percentage, Brightness.lit])

  CommandProcess {
    id: complainer
    command: ["sh", "-c", "echo bad >&2; exit 3"]
  }

  Suite {
    id: suite
    cases: [
      {
        name: "a plugin with static items is not ready until its source reports, so it never pops up at start",
        // On a loaded machine the config may load after the first check; the source reports three seconds after it does.
        timeout: 2000,
        until: () => Plugins.get("unread")?.items.length === 2 && !Statuses.of("unread").ready
      },
      {
        name: "without niri, the outputs are read as the shell starts, before the menu first opens, so brightness can pop up",
        // The read is a command the shell started, which a loaded machine may not have answered by the first check.
        timeout: 5000,
        until: () => Compositor.enabled.length > 0
      },
      {
        name: "brightness is not ready on its maximum alone, before its level is read",
        timeout: 5000,
        until: () => Brightness.present && Compositor.read && !Statuses.of("brightness").ready
      },
      {
        name: "brightness turns ready with its level read and its panel lit, so the pop-up takes its look at start as state, not a change",
        // Moved in whole, as sysfs never shows the file empty: `>` would, and a load then would make it ready at 0.
        start: () => Quickshell.execDetached(["sh", "-c", "echo 40 > \"$XDG_RUNTIME_DIR/backlight.tmp\" && mv \"$XDG_RUNTIME_DIR/backlight.tmp\" \"$XDG_RUNTIME_DIR/backlight\""]),
        until: () => root.brightnessAtReady === "[40,true]"
      },
      {
        name: "brightness concerns its panel's output, where its pop-up shows; the volume concerns none, so it shows on the focused one",
        until: () => Statuses.of("brightness").output === Brightness.panel && Statuses.of("sink").output === "" && Statuses.of("lastLine").output === ""
      },
      {
        name: "a built-in pair's keys with Ctrl step by 1, its keys alone by its step",
        start: () => {
          menu.push({ kind: "entry", entry: { submenu: [{ key: ["Left", "Right"], desc: "Brightness", action: "brightness" }] } });
          menu.dispatch("Ctrl+Right");
        },
        until: () => Brightness.percentage === 41
      },
      {
        name: "after a fine step, the pair's own key steps by brightness.step",
        start: () => menu.dispatch("Right"),
        until: () => Brightness.percentage === 46
      },
      {
        name: "back down by the step, then by 1 with Ctrl",
        start: () => menu.dispatch("Left") && menu.dispatch("Ctrl+Left"),
        until: () => {
          if (Brightness.percentage !== 40) return false;
          menu.hide();
          return true;
        }
      },
      {
        name: "a watch that ends takes its work with it, and leaves its result to be seen, as Rex has it",
        until: () => Plugins.get("finisher")?.phase === "done" && Plugins.get("finisher").text === "built" && !Plugins.get("finisher").busy
          && Plugins.get("worker")?.phase === "idle" && Plugins.get("worker").text === ""
      },
      {
        name: "a phase it does not know is idle",
        until: () => Plugins.get("later")?.phase === "idle" && !Plugins.get("later").busy
      },
      {
        name: "with its daemon on the bus, power profiles are offered: the ones the machine has, the one in use lit",
        timeout: 5000,
        until: () => Power.profilesPresent && Power.profiles.join() === "power-saver,balanced" && Power.profile === "balanced" && Actions.builtin.powerProfile.available()
          && Lists.items("powerProfiles").map(item => item.desc + (item.active ? "*" : "")).join() === "Power saver,Balanced*"
      },
      {
        name: "a battery warns as its charge falls to low or critical, once each, and never as it rises; plugging in or out is its pop-up's change",
        until: () => Power.warns("normal", "low") === "low" && Power.warns("low", "critical") === "critical" && Power.warns("normal", "critical") === "critical"
          && Power.warns("critical", "low") === "" && Power.warns("low", "normal") === "" && Power.warns("low", "low") === "" && typeof Statuses.builtin.battery.change === "function"
      },
      {
        name: "a command that fails keeps its last word on stderr, which it logs",
        start: () => complainer.running = true,
        until: () => !complainer.running && complainer.complaint === "bad"
      },
      {
        name: "a read command's last line is its state, plain text its text",
        until: () => Plugins.get("lastLine")?.text === "second"
      },
      {
        name: "a line's percentage is the meter a row and the pop-up draw, as brightness's, held to 100; without one, none",
        until: () => Statuses.of("dimmer").meter === 0.45 && Statuses.of("dimmer").popup === "45%" && Statuses.of("overfull").meter === 1
          && Statuses.of("lastLine").meter === -1
      },
      {
        name: "niriMinimap loads and, off niri, leaves the bar",
        until: () => Plugins.get("niriMinimap")?.barView === "MinimapBar.qml" && !Statuses.shown({ status: "niriMinimap" })
      },
      {
        name: "colorScheme takes the scheme as gsettings gets it, quoted: light, unlit, its glyph alone",
        timeout: 5000,
        until: () => suite.waited >= 500 && Plugins.get("colorScheme")?.scheme === "default" && !Plugins.get("colorScheme").active
          && Statuses.of("colorScheme").glyph === Glyphs.lightScheme && Statuses.of("colorScheme").popup === ""
      },
      {
        name: "a click sets it dark, which the watch reports as gsettings monitor does, lighting it",
        start: () => Plugins.get("colorScheme").activate(),
        until: () => Plugins.get("colorScheme").scheme === "prefer-dark" && Statuses.of("colorScheme").active
          && Statuses.of("colorScheme").glyph === Glyphs.darkScheme && Statuses.of("colorScheme").fields.scheme === "prefer-dark"
      },
      {
        name: "and again sets it back to the default",
        start: () => Plugins.get("colorScheme").activate(),
        until: () => Plugins.get("colorScheme").scheme === "default" && !Statuses.of("colorScheme").active
      },
      {
        name: "a watch's state clears when it exits",
        until: () => root.watched.slice(0, 2).join() === "up,"
      },
      {
        name: "a line the same as the last changes nothing",
        timeout: 5000,
        until: () => suite.waited >= 1000 && Plugins.get("repeated")?.text === "same" && root.repeats === 1
      },
      {
        name: "a file is read once it appears",
        start: () => Quickshell.execDetached(["sh", "-c", "echo '{\"value\":\"/walls/sunset.jpg\",\"text\":\"sunset\"}' > \"$XDG_RUNTIME_DIR/wallpaper\""]),
        until: () => Plugins.get("wallpaper")?.text === "sunset"
      },
      {
        name: "a script to stand for a title",
        start: () => Quickshell.execDetached(["sh", "-c", 'printf "#!/bin/sh\\necho ran > \\"$XDG_RUNTIME_DIR/ran\\"\\n" > "$XDG_RUNTIME_DIR/ran.sh.tmp"; chmod +x "$XDG_RUNTIME_DIR/ran.sh.tmp"; mv "$XDG_RUNTIME_DIR/ran.sh.tmp" "$XDG_RUNTIME_DIR/ran.sh"']),
        until: () => (Plugins.get("script")?.text ?? "") !== ""
      },
      {
        name: "a tasks command left unset fails, never running the title it is given",
        start: () => Plugins.get("bare").submit(Quickshell.env("XDG_RUNTIME_DIR") + "/ran.sh"),
        until: () => suite.waited >= 1500 && Plugins.get("bare").failure !== "" && Plugins.get("ran")?.text !== "ran"
      },
      {
        name: "a command ending in a newline, as a multi-line Nix string does, takes its arguments as arguments, never running the first",
        start: () => Commands.run("true\n", Quickshell.env("XDG_RUNTIME_DIR") + "/ran.sh"),
        until: () => suite.waited >= 1500 && Plugins.get("ran")?.text !== "ran"
      },
      {
        name: "an empty command fails, never running its first argument, whoever runs it (brightness.set unset)",
        start: () => Quickshell.execDetached(Commands.line("", Quickshell.env("XDG_RUNTIME_DIR") + "/ran.sh")),
        until: () => suite.waited >= 1500 && Plugins.get("ran")?.text !== "ran"
      },
      {
        name: "a plugin in the user's folder loads",
        until: () => Plugins.get("custom")?.text === "from the user's folder"
      },
      {
        name: "a plugin in a folder of its own loads, its views created with it",
        until: () => Plugins.get("folded")?.text === "from its folder"
      },
      {
        name: "a plugin's settings are its Settings.qml, set from config.json over its defaults",
        until: () => Plugins.get("folded")?.settings.greeting === "hi" && Plugins.get("folded").settings.count === 3 && !("unknown" in Plugins.get("folded").settings)
      },
      {
        name: "a plugin that fails to load is left out",
        until: () => Plugins.get("broken") === null && Plugins.get("lastLine") !== null
      },
      {
        name: "show gives a value its look",
        until: () => Plugins.get("paused")?.icon === "B" && Plugins.get("paused").tone === "alert" && Plugins.get("paused").active
      },
      {
        name: "a line's alt, as Waybar's, is its value for show and items, and the state's; value wins over it",
        until: () => Plugins.get("alternate")?.icon === "M" && Plugins.get("alternate").detail === "d" && Plugins.get("alternate").text === "t"
          && Plugins.get("alternate").state.value === "muted" && (Plugins.get("valued")?.items ?? []).map(item => item.active).join() === "true,false"
      },
      {
        name: "a line's and an item's class, as Waybar's, a word or a list, its first known word their tone, critical in alert; unknown words draw normal",
        until: () => Plugins.get("classed")?.tone === "warning" && Lists.items("classed").map(item => item.tone).join() === "alert,"
      },
      {
        name: "a line's own fields win over the look show gives its value",
        until: () => Plugins.get("override")?.text === "live" && Plugins.get("override").detail === "d"
      },
      {
        name: "static items light by value, dim unless enabled, and give the status its label and icon",
        until: () => JSON.stringify((Plugins.get("layouts")?.items ?? []).map(item => [item.id, item.active, item.enabled])) === '[["a",false,true],["b",true,true],["c",false,false]]'
          && Plugins.get("layouts").text === "B" && Plugins.get("layouts").icon === "I"
      },
      {
        name: "a plugin item's dot reaches its row, as a calendar's does; one without shows none",
        until: () => Lists.items("layouts").map(item => item.dot).join() === "#33b679,,"
      },
      {
        name: "a theme file sets the raised colour and the config the border, each written as CSS writes it, its alpha last",
        until: () => Qt.colorEqual(Config.colors.raised, "#80123456") && Qt.colorEqual(Config.colors.border, "#40abcdef")
      },
      {
        name: "any plugin takes a title, else its name",
        until: () => Plugins.get("lastLine").title === "Last" && Plugins.get("watcher").title === "watcher"
      },
      {
        name: "any plugin takes an icon",
        until: () => Plugins.get("watcher").icon === "W"
      },
      {
        name: "any plugin runs its activate",
        start: () => Plugins.get("lastLine").activate(),
        until: () => Plugins.get("activated")?.text === "on"
      },
      {
        name: "a click on a plugin read on demand reads it again once its command ends",
        start: () => Plugins.get("clicked").activate(),
        until: () => Plugins.get("clicked").text === "yes"
      },
      {
        name: "a choice made while another runs is not dropped",
        start: () => {
          Plugins.get("chooser").select("a");
          Plugins.get("chooser").select("b");
          Plugins.get("chooser").select("c");
        },
        until: () => Plugins.get("choseA").text === "picked" && Plugins.get("choseB").text === "picked" && Plugins.get("choseC").text === "picked"
      }
    ]
  }

  Connections {
    target: Plugins.get("watcher")
    function onTextChanged() {
      root.watched = root.watched.concat([target.text]);
    }
  }

  Connections {
    target: Plugins.get("repeated")
    function onStateChanged() {
      root.repeats++;
    }
  }
}
