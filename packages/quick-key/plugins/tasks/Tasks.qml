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
    noneDone: "No completed tasks",
    sort: { due: "By due date", priority: "By priority", title: "By title", list: "By list" },
    completed: { hidden: "Hide done", shown: "Show done", only: "Only done" },
    // How an action's detail reads while that choice is current, its label reading alone.
    briefs: { completed: { hidden: "hidden", shown: "shown", only: "only" } },
    prompt: "Title @due, ! first for high",
    // Each with its command's last line on stderr, the reason, when it gave one.
    addFailed: (what, why) => "Could not add \"" + what + "\"" + (why ? ": " + why : ""),
    tickFailed: (what, why) => "Could not tick off \"" + what + "\"" + (why ? ": " + why : ""),
    reopenFailed: (what, why) => "Could not reopen \"" + what + "\"" + (why ? ": " + why : "")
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
    const [hidden, sort, settled, added] = [root.hiddenLists, root.sortShown, root.settled, root.added];
    return allTasks.filter(task => !hidden.includes(task.list)).sort((a, b) => Lib.compare(a, b, sort, settled, added));
  }
  readonly property var hiddenLists: Array.from(keptHidden.value ?? [])
  readonly property var lists: Lib.lists(Array.from(state.tasks ?? []), state.lists ? Array.from(state.lists) : undefined, hiddenLists)
  // Kept over a reload or a restart once the level's actions step it.
  readonly property string sort: keptSort.value ?? settings.sort
  readonly property string completed: keptCompleted.value ?? settings.completed
  // The choice under the menu's cursor ({ sort } or { completed }), which the tasks show until it is picked or put back; never kept.
  property var previewing: ({})
  readonly property string sortShown: previewing.sort ?? sort
  readonly property string completedShown: previewing.completed ?? completed
  // Not in the file yet; their commands run one at a time.
  property var pending: ({})
  property var queue: []
  // Until the next one or opening: it shows above the file's own error.
  property string failure: ""
  // An add failed with the menu closed (C-S-RET): its failure and text stay over the next opening.
  property bool unseen: false
  // A failed add's text, back in the input (`add`'s text) until the next add or opening.
  property string givenBack: ""
  // Each a busy row at the top until its command is done and the file lists its title once more: Lib.split's, its text, `running` and `listed`.
  property var sent: []
  // Titles landed in the visit, first where their sent rows stood, so a task never lands past a docked list's limit.
  property var added: new Set()
  readonly property var due: tasks.filter(task => !task.done && task.due && task.due.slice(0, 10) <= today)
  readonly property var late: due.filter(task => Lib.isLate(task, root.now, root.today))
  // A string notifies only when it changes: the rows rebuild as a task turns late, never on a minute alone.
  readonly property string lateIds: JSON.stringify(late.map(task => task.id))
  // What the rows' dates are said from, so they wake once a day.
  readonly property date day: Clock.parse(today)
  readonly property var updated: state.updated ? Clock.parse(state.updated) : null
  // Hidden for the visit; one ticked in it joins them as `leave` fires, the same key unticking it meanwhile.
  property var settled: new Set()
  // Ticked off under `hidden` since `leave` last fired.
  property var ticked: []
  // By title and due, kept so a restart repeats none; unset before the first check.
  readonly property var reminded: keptReminded.value
  // With one list, its colour shows on no row.
  readonly property bool manyLists: new Set(tasks.map(task => task.list)).size > 1
  // The first list's, where an add lands, so a new task's glyphs line up with the tasks'.
  readonly property string swatch: manyLists ? state.lists?.[0]?.color ?? "" : ""

  text: ""
  empty: completedShown === "only" ? words.noneDone : lists.some(list => !list.active) ? words.noneShown : words.none
  actions: ({
    sort: {
      icon: () => root.settings.sortIcons[root.sort] ?? "",
      detail: () => root.words.sort[root.sort].toLowerCase(),
      available: () => true,
      choices: () => root.choicesOf("sort", root.settings.sortIcons),
      preview: id => root.previewing = id === null ? {} : { sort: id },
      choose: id => Kept.set(root.name + ".sort", id)
    },
    completed: {
      icon: () => root.settings.completedIcons[root.completed] ?? "",
      detail: () => root.words.briefs.completed[root.completed],
      available: () => true,
      choices: () => root.choicesOf("completed", root.settings.completedIcons),
      preview: id => root.previewing = id === null ? {} : { completed: id },
      choose: id => Kept.set(root.name + ".completed", id)
    },
    lists: {
      icon: () => "\u{F0279}", // md-format_list_bulleted
      detail: () => Words.shownOf(root.lists.filter(list => list.active).length, root.lists.length),
      // Nothing to choose with one list, unless it is hidden, which would leave it so.
      available: () => root.lists.length > 1 || root.lists.some(list => !list.active),
      multiple: true,
      choices: () => root.lists,
      choose: id => Kept.set(root.name + ".hiddenLists", Lib.flip(root.hiddenLists, id))
    },
    add: {
      // None, so the bar keeps every label (docs/src/menu-detail.md#a-crowded-bar); `+` reads as one.
      icon: () => "",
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
  fields: ({ title: (late.length > 0 ? late : due).slice().sort((a, b) => Lib.order(a.due, b.due))[0]?.title ?? "", count: detail, updated: updated ? Words.updated(Clock.when(updated, true)) : "" })
  fieldTones: ({ updated: Clock.stale(updated, settings.staleAfter) ? "warning" : "" })
  items: {
    const [day, completed, settled, manyLists] = [root.day, root.completedShown, root.settled, root.manyLists];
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
        // Showing only the done ones, when each was done.
        detail: completed === "only" && task.done && task.completed ? Clock.recent(Clock.parse(task.completed), day)
          : task.due ? Clock.when(Clock.parse(task.due), task.due.includes("T"), day) : "",
        swatch: manyLists ? task.color ?? "" : "",
        done: !!task.done,
        hidden: completed === "hidden" ? !!task.done && settled.has(task.id) : completed === "only" && !task.done && !settled.has(task.id),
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

  // A tick shows at once; its command queues, as each takes the calendar's lock, which a sync may hold too.
  // A press takes back its task's queued tick, so a task has at most one running and one queued.
  function select(id) {
    const task = tasks.find(task => task.id === id);
    if (!task) return;
    failure = "";
    pending = Object.assign({}, pending, { [id]: !task.done });
    ticked = task.done || completedShown !== "hidden" ? ticked.filter(other => other !== id) : ticked.concat([id]);
    leave.restart();
    queue = queue.some(job => ticks(job, id)) ? queue.filter(job => !ticks(job, id)) : queue.concat([{ verb: task.done ? "reopen" : "done", arg: id, title: task.title, args: [id, task.title] }]);
    next();
  }

  function ticks(job, id) {
    return !job.add && job.arg === id;
  }

  // A tick stays shown while its task has a command queued or running.
  function ticking(id) {
    return queue.some(job => ticks(job, id)) || toggler.running && ticks(toggler.job, id);
  }

  // Busy at the top until the file lists it; refused without a title, so the input keeps the text.
  function submit(text) {
    const add = Object.assign({ text, running: true }, Lib.split(text));
    if (!add.title) return false;
    add.listed = listed(add.title);
    failure = "";
    givenBack = "";
    // An add goes to the first list (Settings.add), shown if hidden, else the task would vanish as it lands; only a file naming its lists says which.
    const first = state.lists?.[0]?.name;
    if (hiddenLists.includes(first)) Kept.set(name + ".hiddenLists", Lib.flip(hiddenLists, first));
    sent = sent.concat([add]);
    queue = queue.concat([{ verb: "add", add, args: [add.title, add.due, add.high ? "high" : ""] }]);
    next();
    return true;
  }

  function next() {
    if (toggler.running || queue.length === 0) return;
    toggler.job = queue[0];
    queue = queue.slice(1);
    toggler.command = commandLine(settings[toggler.job.verb], ...toggler.job.args);
    toggler.running = true;
  }

  // Once the file says the same with no command of its task left.
  function landed() {
    pending = kept((id, done) => ticking(id) || Array.from(state.tasks ?? []).find(task => task.id === id)?.done !== done);
  }

  function listed(title) {
    return Array.from(state.tasks ?? []).filter(task => task.title === title).length;
  }

  // A sent task leaves the top once its command is done and the file lists its title once more, a title already listed included.
  function arrived() {
    const landed = sent.filter(add => !add.running && listed(add.title) > add.listed);
    if (landed.length > 0) added = new Set([...added, ...landed.map(add => add.title)]);
    sent = sent.filter(add => !landed.includes(add));
  }

  onStateChanged: {
    landed();
    arrived();
    // Once `tasks` has the change: a task the file adds already due reminds without waiting for the minute.
    Qt.callLater(root.remind);
  }

  function kept(test) {
    return Object.keys(pending).reduce((kept, id) => test(id, pending[id]) ? Object.assign(kept, { [id]: pending[id] }) : kept, {});
  }

  // A sync when the file is old (syncAfter), and what is done by then hides; a failed tick is old news by then.
  function refresh() {
    failure = unseen ? failure : "";
    givenBack = unseen ? givenBack : "";
    unseen = false;
    if (added.size > 0) added = new Set();
    const done = Lib.settle(tasks, settled);
    if (done !== settled) settled = done;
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
    onTriggered: {
      const gone = root.tasks.filter(task => task.done && root.ticked.includes(task.id)).map(task => task.id);
      root.ticked = [];
      if (gone.length === 0) return;
      root.settled = new Set([...root.settled, ...gone]);
      root.pruned++;
    }
  }

  // The file never saying so, the tick is dropped and the file's state shown again.
  Timer {
    id: settle
    interval: 5000
    onTriggered: {
      root.pending = root.kept(id => root.ticking(id));
      root.sent = root.sent.filter(add => add.running);
    }
  }

  // In turn; the sync after the last takes them to the server.
  CommandProcess {
    id: toggler
    // { verb, args }: done or reopen with `arg` its id and `title`, or add with `add`, its row's.
    property var job: null
    onExited: code => {
      if (code === 0) {
        if (job.add) job.add.running = false;
        root.landed();
        root.arrived();
        settle.restart();
      } else if (job.add) {
        root.sent = root.sent.filter(add => add !== job.add);
        root.failure = root.words.addFailed(job.add.title, toggler.complaint);
        root.givenBack = job.add.text;
        root.unseen = Panels.top === null;
      } else {
        // Its queued reverse goes too, which would run against the file's state and fail again.
        root.queue = root.queue.filter(other => !root.ticks(other, job.arg));
        root.pending = root.kept(id => id !== job.arg);
        root.failure = (job.verb === "done" ? root.words.tickFailed : root.words.reopenFailed)(job.title, toggler.complaint);
      }
      if (root.queue.length > 0) root.next();
      else root.exec(root.settings.sync);
    }
  }
}
