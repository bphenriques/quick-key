import QtQuick
import qs
import qs.services
import qs.ui
import "tasks.js" as Lib

Plugin {
  id: root

  readonly property string today: Clock.dayKey(Clock.date)
  // Late once its minute has passed.
  readonly property string now: Clock.minuteKey(Clock.date)
  words: ({
    none: "No tasks",
    noneShown: "No tasks in the lists shown",
    sort: { due: "By due date", priority: "By priority" },
    completed: { hidden: "Hide done", shown: "Show done" },
    // How an action's detail reads while that choice is current, its label reading alone.
    briefs: { completed: { hidden: "hidden", shown: "shown" } },
    prompt: "Title @due, ! first for high",
    // Each with its command's last line on stderr, the reason, when it gave one.
    addFailed: (what, why) => "Could not add \"" + what + "\"" + (why ? ": " + why : ""),
    tickFailed: (what, why) => "Could not tick off \"" + what + "\"" + (why ? ": " + why : ""),
    reopenFailed: (what, why) => "Could not reopen \"" + what + "\"" + (why ? ": " + why : ""),
    changedElsewhere: "changed elsewhere, tick it again"
  })
  // A tick shows before the file has it.
  readonly property var allTasks: {
    const listed = Array.from(state.tasks ?? []);
    // Read after state, whose first read sets pending (onStateChanged): read before, that would loop.
    const pending = root.pending;
    return listed.map(task => Object.prototype.hasOwnProperty.call(pending, task.id) ? Object.assign({}, task, { done: pending[task.id] }) : task);
  }
  // Those of hidden lists left out everywhere, the status too; done ones last: a tick keeps its digit till it leaves, so the same key unticks it.
  readonly property var tasks: {
    const [hidden, sort, settled, added] = [root.hiddenLists, root.sort, root.settled, root.added];
    return allTasks.filter(task => !hidden.includes(task.list)).sort((a, b) => Lib.compare(a, b, sort, settled, added));
  }
  readonly property var hiddenLists: Array.from(keptHidden.value ?? [])
  readonly property var lists: Lib.lists(Array.from(state.tasks ?? []), state.lists ? Array.from(state.lists) : undefined, hiddenLists)
  // Kept over a reload or a restart once the level's actions step it.
  readonly property string sort: keptSort.value ?? settings.sort
  readonly property string completed: keptCompleted.value ?? settings.completed
  // The write path's state (Lib.step), written only by `feed`; the properties below read it.
  property var work: Lib.initial()
  // Not in the file yet; their commands run one at a time.
  readonly property var pending: work.pending
  readonly property var queue: work.queue
  // Ticks the file has, each until a sync is in (Lib.undone).
  readonly property var unsynced: work.unsynced
  // Until the next one or opening: it shows above the file's own error. An add failed with the menu closed (C-S-RET) keeps it and its text over the next opening.
  readonly property string failure: work.failures.map(failed => ({ add: words.addFailed, done: words.tickFailed, reopen: words.reopenFailed })[failed.verb](failed.title,
    failed.elsewhere ? words.changedElsewhere : failed.why)).join("\n")
  // A failed add's text, back in the input (`add`'s text) until the next add or opening.
  readonly property string givenBack: work.givenBack
  // Once a run, so the log is not one line an opening.
  readonly property bool warned: work.warned
  // Each a busy row at the top until its command is done and the file lists its title once more: Lib.split's, its text, `running` and `listed`.
  readonly property var sent: work.sent
  // Titles landed in the visit, first where their sent rows stood, so a task never lands past a docked list's limit.
  readonly property var added: work.added
  readonly property var due: tasks.filter(task => !task.done && task.due && task.due.slice(0, 10) <= today)
  readonly property var late: due.filter(task => Lib.isLate(task, root.now, root.today))
  // A string notifies only when it changes: the rows rebuild as a task turns late, never on a minute alone.
  readonly property string lateIds: JSON.stringify(late.map(task => task.id))
  // What the rows' dates are said from, so they wake once a day.
  readonly property date day: Clock.parse(today)
  readonly property var updated: state.updated ? Clock.parse(state.updated) : null
  // Hidden for the visit; one ticked in it joins them as `leave` fires, the same key unticking it meanwhile.
  readonly property var settled: work.settled
  // By title and due, kept so a restart repeats none; unset before the first check.
  readonly property var reminded: keptReminded.value
  // With one list, its colour shows on no row.
  readonly property bool manyLists: new Set(tasks.map(task => task.list)).size > 1
  // The first list's, where an add lands, so a new task's glyphs line up with the tasks'.
  readonly property string swatch: manyLists ? state.lists?.[0]?.color ?? "" : ""

  text: ""
  verbs: ["tick", "untick"]
  // A file never written is no sync, not a clear list.
  empty: !state.tasks ? Words.notSynced : lists.some(list => !list.active) ? words.noneShown : words.none
  // Two each, so a press switches; an entry's `cycle = false` opens them as choices.
  actions: ({
    sort: {
      icon: () => root.settings.sortIcons[root.sort] ?? "",
      detail: () => root.words.sort[root.sort].toLowerCase(),
      available: () => true,
      cycle: true,
      choices: () => root.choicesOf("sort", root.settings.sortIcons),
      choose: id => Kept.set(root.name + ".sort", id)
    },
    completed: {
      icon: () => root.settings.completedIcons[root.completed] ?? "",
      detail: () => root.words.briefs.completed[root.completed],
      available: () => true,
      cycle: true,
      choices: () => root.choicesOf("completed", root.settings.completedIcons),
      choose: id => Kept.set(root.name + ".completed", id)
    },
    lists: {
      icon: () => Glyphs.lists,
      detail: () => Words.shownOf(root.lists.filter(list => list.active).length, root.lists.length),
      // Nothing to choose with one list, unless it is hidden, which would leave it so.
      available: () => root.lists.length > 1 || root.lists.some(list => !list.active),
      multiple: true,
      choices: () => root.lists,
      choose: id => Kept.set(root.name + ".hiddenLists", Lib.flip(root.hiddenLists, id))
    },
    add: {
      icon: () => Glyphs.add,
      available: () => !!root.settings.add,
      prompt: typed => ({ desc: root.words.prompt, glyphs: root.high(Lib.split(typed)), swatch: root.swatch, given: root.givenBack }),
      send: text => root.submit(text)
    }
  })
  // At most two characters, so the row holds still.
  detail: {
    const count = late.length || due.length;
    return count > 9 ? "9+" : count > 0 ? String(count) : "";
  }
  tone: late.length > 0 ? "warning" : ""
  glyphs: late.length > 0 ? [Glyphs.late] : []
  error: [failure, state.error ?? ""].filter(line => line).join("\n")
  // Whatever the order chosen: late first, then by due.
  fields: ({ title: (late.length > 0 ? late : due).slice().sort((a, b) => Lib.order(a.due, b.due))[0]?.title ?? "", count: detail, updated: updated ? Clock.recent(updated) : "" })
  fieldTones: ({ updated: Clock.stale(updated, settings.staleAfter) ? "warning" : "" })
  items: {
    const [day, hiding, settled, manyLists] = [root.day, root.completed === "hidden", root.settled, root.manyLists];
    const lateIds = new Set(JSON.parse(root.lateIds));
    const sentRows = root.sent.map(add => ({ sent: true, busy: true, desc: add.title, detail: add.due, glyphs: root.high(add), swatch: root.swatch }));
    // A task the file lists while its add runs stays behind its busy row, so it lands once, where that row stood.
    const sending = new Set(root.sent.map(add => add.title));
    return sentRows.concat(tasks.filter(task => !sending.has(task.title)).map(task => {
      const late = lateIds.has(task.id);
      const priority = Lib.priorityOf(task);
      return {
        id: task.id,
        desc: task.title,
        icon: Glyphs.checkboxOf(task.done),
        glyphs: (priority ? [Glyphs.priorities[priority]] : []).concat(late ? [Glyphs.late] : []),
        detail: task.due ? Clock.when(Clock.parse(task.due), task.due.includes("T"), day) : "",
        swatch: manyLists ? task.color ?? "" : "",
        done: !!task.done,
        hidden: hiding && !!task.done && settled.has(task.id),
        class: late ? "warning" : "",
        verb: task.done ? "untick" : "tick"
      };
    }));
  }

  // A new task's glyphs, Lib.split's: the high one for a leading `!`.
  function high(add) {
    return add.high ? [Glyphs.priorities.high] : [];
  }

  // A setting's values as an action's choices, the one in use active.
  function choicesOf(setting, glyphs) {
    return settings.choices[setting].map(id => ({ id, desc: words[setting][id], brief: words.briefs[setting]?.[id], icon: glyphs[id] ?? "", active: id === root[setting] }));
  }

  // A press takes back its task's queued tick, so a task has at most one running and one queued.
  function select(id) {
    feed({ on: "press", id, tasks, hiding: completed === "hidden" });
  }

  // Refused without a title, so the input keeps the text.
  function submit(text) {
    const from = work;
    feed({ on: "submit", text, tasks: Array.from(state.tasks ?? []), first: state.lists?.[0]?.name, hidden: hiddenLists });
    return work !== from;
  }

  // Lib.step's next state, then its effects in order; a list shown first, as the add's row lands in it.
  function feed(event) {
    const next = Lib.step(work, event);
    for (const effect of next.effects.filter(effect => effect.show)) Kept.set(name + ".hiddenLists", Lib.flip(hiddenLists, effect.show));
    work = next.state;
    for (const effect of next.effects) {
      if (effect.run) {
        toggler.command = commandLine(settings[effect.run.verb], ...effect.run.args);
        toggler.running = true;
      } else if (effect.restart) {
        (effect.restart === "leave" ? leave : settle).restart();
      } else if (effect.sync) {
        exec(settings.sync);
      } else if (effect.prune) {
        pruned++;
      } else if (effect.warn) {
        console.warn("tasks:", settings.file + ": no tasks file; it was never synced, or names the wrong file");
      }
    }
  }

  onStateChanged: {
    feed({ on: "file", tasks: Array.from(state.tasks ?? []), updated: state.updated ?? "", closed: Panels.top === null });
    // Once `tasks` has the change: a task the file adds already due reminds without waiting for the minute.
    Qt.callLater(root.remind);
  }

  // A sync when the file is old (syncAfter), and what is done by then hides; a failed tick is old news by then.
  function refresh() {
    feed({ on: "open", tasks, listed: !!state.tasks });
    if (!updated || Clock.stale(updated, settings.syncAfter)) exec(settings.sync);
  }

  function remind() {
    if (!settings.remind || !state.tasks) return;
    const found = Lib.due(allTasks, reminded, now);
    // A hidden list's are kept as fired, so showing it again reminds of none past.
    for (const task of found.remind.filter(task => !hiddenLists.includes(task.list))) exec(settings.remind, task.title, Clock.time(Clock.parse(task.due)));
    if (!reminded || found.fired.join("\n") !== Array.from(reminded).join("\n")) Kept.set(name + ".reminded", found.fired);
  }

  KeptValue {
    id: keptSort
    key: root.name + ".sort"
  }

  KeptValue {
    id: keptCompleted
    key: root.name + ".completed"
  }

  KeptValue {
    id: keptHidden
    key: root.name + ".hiddenLists"
  }

  KeptValue {
    id: keptReminded
    key: root.name + ".reminded"
  }

  Connections {
    target: Clock

    function onDateChanged() {
      root.remind();
    }
  }

  // Two seconds after the last press, so no row moves under a run of ticks.
  Timer {
    id: leave
    interval: 2000
    onTriggered: root.feed({ on: "leave", tasks: root.tasks })
  }

  Timer {
    id: settle
    interval: 5000
    onTriggered: root.feed({ on: "settle" })
  }

  CommandProcess {
    id: toggler
    onExited: code => root.feed({ on: "exited", code, complaint: toggler.complaint, tasks: Array.from(root.state.tasks ?? []), updated: root.state.updated ?? "", closed: Panels.top === null })
  }
}
