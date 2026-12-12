import QtQuick
import Quickshell
import qs
import qs.builtins
import qs.services
import qs.ui
import qs.widgets.menu
import "widgets/menu/fit.js" as Fit
import "ui/places.js" as Places

// qs.ui is imported for the shipped plugins.
ShellRoot {
  id: root

  property var watched: []
  // Of the plugin whose watch repeats its line.
  property int repeats: 0
  // The minute the timed task was last written as due.
  property string dueMinute: ""
  property string rows: ""
  // The rows shown as an add is sent.
  property int shownRows: 0
  // After a burst of presses; null outside it.
  property var burst: null
  // The entries and the body's height as an action's choices open over it; null before.
  property var heldFrom: null
  // When the case's first tick was pressed, whether its task left before two seconds, and whether its second press has run.
  property bool leftEarly: false
  property real tickedAt: 0
  property bool pressedTwice: false

  // Where the pop-up (Osd, which needs a session) settles.
  property string brightnessAtReady: ""
  readonly property bool brightnessReady: Statuses.of("brightness").ready
  onBrightnessReadyChanged: if (brightnessReady) brightnessAtReady = JSON.stringify([Brightness.percentage, Brightness.lit])

  // Its `set` is `true`, so a write is the level asked for.
  MenuModel {
    id: menu
  }

  // The body as the menu draws it, so a case reads its height.
  FloatingWindow {
    implicitWidth: 600
    implicitHeight: 400

    MenuBody {
      id: bodyView
      width: 600
      menu: menu
      level: menu.body
    }
  }

  CommandProcess {
    id: complainer
    command: ["sh", "-c", "echo bad >&2; exit 3"]
  }

  Suite {
    id: suite

    cases: [
      {
        name: "a plugin with static items is not ready until its source reports, so it never pops up at start",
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
        name: "tasks list by due, undated last, done ones in place until the menu opens, a late one in warning with an alarm, a priority as its glyph and a list's colour as a swatch; the status counts the late ones when there are any, else the open ones due by today, and names the most urgent as a field",
        start: () => root.tasks("write", "", Plugins.get("tasks").now),
        until: () => {
          const tasks = Plugins.get("tasks");
          const item = id => (tasks?.items ?? []).find(item => item.id === id);
          // Written again should the minute turn before it is read, so the task due now is not late yet.
          // Due at the Clock's minute, not the script's `date`: the Clock's timer may turn the minute a moment early.
          if (tasks.tasks.some(task => task.id === "b" && task.due !== tasks.now) && root.dueMinute !== tasks.now) {
            root.dueMinute = tasks.now;
            root.tasks("write", "", tasks.now);
          }
          return tasks.items.map(item => item.id).join() === "a,e,f,b,c,d" && tasks.text === "" && tasks.fields.title === "Late" && tasks.detail === "1"
            && tasks.tone === "warning" && item("e").done && item("e").icon === Glyphs.checkboxChecked
            && ["a", "e", "f", "c", "d"].map(id => item(id).class).join() === "warning,,,," && item("e").glyphs.length === 0
            && JSON.stringify(item("a").glyphs) === JSON.stringify([Glyphs.late]) && item("b").glyphs[0] === Glyphs.priorities.high
            && item("a").swatch === "#4285f4" && item("d").swatch === "";
        }
      },
      {
        name: "a task done as the menu opens is hidden for the visit, off the rows and still in the list, after the open ones",
        start: () => Plugins.get("tasks").refresh(),
        until: () => Plugins.get("tasks").items.find(item => item.id === "e").hidden && !Plugins.get("tasks").items.find(item => item.id === "a").hidden
          && Plugins.get("tasks").items.map(item => item.id).join() === "a,f,b,c,d,e"
      },
      {
        name: "the sort action picks due, priority (none last), title or list, the done ones last under each, the one in use its value; completed hidden, shown or only the done ones, each with when it was done",
        until: () => {
          const tasks = Plugins.get("tasks");
          Kept.set("tasks.sort", "due");
          Kept.set("tasks.completed", "hidden");
          const ids = () => tasks.items.map(item => item.id).join();
          const shown = () => tasks.items.filter(item => !item.hidden).map(item => item.id).join();
          const sorts = [];
          for (const id of ["priority", "title", "list", "due"]) {
            tasks.actions.sort.choose(id);
            sorts.push(tasks.actions.sort.detail() + " " + ids() + " " + tasks.fields.title);
          }
          const shows = [];
          const details = [];
          for (const id of ["shown", "only", "hidden"]) {
            tasks.actions.completed.choose(id);
            shows.push(tasks.completed + " " + shown());
            details.push(tasks.items.find(item => item.id === "e").detail);
          }
          return sorts.join() === "by priority b,a,f,c,d,e Late,by title a,c,b,f,d,e Late,by list f,b,d,a,c,e Late,by due date a,f,b,c,d,e Late"
            && shows.join() === "shown a,f,b,c,d,e,only e,hidden a,f,b,c,d" && details.join() === "yesterday," + Clock.time(new Date(2000, 0, 1, 9, 0)) + ",yesterday"
            && tasks.actions.completed.icon() === tasks.settings.completedIcons.hidden && tasks.actions.sort.icon() === tasks.settings.sortIcons.due;
        }
      },
      {
        name: "the done ones' choices read alone, the action's detail still the one in use, all held from the start, so a pick moves nothing after it",
        until: () => {
          const done = Plugins.get("tasks").actions.completed;
          Kept.set("tasks.completed", "hidden");
          const choices = done.choices();
          return choices.map(choice => choice.desc).join() === "Hide done,Show done,Only done" && done.detail() === "hidden"
            && Fit.details(done.detail(), choices).join() === "hidden,shown,only";
        }
      },
      {
        name: "an action with choices opens them on digits in one column, the one in use active and marked; a digit picks one and steps back, so a key path picks the same every time",
        until: () => {
          const tasks = Plugins.get("tasks");
          const entries = Config.menu.entries;
          Kept.set("tasks.sort", "due");
          Config.menu.entries = [{ key: "k", desc: "Tasks", list: "tasks", submenu: [{ key: "s", desc: "Sort...", action: "sort" }] }];
          menu.press("k s");
          const rows = menu.choices.bodyActions;
          const opened = menu.level?.kind === "choices" && menu.bar.slots.left[0]?.desc === "Sort..." && menu.choices.columns === 1 && tasks.actions.sort.choices()[0].active === true
            && rows.map(row => row.key + " " + row.desc).join() === "1 By due date,2 By priority,3 By title,4 By list"
            && rows[0].active && rows[0].glyphs.join() === Glyphs.check && !rows[1].active && rows[1].glyphs.length === 0;
          menu.dispatch("2");
          const back = menu.level?.entry?.list === "tasks" && tasks.sort === "priority";
          menu.hide();
          const paths = [];
          for (let i = 0; i < 2; i++) {
            menu.press("k s 3");
            paths.push(tasks.sort + " " + menu.open);
          }
          Config.menu.entries = entries;
          Kept.set("tasks.sort", "due");
          return opened && back && paths.join() === "title false,title false";
        }
      },
      {
        name: "over IPC, an action with choices takes the id after its name; a missing or unknown one is refused, saying which there are",
        until: () => {
          const tasks = Plugins.get("tasks");
          Kept.set("tasks.sort", "due");
          const picked = tasks.callAction("sort priority") === "" && tasks.sort === "priority";
          const missing = tasks.callAction("sort");
          const unknown = tasks.callAction("sort size");
          const kept = tasks.sort === "priority";
          Kept.set("tasks.sort", "due");
          return picked && kept && missing === "sort needs a choice; one of due, priority, title, list" && unknown === "no such choice: size; one of due, priority, title, list";
        }
      },
      {
        name: "the tasks show the sort or done choice under the cursor at once, never kept; ESC or closing the menu puts back the one in use, a digit saves it",
        until: () => {
          const tasks = Plugins.get("tasks");
          const entries = Config.menu.entries;
          Kept.set("tasks.sort", "due");
          Kept.set("tasks.completed", "hidden");
          Config.menu.entries = [{ key: "k", desc: "Tasks", list: "tasks", submenu: [{ key: "s", desc: "Sort...", action: "sort" }, { key: "d", desc: "Done...", action: "completed" }] }];
          const shown = () => tasks.items.filter(item => !item.hidden).map(item => item.id).join();
          const saved = () => Kept.value("tasks.sort") + " " + Kept.value("tasks.completed");
          menu.press("k s");
          menu.dispatch("Down");
          const previewed = shown() === "b,a,f,c,d" && saved() === "due hidden" && menu.choices.bodyActions[0].active;
          menu.dispatch("Escape");
          const escaped = shown() === "a,f,b,c,d" && saved() === "due hidden";
          menu.press("k s");
          menu.dispatch("Down");
          menu.dispatch("2");
          const picked = shown() === "b,a,f,c,d" && saved() === "priority hidden" && menu.open;
          menu.dispatch("d");
          menu.dispatch("Down");
          const done = shown() === "b,a,f,c,d,e" && saved() === "priority hidden";
          menu.hide();
          const closed = shown() === "b,a,f,c,d" && saved() === "priority hidden";
          if (!previewed || !escaped || !picked || !done || !closed) console.info("# " + [previewed, escaped, picked, done, closed, shown(), saved()].join(" | "));
          Config.menu.entries = entries;
          Kept.set("tasks.sort", "due");
          return previewed && escaped && picked && done && closed;
        }
      },
      {
        name: "in an action's choices, the first arrow moves from the one in use",
        until: () => {
          const entries = Config.menu.entries;
          Kept.set("tasks.sort", "priority");
          Config.menu.entries = [{ key: "k", desc: "Tasks", list: "tasks", submenu: [{ key: "s", desc: "Sort...", action: "sort" }] }];
          menu.press("k s");
          const down = menu.dispatch("Down") && menu.choices.cursorItem?.desc === "By title";
          menu.hide();
          menu.press("k s");
          const up = menu.dispatch("Up") && menu.choices.cursorItem?.desc === "By due date";
          menu.hide();
          Config.menu.entries = entries;
          Kept.set("tasks.sort", "due");
          return down && up;
        }
      },
      {
        name: "an entry with cycle steps its action's choices on each press, past the last to the first, as a run",
        until: () => {
          const tasks = Plugins.get("tasks");
          const entries = Config.menu.entries;
          Kept.set("tasks.sort", "due");
          Config.menu.entries = [{ key: "k", desc: "Tasks", list: "tasks", submenu: [{ key: "s", desc: "Sort", action: "sort", cycle: true }] }];
          menu.show();
          menu.dispatch("k");
          menu.dispatch("s");
          const stepped = tasks.sort === "priority" && menu.level?.entry?.list === "tasks";
          menu.hide();
          Kept.set("tasks.sort", "list");
          menu.press("k s");
          const wrapped = tasks.sort === "due" && !menu.open;
          Config.menu.entries = entries;
          Kept.set("tasks.sort", "due");
          return stepped && wrapped;
        }
      },
      {
        name: "power profiles cycle on a press unless the entry sets cycle false, which opens them as choices, the one in use marked",
        until: () => {
          const entries = Config.menu.entries;
          Config.menu.entries = [{ key: "p", desc: "Power...", action: "powerProfile", cycle: false }];
          menu.show();
          menu.dispatch("p");
          const rows = menu.choices.bodyActions;
          const opened = menu.level?.kind === "choices" && menu.bar.slots.left[0]?.desc === "Power..." && rows.map(row => row.key + " " + row.desc).join() === "1 Power saver,2 Balanced"
            && !rows[0].active && rows[1].active && rows[1].glyphs.join() === Glyphs.check;
          menu.hide();
          Config.menu.entries = entries;
          return opened && Actions.builtin.powerProfile.cycle === true;
        }
      },
      {
        // Here, not in the menu's suites, whose config has no power profiles to offer.
        name: "a top-level action's shortcut opens its choices, and pressed again closes them",
        until: () => {
          const entries = Config.menu.entries;
          Config.menu.entries = [{ key: "p", desc: "Power...", action: "powerProfile", cycle: false }];
          menu.hide();
          menu.toggleEntry("p");
          const opened = menu.open && menu.level?.kind === "choices";
          menu.toggleEntry("p");
          const closed = !menu.open;
          menu.hide();
          Config.menu.entries = entries;
          return opened && closed;
        }
      },
      {
        name: "an action whose choices are none dims and opens nothing, as one with nothing to act on",
        until: () => {
          const custom = Plugins.get("custom");
          const entries = Config.menu.entries;
          Config.menu.entries = [{ key: "c", desc: "Custom", list: "custom", submenu: [{ key: "p", desc: "Pick...", action: "pick" }] }];
          custom.count = 0;
          menu.press("c p");
          const row = menu.body.items.find(item => item.key === "p");
          const dimmed = row?.enabled === false && menu.level?.entry?.list === "custom";
          menu.hide();
          custom.count = 3;
          menu.press("c");
          const lit = menu.body.items.find(item => item.key === "p")?.enabled === true;
          menu.hide();
          Config.menu.entries = entries;
          return dimmed && lit;
        }
      },
      {
        name: "an action's choices show the first nine, warned of once; one in use past them shows beside the title",
        until: () => {
          const custom = Plugins.get("custom");
          const entries = Config.menu.entries;
          Config.menu.entries = [{ key: "c", desc: "Custom", list: "custom", submenu: [{ key: "p", desc: "Pick...", action: "pick" }] }];
          custom.count = 40;
          custom.picked = "c35";
          menu.press("c p");
          const past = menu.choices.bodyActions.length === 9 && menu.bar.slots.left[0]?.desc === "Pick... c35";
          const warnedOnce = !menu.warnsChoices("plugin custom", "pick", 40);
          menu.hide();
          custom.picked = "c2";
          menu.press("c p");
          const within = menu.bar.slots.left[0]?.desc === "Pick..." && menu.choices.bodyActions[1].active;
          menu.hide();
          custom.count = 3;
          custom.picked = "c1";
          Config.menu.entries = entries;
          return past && warnedOnce && within;
        }
      },
      {
        name: "an action's choices follow it while open, the one in use marked anew and the title naming it past nine, and show an item's fields, its dot too",
        until: () => {
          const custom = Plugins.get("custom");
          const entries = Config.menu.entries;
          Config.menu.entries = [{ key: "c", desc: "Custom", list: "custom", submenu: [{ key: "p", desc: "Pick...", action: "pick" }] }];
          menu.press("c p");
          const dot = menu.choices.bodyActions.map(row => row.dot).join() === "#33b679,,";
          custom.picked = "c3";
          const followed = !menu.choices.bodyActions[0].active && menu.choices.bodyActions[2].active && menu.choices.bodyActions[2].glyphs.join() === Glyphs.check;
          custom.count = 12;
          custom.picked = "c11";
          const titled = menu.bar.slots.left[0]?.desc === "Pick... c11";
          menu.hide();
          custom.count = 3;
          custom.picked = "c1";
          Config.menu.entries = entries;
          return dot && followed && titled;
        }
      },
      {
        name: "a multiple action's choices toggle: a digit flips one and stays, each row a checkbox by whether it is on, with its dot; cycle opens them still, warned of once, and IPC flips one",
        until: () => {
          const custom = Plugins.get("custom");
          const entries = Config.menu.entries;
          Config.menu.entries = [{ key: "c", desc: "Custom", list: "custom", submenu: [{ key: "t", desc: "Toggle...", action: "toggle", cycle: true }] }];
          menu.press("c t");
          const rows = () => menu.choices.bodyActions.map(row => [row.key, row.icon === Glyphs.checkboxChecked ? "on" : row.icon === Glyphs.checkbox ? "off" : "?", row.dot, row.active, row.glyphs.length].join(" ")).join();
          const opened = menu.level?.kind === "choices" && rows() === "1 on  false 0,2 off #33b679 false 0,3 off  false 0"
            && menu.warnsCycle("plugin custom", { action: "other", cycle: false }, custom.actions.toggle) && !menu.warnsCycle("plugin custom", menu.level.entry, custom.actions.toggle);
          menu.dispatch("2");
          const stayed = menu.level?.kind === "choices" && custom.on.join() === "t1,t2" && rows().startsWith("1 on  false 0,2 on ");
          menu.dispatch("1");
          const flipped = menu.level?.kind === "choices" && custom.on.join() === "t2";
          menu.hide();
          const ipc = custom.callAction("toggle t3") === "" && custom.on.join() === "t2,t3";
          custom.on = ["t1"];
          Config.menu.entries = entries;
          return opened && stayed && flipped && ipc;
        }
      },
      {
        name: "a pick-one action's preview shows each choice the cursor lands on, by arrow or pointer; ESC or closing tells it null, a pick tells it null then chooses, a key path only chooses",
        until: () => {
          const custom = Plugins.get("custom");
          const entries = Config.menu.entries;
          Config.menu.entries = [{ key: "c", desc: "Custom", list: "custom", submenu: [{ key: "e", desc: "Peek...", action: "peek" }] }];
          const told = steps => {
            custom.peeks = [];
            menu.press("c e");
            steps();
            return custom.peeks.join();
          };
          const escaped = told(() => {
            menu.dispatch("Down");
            menu.hover(menu.choices.bodyActions[2], menu.choices);
            menu.dispatch("Escape");
          });
          const picked = told(() => menu.dispatch("Down") && menu.dispatch("3"));
          const closed = told(() => menu.dispatch("Down") && menu.hide());
          menu.hide();
          custom.peeks = [];
          menu.press("c e 2");
          const path = custom.peeks.join();
          menu.hide();
          custom.peeks = [];
          Config.menu.entries = entries;
          if (escaped !== "preview p2,preview p3,preview null" || picked !== "preview p2,preview null,choose p3" || closed !== "preview p2,preview null" || path !== "choose p2")
            console.info("# " + [escaped, picked, closed, path].join(" | "));
          return escaped === "preview p2,preview p3,preview null" && picked === "preview p2,preview null,choose p3" && closed === "preview p2,preview null" && path === "choose p2";
        }
      },
      {
        name: "an action without a preview keeps its choices as before: the pointer moves no cursor and the arrows pick nothing",
        until: () => {
          const custom = Plugins.get("custom");
          const entries = Config.menu.entries;
          Config.menu.entries = [{ key: "c", desc: "Custom", list: "custom", submenu: [{ key: "p", desc: "Pick...", action: "pick" }] }];
          menu.press("c p");
          menu.dispatch("Down");
          menu.hover(menu.choices.bodyActions[2], menu.choices);
          const kept = menu.choices.cursorItem?.id === "c2" && custom.picked === "c1" && !menu.previewed;
          menu.hide();
          Config.menu.entries = entries;
          return kept;
        }
      },
      {
        name: "the tasks' lists action lists those the file names, in its order with their colours, an empty one too, a digit hiding one everywhere, its status and late count too, the action saying how many show and the empty list that lists are hidden",
        until: () => {
          const tasks = Plugins.get("tasks");
          const entries = Config.menu.entries;
          Config.menu.entries = [{ key: "k", desc: "Tasks", list: "tasks", submenu: [{ key: "l", desc: "Lists...", action: "lists" }] }];
          const listed = tasks.lists.map(list => list.id + " " + list.dot + " " + list.active).join() === "home #ff8c00 true,work #4285f4 true,empty #00ff00 true" && tasks.actions.lists.detail() === "" && tasks.actions.lists.available();
          menu.press("k l");
          menu.dispatch("2");
          const hidden = menu.level?.kind === "choices" && tasks.hiddenLists.join() === "work" && menu.choices.bodyActions[1].icon === Glyphs.checkbox
            && !tasks.items.some(item => item.id === "a" || item.id === "c") && tasks.late.length === 0 && tasks.tone === "" && tasks.fields.title !== "Late"
            && tasks.actions.lists.detail() === "2/3" && menu.bar.slots.left[0]?.desc === "Lists... 2/3";
          menu.dispatch("1");
          menu.dispatch("3");
          const none = tasks.items.length === 0 && tasks.empty === "No tasks in the lists shown";
          menu.dispatch("1");
          menu.dispatch("3");
          menu.dispatch("2");
          const shown = tasks.hiddenLists.length === 0 && tasks.items.some(item => item.id === "a") && tasks.tone === "warning" && tasks.empty === "No tasks";
          menu.hide();
          Config.menu.entries = entries;
          return listed && hidden && none && shown;
        }
      },
      {
        name: "open choices dim the rows beneath without replacing them, so no row's bindings rebuild",
        until: () => {
          const entries = Config.menu.entries;
          Config.menu.entries = [{ key: "k", desc: "Tasks", list: "tasks", submenu: [{ key: "s", desc: "Sort...", action: "sort" }] }];
          menu.press("k");
          const rows = menu.body.rows.filter(row => !row.current);
          menu.dispatch("s");
          const kept = menu.choosing && rows.length > 1 && rows.every(row => menu.body.rows.find(each => each.id === row.id) === row && menu.body.yielded(row));
          menu.hide();
          Config.menu.entries = entries;
          return kept;
        }
      },
      {
        name: "an action's choices hang beside the level they act on, fitted to their labels, which draws on beneath, its digits dimmed and reaching nothing; a pick reorders it and closes them, a toggle shows at once and stays, and ESC gives the cursor back",
        until: () => {
          const tasks = Plugins.get("tasks");
          const entries = Config.menu.entries;
          Kept.set("tasks.sort", "due");
          Config.menu.entries = [{ key: "k", desc: "Tasks", list: "tasks", submenu: [{ key: "s", desc: "Sort...", action: "sort" }, { key: "l", desc: "Lists...", action: "lists" }] }];
          menu.press("k s");
          const ids = () => menu.body.rows.map(row => row.id).join();
          const due = ids();
          const over = menu.layout.join() === "input,choices,body,bar" && menu.focused === menu.choices && menu.body.level?.entry?.list === "tasks"
            && menu.body.rows.length > 1 && menu.body.rows.every(menu.body.yielded) && !menu.choices.bodyActions.some(menu.choices.yielded)
            && menu.choices.width < Math.round(Config.menu.width / 3) && menu.actedOn === "body"
            && root.besideX(2560) === Math.round((2560 - menu.body.width) / 2) + menu.body.width + Config.theme.spacing / 2 && !menu.dispatch("Tab");
          menu.dispatch("2");
          const picked = tasks.sort === "priority" && !menu.choosing && menu.layout.join() === "input,body,bar" && ids() !== due && !menu.body.rows.some(menu.body.yielded);
          menu.dispatch("l");
          menu.dispatch("2");
          const live = menu.choosing && menu.body.rows.length > 0 && !menu.body.rows.some(row => row.id === "a" || row.id === "c");
          menu.dispatch("2");
          menu.dispatch("Escape");
          const back = menu.open && !menu.choosing && menu.focused === menu.body && menu.level?.entry?.list === "tasks" && menu.body.rows.some(row => row.id === "a");
          if (!over || !picked || !live || !back) console.info("# " + [over, picked, live, back, menu.layout.join(), due, ids()].join(" | "));
          menu.hide();
          Config.menu.entries = entries;
          Kept.set("tasks.sort", "due");
          return over && picked && live && back;
        }
      },
      {
        name: "over a docked level, an action's choices hang beside it, the pin and the body beneath keeping their keys dimmed; ESC gives the pin the cursor back, and a key path through it picks the same each time",
        until: () => {
          const tasks = Plugins.get("tasks");
          const entries = Config.menu.entries;
          Kept.set("tasks.sort", "due");
          menu.hide();
          Config.menu.entries = [{ key: "k", desc: "Tasks", list: "tasks", limit: 3, submenu: [{ key: "s", desc: "Sort...", action: "sort" }] }, { key: "a", desc: "Audio", submenu: [] }];
          Config.menu.layout = ["input", { level: "k" }, "body", "bar"];
          menu.show();
          menu.dispatch("k");
          menu.dispatch("s");
          const pin = menu.modelOf("k");
          const over = menu.layout.join() === "input,choices,k,body,bar" && menu.actedOn === "k" && root.besideX(2560) > 0
            && menu.focused === menu.choices && pin?.rows.length === 3 && pin.rows.every(pin.yielded)
            && menu.body.bodyActions.some(row => row.key === "a" && menu.body.yielded(row)) && !menu.dispatch("a") && menu.choosing;
          menu.dispatch("Escape");
          const back = !menu.choosing && menu.focused === pin && menu.layout.join() === "input,k,body,bar" && !pin.rows.some(pin.yielded);
          menu.hide();
          const paths = [];
          for (let i = 0; i < 2; i++) {
            Kept.set("tasks.sort", "due");
            menu.press("k s 2");
            paths.push(tasks.sort + " " + menu.open);
          }
          if (!over || !back) console.info("# " + [over, back, menu.layout.join()].join(" | "));
          menu.hide();
          Config.menu.layout = ["input", "body", "bar"];
          Config.menu.entries = entries;
          Kept.set("tasks.sort", "due");
          return over && back && paths.join() === "priority false,priority false";
        }
      },
      {
        name: "a docked level's choices opened with the cursor on the body hang beside the pin, and ESC gives the cursor back to the body",
        until: () => {
          const entries = Config.menu.entries;
          Kept.set("tasks.sort", "due");
          menu.hide();
          Config.menu.entries = [{ key: "k", desc: "Tasks", list: "tasks", submenu: [{ key: "s", desc: "Sort...", action: "sort" }] }, { key: "a", desc: "Audio", submenu: [] }];
          Config.menu.layout = ["input", { level: "k" }, "body", "bar"];
          menu.show();
          const opened = menu.focused === menu.body && menu.dispatch("s") && menu.layout.join() === "input,choices,k,body,bar" && menu.actedOn === "k" && root.besideX(2560) > 0;
          menu.dispatch("Escape");
          const back = !menu.choosing && menu.focused === menu.body;
          if (!opened || !back) console.info("# " + [opened, back, menu.layout.join(), menu.focused.island].join(" | "));
          menu.hide();
          Config.menu.layout = ["input", "body", "bar"];
          Config.menu.entries = entries;
          return opened && back;
        }
      },
      {
        name: "on a screen without the room beside the level, an action's choices stack right above it",
        until: () => {
          const entries = Config.menu.entries;
          Config.menu.entries = [{ key: "k", desc: "Tasks", list: "tasks", submenu: [{ key: "s", desc: "Sort...", action: "sort" }] }];
          menu.press("k s");
          const narrow = menu.body.width + 2 * Config.theme.edgeMargin;
          const above = menu.choosing && menu.actedOn === "body" && root.besideX(narrow) === -1 && root.besideX(2560) > 0 && menu.layout.join() === "input,choices,body,bar";
          menu.hide();
          Config.menu.entries = entries;
          return above;
        }
      },
      {
        name: "a row dimmed beneath an action's choices takes no wheel, as it takes no click; with them closed it does",
        until: () => {
          const entries = Config.menu.entries;
          let steps = 0;
          const wheel = () => menu.act(Object.assign({}, menu.body.rows[0], { adjust: () => steps++ }), true, menu.body);
          Config.menu.entries = [{ key: "k", desc: "Tasks", list: "tasks", submenu: [{ key: "s", desc: "Sort...", action: "sort" }] }];
          menu.show();
          menu.dispatch("k");
          menu.dispatch("s");
          const dimmed = menu.choosing && !!menu.body.rows[0] && menu.body.yielded(menu.body.rows[0]);
          wheel();
          const beneath = steps;
          menu.dispatch("Escape");
          wheel();
          if (!dimmed || beneath !== 0 || steps !== 1) console.info("# " + [dimmed, beneath, steps].join(" | "));
          menu.hide();
          Config.menu.entries = entries;
          return dimmed && beneath === 0 && steps === 1;
        }
      },
      {
        name: "the level beneath an action's choices holds its height while they show, others replacing them included, as hiding a list leaves fewer rows",
        until: () => {
          const tasks = Plugins.get("tasks");
          const entries = Config.menu.entries;
          const rest = Config.menu.height ?? 0;
          menu.hide();
          Config.menu.entries = [{ key: "k", desc: "Tasks", list: "tasks", submenu: [{ key: "l", desc: "Lists...", action: "lists" }], bar: { left: [{ key: "o", desc: "Sort...", action: "sort" }] } }];
          menu.show();
          menu.dispatch("k");
          const rows = menu.body.rows.length;
          menu.dispatch("l");
          menu.dispatch("2");
          const held = menu.choosing && rows > rest && menu.body.rows.length < rows && menu.body.minRows === rows && menu.body.minHeight === rows * Metrics.row;
          const replaced = menu.dispatch("Ctrl+o") && menu.choosing && menu.level.entry.action === "sort" && menu.body.minRows === rows;
          menu.dispatch("Escape");
          const released = !menu.choosing && menu.body.minRows === rest;
          if (!held || !replaced || !released) console.info("# " + [held, replaced, released, rows, menu.body.rows.length, menu.body.minRows].join(" | "));
          if (tasks.hiddenLists.includes("work")) tasks.actions.lists.choose("work");
          menu.hide();
          Config.menu.entries = entries;
          return held && replaced && released && tasks.hiddenLists.length === 0;
        }
      },
      {
        name: "the body beneath an action's choices never grows either: previewing done tasks keeps its rows and height, the rest behind a scroll hint, others replacing them holding the same, until they close",
        start: () => {
          root.heldFrom = { entries: Config.menu.entries };
          Kept.set("tasks.completed", "hidden");
          menu.hide();
          Config.menu.entries = [{ key: "k", desc: "Tasks", list: "tasks", submenu: [{ key: "d", desc: "Done...", action: "completed" }],
            bar: { left: [{ key: "o", desc: "Sort...", action: "sort" }] } }];
          menu.show();
          menu.dispatch("k");
        },
        until: () => {
          const rows = menu.body.rows.length;
          if (root.heldFrom.height === undefined) {
            if (rows !== 5 || bodyView.implicitHeight < rows * Metrics.row) return false;
            root.heldFrom.height = bodyView.implicitHeight;
            menu.dispatch("d");
            menu.dispatch("Down");
            return false;
          }
          if (menu.choosing && menu.level.entry.action === "completed") {
            if (rows !== 6 || menu.body.shownRows !== 5 || menu.body.shownFraction !== 5 / 6 || bodyView.implicitHeight !== root.heldFrom.height) return false;
            menu.dispatch("Ctrl+o");
            return false;
          }
          if (menu.choosing) {
            if (menu.level.heldRows !== 5 || bodyView.implicitHeight !== root.heldFrom.height) return false;
            menu.dispatch("Escape");
            return false;
          }
          const released = rows === 5 && menu.body.shownRows === 5 && menu.body.shownFraction === 1;
          menu.hide();
          Config.menu.entries = root.heldFrom.entries;
          return released;
        }
      },
      {
        name: "ESC from an action's choices a compositor shortcut opened closes the menu, as from any level it opens",
        until: () => {
          const entries = Config.menu.entries;
          menu.hide();
          Config.menu.entries = [{ key: "p", desc: "Power...", action: "powerProfile", cycle: false }];
          menu.toggleEntry("p");
          const opened = menu.open && menu.choosing;
          menu.dispatch("Escape");
          const closed = !menu.open && !menu.choosing;
          if (!opened || !closed) console.info("# " + [opened, closed].join(" | "));
          menu.hide();
          Config.menu.entries = entries;
          return opened && closed;
        }
      },
      {
        name: "a pick in choices a compositor shortcut opened steps back past where ESC would close, so ESC from a level opened next returns to the top level",
        until: () => {
          const entries = Config.menu.entries;
          menu.hide();
          Config.menu.entries = [{ key: "p", desc: "Power...", action: "powerProfile", cycle: false }, { key: "k", desc: "Tasks", list: "tasks" }];
          menu.toggleEntry("p");
          const opened = menu.choosing && menu.base === 1;
          menu.dispatch("2");
          menu.dispatch("k");
          const tasks = menu.level?.entry?.list === "tasks";
          menu.dispatch("Escape");
          const top = menu.open && menu.level === null;
          if (!opened || !tasks || !top) console.info("# " + [opened, tasks, top, menu.base].join(" | "));
          menu.hide();
          Config.menu.entries = entries;
          return opened && tasks && top;
        }
      },
      {
        name: "another action's choices opened meanwhile, by the bar's Ctrl key, replace the open ones, so ESC returns to the level",
        until: () => {
          const entries = Config.menu.entries;
          menu.hide();
          Config.menu.entries = [{ key: "c", desc: "Custom", list: "custom", submenu: [{ key: "p", desc: "Pick...", action: "pick" }], bar: { left: [{ key: "t", desc: "Toggle...", action: "toggle" }] } }];
          menu.show();
          menu.dispatch("c");
          menu.dispatch("p");
          const replaced = menu.dispatch("Ctrl+t") && menu.choosing && menu.levels.length === 2 && menu.level.entry.action === "toggle";
          menu.dispatch("Escape");
          const back = menu.open && !menu.choosing && menu.level?.entry?.list === "custom";
          if (!replaced || !back) console.info("# " + [replaced, back, menu.levels.map(level => level.kind).join()].join(" | "));
          menu.hide();
          Config.menu.entries = entries;
          return replaced && back;
        }
      },
      {
        name: "the arrows never leave an action's choices, past their last row the level beneath keeping its cursor",
        until: () => {
          const entries = Config.menu.entries;
          Kept.set("tasks.sort", "due");
          menu.hide();
          Config.menu.entries = [{ key: "k", desc: "Tasks", list: "tasks", submenu: [{ key: "s", desc: "Sort...", action: "sort" }] }];
          menu.show();
          menu.dispatch("k");
          const before = menu.body.cursor.current;
          menu.dispatch("s");
          for (let i = 0; i < 4; i++) menu.dispatch("Down");
          const kept = menu.choosing && menu.focused === menu.choices && menu.choices.cursorItem?.desc === "By list" && menu.body.cursor.current === before;
          if (!kept) console.info("# " + [menu.choices.cursorItem?.desc, before, menu.body.cursor.current].join(" | "));
          menu.hide();
          Config.menu.entries = entries;
          return kept;
        }
      },
      {
        name: "an action's choices are as wide as their widest label and its check past their icons, no narrower than twelve characters of label nor wider than a third of menu.width, unless their entry gives a width",
        until: () => {
          const entries = Config.menu.entries;
          const width = Config.menu.width;
          Config.menu.width = 1;
          const floor = menu.choicesWidth({}, Plugins.get("custom").actions.pick.choices());
          const open = choice => {
            Config.menu.entries = [{ key: "c", desc: "Custom", list: "custom", submenu: [Object.assign({ key: "p", desc: "Pick...", action: "pick" }, choice)] }];
            menu.press("c p");
            const opened = menu.choosing ? menu.choices.width : -1;
            menu.hide();
            return opened;
          };
          Config.menu.width = 6 * floor;
          const short = open({});
          const given = open({ width: 333 });
          const label = chars => menu.choicesWidth({}, [{ id: "0".repeat(chars) }]);
          const grows = Math.abs(label(20) - label(12) - 8 * Metrics.cell) <= 1 && label(12) === label(1);
          const check = Config.theme.spacing + Math.ceil(Metrics.line);
          const checked = Math.abs(menu.choicesWidth({}, [{ id: "0".repeat(20), active: true }]) - label(20) - check) <= 1
            && menu.choicesWidth({ multiple: true }, [{ id: "0".repeat(20), active: true }]) === label(20);
          const capped = label(500) === 2 * floor;
          if (short !== floor || given !== 333 || !grows || !checked || !capped) console.info("# " + [floor, short, given, label(1), label(12), label(20), label(500), Metrics.cell].join(" | "));
          Config.menu.width = width;
          Config.menu.entries = entries;
          return short === floor && given === 333 && grows && checked && capped;
        }
      },
      {
        name: "picking an open task ticks it off, then syncs, and it stays to untick",
        start: () => {
          root.tickedAt = Date.now();
          Plugins.get("tasks").select("c");
        },
        until: () => Plugins.get("tasks").items.find(item => item.id === "c").done && !Plugins.get("tasks").items.find(item => item.id === "c").hidden && Plugins.get("tasks").items.find(item => item.id === "c").verb === "untick" && Plugins.get("synced")?.text === "synced"
      },
      {
        name: "a ticked task leaves the list two seconds after the tick, not before",
        timeout: 4000,
        until: () => {
          const hidden = Plugins.get("tasks").items.find(item => item.id === "c").hidden;
          root.leftEarly = root.leftEarly || hidden && Date.now() - root.tickedAt < 1950;
          return hidden && !root.leftEarly;
        }
      },
      {
        name: "a task ticked and unticked within the two seconds stays",
        timeout: 6000,
        start: () => {
          root.tickedAt = Date.now();
          root.pressedTwice = false;
          Plugins.get("tasks").select("b");
        },
        until: () => {
          const tasks = Plugins.get("tasks");
          if (!root.pressedTwice && Date.now() - root.tickedAt > 1000) root.pressedTwice = tasks.select("b") ?? true;
          const b = tasks.items.find(item => item.id === "b");
          return root.pressedTwice && Date.now() - root.tickedAt > 3500 && !b.done && !b.hidden && !tasks.settled.has("b") && tasks.queue.length === 0;
        }
      },
      {
        name: "with the done ones shown, unticking one done before the menu opened holds every row still",
        start: () => {
          const tasks = Plugins.get("tasks");
          Kept.set("tasks.completed", "shown");
          tasks.refresh();
          root.rows = tasks.items.map(item => item.id).join();
          tasks.select("c");
        },
        until: () => {
          const tasks = Plugins.get("tasks");
          const held = !Array.from(tasks.state.tasks).find(task => task.id === "c").done && tasks.queue.length === 0 && !tasks.items.find(item => item.id === "c").done
            && tasks.items.map(item => item.id).join() === root.rows && tasks.items.every(item => !item.hidden);
          if (held) Kept.set("tasks.completed", "hidden");
          return held;
        }
      },
      {
        name: "picking a done task unticks it",
        start: () => Plugins.get("tasks").select("e"),
        until: () => !Plugins.get("tasks").items.find(item => item.id === "e").done
      },
      {
        name: "a tick shows at once, before its command has written the file",
        start: () => Plugins.get("tasks").select("f"),
        until: () => Plugins.get("tasks").items.find(item => item.id === "f").done
          && !Array.from(Plugins.get("tasks").state.tasks).find(task => task.id === "f").done
      },
      {
        name: "a tick whose command fails shows the file's state again, and says which failed and why",
        start: () => Plugins.get("tasks").select("d"),
        until: () => !Plugins.get("tasks").items.find(item => item.id === "d").done && Plugins.get("tasks").queue.length === 0
          && Object.keys(Plugins.get("tasks").pending).length === 0 && Plugins.get("tasks").error === "Could not tick off \"Undated\": tasks changed, try again"
      },
      {
        name: "a burst of presses on one task writes at most twice, the row holding the last press's state with no flicker after it",
        start: () => {
          for (let i = 0; i < 4; i++) Plugins.get("tasks").select("a");
          root.burst = [];
        },
        until: () => {
          const tasks = Plugins.get("tasks");
          return Plugins.get("writes")?.text === "2" && tasks.queue.length === 0 && !Array.from(tasks.state.tasks).find(task => task.id === "a").done
            && !tasks.items.find(item => item.id === "a").done && root.burst.every(done => !done);
        }
      },
      {
        name: "the add action opens the input for it, the rows as they were; a key path stays open in it and every row's key dims",
        start: () => {
          Config.menu.entries = [{ key: "k", desc: "Tasks", list: "tasks", submenu: [{ key: "n", desc: "New task...", action: "add" }] }];
          menu.hide();
        },
        until: () => {
          menu.press("k");
          const keys = menu.body.rows.map(row => row.key).join();
          menu.hide();
          const pressed = menu.press("k n");
          const rows = menu.body.rows;
          const opened = pressed && menu.open && menu.inputFocused && menu.input.input?.action === Plugins.get("tasks").actions.add
            && rows.map(row => row.key).join() === keys && menu.body.yielded(rows[0]) && !menu.dispatch("1");
          menu.hide();
          return opened;
        }
      },
      {
        name: "the add action has no glyph, its key + reading as one, so a bar short of room keeps every label",
        until: () => Plugins.get("tasks").actions.add.icon() === "" && Plugins.get("tasks").actions.sort.icon() !== ""
      },
      {
        name: "a leading ! shows the high glyph on the input's right as typed, beside the first list's swatch, where the task lands",
        until: () => {
          const add = Plugins.get("tasks").actions.add;
          const typed = add.prompt("! Pay rent @fri 18:00");
          return typed.glyphs.join() === Glyphs.priorities.high && typed.swatch === "#ff8c00" && add.prompt("Pay rent!").glyphs.length === 0;
        }
      },
      {
        name: "a sent task stays at the top, busy and on no digit, before its command has written the file, taking a slot of the list's limit",
        start: () => {
          menu.press("k n");
          root.shownRows = menu.body.rows.length;
          menu.body.limit = menu.body.rows.length;
          Plugins.get("tasks").actions.add.send("! New @fri 18:00");
        },
        until: () => {
          const tasks = Plugins.get("tasks");
          const rows = menu.body.rows;
          const held = rows.length === root.shownRows && rows[1].key === "1";
          menu.body.limit = 9;
          return held && tasks.items[0].sent && tasks.items[0].busy && tasks.items[0].desc === "New" && rows[0].key === ""
            && tasks.items[0].detail === "fri 18:00" && tasks.items[0].glyphs.join() === Glyphs.priorities.high && tasks.items[0].id === undefined
            && !Array.from(tasks.state.tasks).some(task => task.title === "New");
        }
      },
      {
        name: "once the file lists it, it shows first till the menu opens again, the command given the title, the due as typed and high",
        timeout: 5000,
        until: () => {
          const tasks = Plugins.get("tasks");
          // Shut once checked: a retry fails.
          if (!menu.open || tasks.sent.length > 0 ||!tasks.items.some(item => item.id === "New") || Plugins.get("added")?.text !== "New|fri 18:00|high") return false;
          const first = menu.body.rows.find(row => row.key === "1")?.id === "New";
          menu.hide();
          tasks.refresh();
          return first && tasks.tasks[0].id !== "New";
        }
      },
      {
        name: "a text without a title is refused, so the input keeps it",
        until: () => Plugins.get("tasks").submit("! @fri") === false && Plugins.get("tasks").sent.length === 0
      },
      {
        name: "an add whose command fails drops its row and gives its text back to the input, saying which failed and why",
        start: () => Plugins.get("tasks").submit("Fail @someday"),
        until: () => {
          const tasks = Plugins.get("tasks");
          return tasks.sent.length === 0 && tasks.queue.length === 0 && tasks.actions.add.prompt("").given === "Fail @someday" && tasks.error === "Could not add \"Fail\": no such day"
            && Plugins.get("added")?.text === "Fail|someday|";
        }
      },
      {
        name: "an add shows the first list the file names as it is asked, if hidden, so its task does not vanish as it lands; another hidden list stays so",
        start: () => {
          Kept.set("tasks.hiddenLists", ["home", "work"]);
          Plugins.get("tasks").submit("Homed");
        },
        until: () => Plugins.get("tasks").hiddenLists.join() === "work" && Plugins.get("tasks").sent.length === 1
      },
      {
        name: "and the task lands in it",
        timeout: 5000,
        until: () => {
          const tasks = Plugins.get("tasks");
          const held = tasks.sent.length === 0 && tasks.items.some(item => item.desc === "Homed");
          if (held) Kept.set("tasks.hiddenLists", []);
          return held;
        }
      },
      {
        name: "a task of an add's title the file lists while it runs leaves its row busy, and no other row for it till it lands",
        start: () => {
          Plugins.get("tasks").submit("Twin");
          root.tasks("twin", "Twin");
        },
        until: () => Array.from(Plugins.get("tasks").state.tasks).some(task => task.id === "synced") && Plugins.get("tasks").items[0]?.desc === "Twin" && Plugins.get("tasks").items[0]?.busy
          && Plugins.get("tasks").items.filter(item => item.desc === "Twin").length === 1
      },
      {
        name: "and its command's exit ends it",
        timeout: 5000,
        until: () => Plugins.get("tasks").sent.length === 0 && Plugins.get("tasks").items.some(item => item.id === "Twin")
      },
      {
        name: "an add of a title already listed stays busy past its command's exit till the file lists the title once more",
        start: () => {
          root.tasks("stick");
          Plugins.get("tasks").submit("Later");
        },
        until: () => {
          const tasks = Plugins.get("tasks");
          const busy = Array.from(tasks.state.tasks).filter(task => task.title === "Later").length === 1 && tasks.sent.length === 1 && !tasks.sent[0].running && tasks.items[0].busy;
          // The file never lists it: dropped here, not by the settle timer in the next case.
          if (busy) tasks.sent = [];
          return busy;
        }
      },
      {
        name: "a timed task reminds as it falls due",
        // Due this minute only for a minute: written again as the case starts, and again should the minute turn before it is read.
        timeout: 5000,
        until: () => {
          const minute = Qt.formatDateTime(Clock.date, "yyyy-MM-ddTHH:mm");
          const tasks = Plugins.get("tasks");
          if (tasks.tasks.some(task => task.id === "b" && task.due === minute)) tasks.remind();
          else if (root.dueMinute !== minute) {
            root.dueMinute = minute;
            root.tasks("write", "", minute);
          }
          // Its own write landed too, so none of it runs on into the next case's file.
          return tasks.tasks.some(task => task.id === "b" && task.due === minute) && (Plugins.get("reminded")?.text ?? "").startsWith("Now ");
        }
      },
      {
        name: "a reminder that fell due unseen (a suspend, the shell off) fires as the next check comes, its time as the clock says it",
        start: () => {
          Kept.set("tasks.reminded", []);
          root.tasks("missed");
        },
        until: () => {
          const missed = Plugins.get("tasks").state.tasks[0];
          return missed?.id === "m" && Plugins.get("reminded")?.text === "Missed " + Clock.time(Clock.parse(missed.due));
        }
      },
      {
        name: "a tick whose command succeeds but the file never says so shows the file's state again",
        start: () => {
          root.tasks("stick");
          Plugins.get("tasks").select("m");
        },
        until: () => suite.waited >= 5000 && !Plugins.get("tasks").items.find(item => item.id === "m").done && Object.keys(Plugins.get("tasks").pending).length === 0,
        timeout: 8000
      },
      {
        name: "opening the menu leaves a fresh tasks file alone",
        start: () => {
          root.tasks("unsync");
          Plugins.get("tasks").refresh();
        },
        until: () => suite.waited >= 1000 && !Plugins.get("synced")?.text
      },
      {
        name: "opening the menu syncs a tasks file five minutes old",
        start: () => root.tasks("write", "2026-01-01T00:00"),
        until: () => {
          if (Plugins.get("tasks").state.updated === "2026-01-01T00:00") Plugins.get("tasks").refresh();
          return Plugins.get("synced")?.text === "synced";
        }
      },
      {
        name: "the count stops at 9+",
        start: () => root.tasks("many"),
        until: () => Plugins.get("tasks").detail === "9+"
      },
      {
        name: "tasks bring an icon of their own, so their row has an icon without one set",
        until: () => Statuses.of("bare").glyph === Glyphs.tasks && Glyphs.tasks !== ""
      },
      {
        name: "with one list in the file, no row shows its colour, and its lists action dims, as there is nothing to choose",
        until: () => Plugins.get("tasks").items.length === 10 && Plugins.get("tasks").items.every(item => item.swatch === "") && !Plugins.get("tasks").actions.lists.available()
      },
      {
        name: "but not while that one list is hidden, so it can be shown again",
        start: () => Kept.set("tasks.hiddenLists", ["home"]),
        until: () => {
          const shown = Plugins.get("tasks").actions.lists.available();
          if (shown) Kept.set("tasks.hiddenLists", []);
          return shown;
        }
      },
      {
        name: "a docked list lets go of its height once ticked tasks leave, the user's own hand; a task the file drops alone keeps it",
        timeout: 8000,
        start: () => {
          Kept.set("tasks.completed", "hidden");
          root.heldFrom = { entries: Config.menu.entries, layout: Config.menu.layout };
          Config.menu.entries = [{ key: "k", desc: "Tasks", list: "tasks", limit: 12, submenu: [] }];
          Config.menu.layout = ["input", { level: "k" }, "body", "bar"];
          menu.show();
          const pin = menu.modelOf("k");
          root.heldFrom.key = pin.holdKey;
          root.tickedAt = Date.now();
          Plugins.get("tasks").select("1");
          Plugins.get("tasks").select("2");
          root.leftEarly = pin.rows.length !== 10;
        },
        until: () => {
          const pin = menu.modelOf("k");
          if (root.heldFrom.dropped === undefined) {
            root.leftEarly = root.leftEarly || Date.now() - root.tickedAt < 1950 && (pin.holdKey !== root.heldFrom.key || pin.rows.length !== 10);
            // Its ticks' commands done too, so neither writes the file over the one below.
            if (pin.rows.length !== 8 || pin.holdKey === root.heldFrom.key || Object.keys(Plugins.get("tasks").pending).length > 0) return false;
            root.heldFrom.dropped = pin.holdKey;
            root.tasks("titled");
            return false;
          }
          if (pin.rows.length !== 1) return false;
          const kept = pin.holdKey === root.heldFrom.dropped && !root.leftEarly;
          if (!kept) console.info("# " + [root.leftEarly, root.heldFrom.key, root.heldFrom.dropped, pin.holdKey].join(" | "));
          menu.hide();
          Config.menu.layout = root.heldFrom.layout;
          Config.menu.entries = root.heldFrom.entries;
          return kept;
        }
      },
      // Before the titled one, whose file the docked list's case already wrote: each passes only on its own write, none left running.
      {
        name: "a sync that failed is the plugin's error, for its level to show",
        start: () => root.tasks("broken"),
        until: () => Plugins.get("tasks").error.endsWith("personal: could not sync")
      },
      {
        name: "a task titled as a name every object has (constructor), its id, reads as the file says",
        start: () => root.tasks("titled"),
        until: () => Plugins.get("tasks").items.length === 1 && Plugins.get("tasks").items[0].id === "constructor" && !Plugins.get("tasks").items[0].done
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

  // As the Stack places open choices on a screen `screen` wide: x past the centred island they act on, -1 stacking right above it.
  function besideX(screen) {
    const anchor = menu.actedOn ? menu.modelOf(menu.actedOn).width : 0;
    return anchor ? Places.beside(Math.round((screen - anchor) / 2) + anchor, menu.choices.width, screen, Config.theme.edgeMargin, Config.theme.spacing / 2) : -1;
  }

  function tasks(...args) {
    Quickshell.execDetached(["sh", Quickshell.env("XDG_CONFIG_HOME") + "/quick-key/tasks.sh", ...args]);
  }

  Connections {
    target: Plugins.get("watcher")
    function onTextChanged() {
      root.watched = root.watched.concat([target.text]);
    }
  }

  Connections {
    target: Plugins.get("tasks")
    function onTasksChanged() {
      if (root.burst) root.burst.push(!!target.tasks.find(task => task.id === "a")?.done);
    }
  }

  Connections {
    target: Plugins.get("repeated")
    function onStateChanged() {
      root.repeats++;
    }
  }
}
