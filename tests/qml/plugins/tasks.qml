import QtQuick
import Quickshell
import qs
import qs.builtins
import qs.services
import qs.ui
import qs.widgets.menu
import "widgets/menu/fit.js" as Fit

Fixture {
  id: root

  // The minute the timed task was last written as due.
  property string dueMinute: ""
  property string rows: ""
  // The rows shown as an add is sent.
  property int shownRows: 0
  // After a burst of presses; null outside it.
  property var burst: null
  // The entries and layout a case set aside; null before.
  property var heldFrom: null
  // When the case's first tick was pressed, whether its task left before two seconds, and whether its second press has run.
  property bool leftEarly: false
  property real tickedAt: 0
  property bool pressedTwice: false

  Suite {
    id: suite
    cases: [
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
          return tasks.items.map(item => item.id).join() === "a,e,b,f,c,d" && tasks.text === "" && tasks.fields.title === "Late" && tasks.detail === "1"
            && tasks.tone === "warning" && item("e").done && item("e").icon === Glyphs.checkboxChecked
            && ["a", "e", "f", "c", "d"].map(id => item(id).class).join() === "warning,,,," && item("e").glyphs.length === 0
            && JSON.stringify(item("a").glyphs) === JSON.stringify([Glyphs.priorities.medium, Glyphs.late]) && item("b").glyphs[0] === Glyphs.priorities.high
            && item("a").swatch === "#4285f4" && item("d").swatch === "";
        }
      },
      {
        name: "a task done as the menu opens is hidden for the visit, off the rows and still in the list, after the open ones",
        start: () => Plugins.get("tasks").refresh(),
        until: () => Plugins.get("tasks").items.find(item => item.id === "e").hidden && !Plugins.get("tasks").items.find(item => item.id === "a").hidden
          && Plugins.get("tasks").items.map(item => item.id).join() === "a,b,f,c,d,e"
      },
      {
        name: "with no done task shown, the bar holds room for untick already, so a tick moves nothing on it",
        until: () => suite.withEntries([{ key: "k", desc: "Tasks", list: "tasks", submenu: [{ key: "s", desc: "Sort", action: "sort" }] }], () => {
          menu.show();
          menu.dispatch("k");
          const shown = menu.body.rows.filter(row => row.id !== undefined).map(row => row.verb);
          const held = menu.bar.legends.some(legend => legend.some(key => key.what === "untick"));
          menu.hide();
          return suite.holds({ open: shown.length > 0 && shown.every(verb => verb === "tick"), held }, shown);
        })
      },
      {
        name: "the sort action picks due or priority (none last), the done ones last under each, the one in use its value; completed hides or shows the done ones",
        until: () => {
          const tasks = Plugins.get("tasks");
          Kept.set("tasks.sort", "due");
          Kept.set("tasks.completed", "hidden");
          const ids = () => tasks.items.map(item => item.id).join();
          const shown = () => tasks.items.filter(item => !item.hidden).map(item => item.id).join();
          const sorts = [];
          for (const id of ["priority", "due"]) {
            tasks.actions.sort.choose(id);
            sorts.push(tasks.actions.sort.detail() + " " + ids() + " " + tasks.fields.title);
          }
          const shows = [];
          for (const id of ["shown", "hidden"]) {
            tasks.actions.completed.choose(id);
            shows.push(tasks.actions.completed.detail() + " " + shown());
          }
          return sorts.join() === "by priority b,a,f,c,d,e Late,by due date a,b,f,c,d,e Late" && shows.join() === "shown a,b,f,c,d,e,hidden a,b,f,c,d"
            && tasks.items.find(item => item.id === "e").detail === "yesterday"
            && tasks.actions.completed.icon() === tasks.settings.completedIcons.hidden && tasks.actions.sort.icon() === tasks.settings.sortIcons.due;
        }
      },
      {
        name: "the tasks' sort and done switch on a press between their two, the level staying, the one in use beside each; an entry's cycle false opens them as choices",
        until: () => {
          const tasks = Plugins.get("tasks");
          Kept.set("tasks.sort", "due");
          Kept.set("tasks.completed", "hidden");
          return suite.withEntries([{ key: "k", desc: "Tasks", list: "tasks", submenu: [{ key: "s", desc: "Sort", action: "sort" }, { key: "h", desc: "Done", action: "completed" }] }], () => {
            menu.show();
            menu.dispatch("k");
            menu.dispatch("s");
            menu.dispatch("h");
            const switched = !menu.choosing && menu.level?.entry?.list === "tasks" && tasks.sort === "priority" && tasks.completed === "shown"
              && tasks.actions.sort.detail() === "by priority" && tasks.actions.completed.detail() === "shown";
            menu.dispatch("s");
            menu.dispatch("h");
            const back = !menu.choosing && tasks.sort === "due" && tasks.completed === "hidden";
            menu.hide();
            Config.menu.entries = [{ key: "k", desc: "Tasks", list: "tasks", submenu: [{ key: "s", desc: "Sort...", action: "sort", cycle: false }] }];
            menu.press("k s");
            const opened = menu.choosing;
            menu.hide();
            return suite.holds({ switched, back, opened }, tasks.sort, tasks.completed);
          });
        }
      },
      {
        name: "the done ones' choices read alone, the action's detail still the one in use, all held from the start, so a pick moves nothing after it",
        until: () => {
          const done = Plugins.get("tasks").actions.completed;
          Kept.set("tasks.completed", "hidden");
          const choices = done.choices();
          return choices.map(choice => choice.desc).join() === "Hide done,Show done" && done.detail() === "hidden"
            && Fit.details(done.detail(), choices).join() === "hidden,shown";
        }
      },
      {
        name: "the tasks' lists action lists those the file names, in its order with their colours, an empty one too, a digit hiding one everywhere, its status and late count too, the action saying how many show and the empty list that lists are hidden",
        until: () => {
          const tasks = Plugins.get("tasks");
          return suite.withEntries([{ key: "k", desc: "Tasks", list: "tasks", submenu: [{ key: "l", desc: "Lists...", action: "lists" }] }], () => {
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
            return listed && hidden && none && shown;
          });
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
        name: "a sync that gives ticks back, another client's change winning, says which and to tick them again; one it keeps says nothing",
        start: () => root.tasks("write", Qt.formatDateTime(new Date(Date.now() + 60000), "yyyy-MM-ddTHH:mm")),
        until: () => Plugins.get("tasks").unsynced.length === 0
          && Plugins.get("tasks").error === "Could not reopen \"Ticked\": changed elsewhere, tick it again\nCould not tick off \"Today\": changed elsewhere, tick it again"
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
        name: "the add action has a glyph, as every tasks action does, so a bar short of room folds to glyphs",
        until: () => ["add", "sort", "completed", "lists"].every(name => Plugins.get("tasks").actions[name].icon() !== "") && Plugins.get("tasks").actions.add.icon() === Glyphs.add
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
          if (busy) tasks.work = Object.assign({}, tasks.work, { sent: [] });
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
          const kept = suite.holds({ onTime: !root.leftEarly, dropped: pin.holdKey === root.heldFrom.dropped }, root.heldFrom.key, root.heldFrom.dropped, pin.holdKey);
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
        name: "a tasks file never written says not synced, not a clear list; one with no tasks says none",
        until: () => Plugins.get("unwritten")?.empty === Words.notSynced && Plugins.get("unwritten").warned && !Plugins.get("tasks").warned && Plugins.get("tasks").state.tasks?.length === 0 && Plugins.get("tasks").empty === "No tasks"
      },
      {
        name: "a task titled as a name every object has (constructor), its id, reads as the file says",
        start: () => root.tasks("titled"),
        until: () => Plugins.get("tasks").items.length === 1 && Plugins.get("tasks").items[0].id === "constructor" && !Plugins.get("tasks").items[0].done
      }
    ]
  }

  Connections {
    target: Plugins.get("tasks")
    function onTasksChanged() {
      if (root.burst) root.burst.push(!!target.tasks.find(task => task.id === "a")?.done);
    }
  }
}
