import QtQuick
import Quickshell
import qs
import qs.builtins
import qs.services
import qs.ui
import qs.widgets.menu

Fixture {
  id: root

  // The entries and the body's height as an action's choices open over it; null before.
  property var heldFrom: null

  Component.onCompleted: root.tasks("write")

  Suite {
    id: suite
    // Once the tasks file whose rows the choices open over has loaded.
    ready: (Plugins.get("tasks")?.items.length ?? 0) > 0
    cases: [
      {
        name: "an action with choices opens them on digits in one column, the one in use active and marked; a digit picks one and steps back, so a key path picks the same every time",
        until: () => {
          const tasks = Plugins.get("tasks");
          const entries = Config.menu.entries;
          Kept.set("tasks.sort", "due");
          Config.menu.entries = [{ key: "k", desc: "Tasks", list: "tasks", submenu: [{ key: "s", desc: "Sort...", action: "sort", cycle: false }] }];
          menu.press("k s");
          const rows = menu.choices.bodyActions;
          const opened = menu.level?.kind === "choices" && menu.bar.slots.left[0]?.desc === "Sort..." && menu.choices.columns === 1 && tasks.actions.sort.choices()[0].active === true
            && rows.map(row => row.key + " " + row.desc).join() === "1 By due date,2 By priority"
            && rows[0].active && rows[0].glyphs.join() === Glyphs.check && !rows[1].active && rows[1].glyphs.length === 0;
          menu.dispatch("2");
          const back = menu.level?.entry?.list === "tasks" && tasks.sort === "priority";
          menu.hide();
          const paths = [];
          for (let i = 0; i < 2; i++) {
            menu.press("k s 1");
            paths.push(tasks.sort + " " + menu.open);
          }
          Config.menu.entries = entries;
          Kept.set("tasks.sort", "due");
          return opened && back && paths.join() === "due false,due false";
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
          return picked && kept && missing === "sort needs a choice; one of due, priority" && unknown === "no such choice: size; one of due, priority";
        }
      },
      {
        name: "over IPC, an action not available now is refused, saying so, and does not run",
        until: () => {
          const custom = Plugins.get("custom");
          custom.pickable = false;
          const refused = custom.callAction("pick c2") === "pick is not available now" && custom.picked === "c1";
          custom.pickable = true;
          return refused;
        }
      },
      {
        name: "in an action's choices, the first arrow moves from the one in use",
        until: () => {
          const entries = Config.menu.entries;
          Kept.set("tasks.sort", "due");
          Config.menu.entries = [{ key: "k", desc: "Tasks", list: "tasks", submenu: [{ key: "s", desc: "Sort...", action: "sort", cycle: false }] }];
          menu.press("k s");
          const down = menu.dispatch("Down") && menu.choices.cursorItem?.desc === "By priority";
          menu.hide();
          Kept.set("tasks.sort", "priority");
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
          Kept.set("tasks.sort", "priority");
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
        name: "open choices dim the rows beneath without replacing them, so no row's bindings rebuild",
        until: () => {
          const entries = Config.menu.entries;
          Config.menu.entries = [{ key: "k", desc: "Tasks", list: "tasks", submenu: [{ key: "s", desc: "Sort...", action: "sort", cycle: false }] }];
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
          Config.menu.entries = [{ key: "k", desc: "Tasks", list: "tasks", submenu: [{ key: "s", desc: "Sort...", action: "sort", cycle: false }, { key: "l", desc: "Lists...", action: "lists" }] }];
          menu.press("k s");
          const ids = () => menu.body.rows.map(row => row.id).join();
          const due = ids();
          const over = menu.layout.join() === "input,choices,body,bar" && menu.focused === menu.choices && menu.body.level?.entry?.list === "tasks"
            && menu.body.rows.length > 1 && menu.body.rows.every(menu.body.yielded) && !menu.choices.bodyActions.some(menu.choices.yielded)
            && menu.choices.width < Math.round(Config.menu.width / 3) && menu.actedOn === "body"
            && root.besideX(2560) === Math.round((2560 - menu.body.width) / 2) + menu.body.width + Config.theme.islandGap && !menu.dispatch("Tab");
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
          Config.menu.entries = [{ key: "k", desc: "Tasks", list: "tasks", limit: 3, submenu: [{ key: "s", desc: "Sort...", action: "sort", cycle: false }] }, { key: "a", desc: "Audio", submenu: [] }];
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
        name: "a docked level's choices hang beside the pin, its letter acting only with its cursor, and ESC gives the cursor back to it",
        until: () => {
          const entries = Config.menu.entries;
          Kept.set("tasks.sort", "due");
          menu.hide();
          Config.menu.entries = [{ key: "k", desc: "Tasks", list: "tasks", submenu: [{ key: "s", desc: "Sort...", action: "sort", cycle: false }] }, { key: "a", desc: "Audio", submenu: [] }];
          Config.menu.layout = ["input", { level: "k" }, "body", "bar"];
          menu.show();
          const opened = !menu.dispatch("s") && menu.dispatch("k") && menu.dispatch("s") && menu.layout.join() === "input,choices,k,body,bar" && menu.actedOn === "k" && root.besideX(2560) > 0;
          menu.dispatch("Escape");
          const back = !menu.choosing && menu.focused === menu.modelOf("k");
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
          Config.menu.entries = [{ key: "k", desc: "Tasks", list: "tasks", submenu: [{ key: "s", desc: "Sort...", action: "sort", cycle: false }] }];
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
          Config.menu.entries = [{ key: "k", desc: "Tasks", list: "tasks", submenu: [{ key: "s", desc: "Sort...", action: "sort", cycle: false }] }];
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
          Config.menu.entries = [{ key: "k", desc: "Tasks", list: "tasks", submenu: [{ key: "l", desc: "Lists...", action: "lists" }], bar: { left: [{ key: "o", desc: "Sort...", action: "sort", cycle: false }] } }];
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
        name: "the body beneath an action's choices never grows either: a hidden list shown keeps its rows and height, the rest behind a scroll hint, others replacing them holding the same, until they close",
        start: () => {
          root.heldFrom = { entries: Config.menu.entries };
          Kept.set("tasks.completed", "hidden");
          Kept.set("tasks.hiddenLists", ["work"]);
          menu.hide();
          Config.menu.entries = [{ key: "k", desc: "Tasks", list: "tasks", submenu: [{ key: "l", desc: "Lists...", action: "lists" }],
            bar: { left: [{ key: "o", desc: "Sort...", action: "sort", cycle: false }] } }];
          menu.show();
          menu.dispatch("k");
        },
        until: () => {
          const rows = menu.body.rows.length;
          if (root.heldFrom.height === undefined) {
            if (rows !== 3 || bodyView.implicitHeight < rows * Metrics.row) return false;
            root.heldFrom.height = bodyView.implicitHeight;
            menu.dispatch("l");
            menu.dispatch("2");
            return false;
          }
          if (menu.choosing && menu.level.entry.action === "lists") {
            if (rows !== 5 || menu.body.shownRows !== 3 || menu.body.shownFraction !== 3 / 5 || bodyView.implicitHeight !== root.heldFrom.height) return false;
            menu.dispatch("Ctrl+o");
            return false;
          }
          if (menu.choosing) {
            if (menu.level.heldRows !== 3 || bodyView.implicitHeight !== root.heldFrom.height) return false;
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
          Config.menu.entries = [{ key: "k", desc: "Tasks", list: "tasks", submenu: [{ key: "s", desc: "Sort...", action: "sort", cycle: false }] }];
          menu.show();
          menu.dispatch("k");
          const before = menu.body.cursor.current;
          menu.dispatch("s");
          for (let i = 0; i < 3; i++) menu.dispatch("Down");
          const kept = menu.choosing && menu.focused === menu.choices && menu.choices.cursorItem?.desc === "By priority" && menu.body.cursor.current === before;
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
      }
    ]
  }
}
