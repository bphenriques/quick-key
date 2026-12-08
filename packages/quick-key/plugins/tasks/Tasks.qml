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
    adding: "Adding" + Words.ellipsis,
    noneDone: "No completed tasks",
    sort: { due: "By due date", priority: "By priority", title: "By title", list: "By list" },
    completed: { hidden: "Hidden", shown: "Shown", only: "Only" },
    addFailed: what => "Could not add " + what,
    tickFailed: what => "Could not tick off " + what,
    reopenFailed: what => "Could not reopen " + what
  })
  // A tick shows before the file has it.
  readonly property var allTasks: {
    const listed = Array.from(state.tasks ?? []);
    // Read after state, whose first read sets pending (onStateChanged): read before, that would loop.
    const pending = root.pending;
    return listed.map(task => Object.prototype.hasOwnProperty.call(pending, task.id) ? Object.assign({}, task, { done: pending[task.id] }) : task);
  }
  // Those of hidden lists left out everywhere, the status too; done ones last: a tick in the visit keeps its digit, so the same key unticks it.
  readonly property var tasks: {
    const [hidden, sort, settled] = [root.hiddenLists, root.sort, root.settled];
    return allTasks.filter(task => !hidden.includes(task.list)).sort((a, b) => Lib.compare(a, b, sort, settled));
  }
  readonly property var hiddenLists: Array.from(keptHidden.value ?? [])
  readonly property var lists: Lib.lists(Array.from(state.tasks ?? []), state.lists ? Array.from(state.lists) : undefined, hiddenLists)
  // Shown as a turn, so no row moves under the keys until it is listed; a failed add gives its text back to the input.
  turn: adding.length > 0 ? { question: adding.join(" · "), text: "", phase: "working", activity: words.adding }
    : refused ? { question: refused, text: failure, phase: "error" } : null
  // Kept over a reload or a restart once the level's actions step it.
  readonly property string sort: keptSort.value ?? settings.sort
  readonly property string completed: keptCompleted.value ?? settings.completed
  // Not in the file yet; their commands run one at a time.
  property var pending: ({})
  property var adding: []
  property var queue: []
  // Until the next one or opening: it shows above the file's own error.
  property string failure: ""
  // While its failure shows.
  property string refused: ""
  readonly property var due: tasks.filter(task => !task.done && task.due && task.due.slice(0, 10) <= today)
  readonly property var late: due.filter(task => Lib.isLate(task, root.now, root.today))
  // A string notifies only when it changes: the rows rebuild as a task turns late, never on a minute alone.
  readonly property string lateIds: JSON.stringify(late.map(task => task.id))
  // What the rows' dates are said from, so they wake once a day.
  readonly property date day: Clock.parse(today)
  readonly property var updated: state.updated ? Clock.parse(state.updated) : null
  // Hidden for the visit, so a tick made in it stays to untick.
  property var settled: new Set()
  // By title and due, kept so a restart repeats none; unset before the first check.
  readonly property var reminded: keptReminded.value
  // With one list, its colour shows on no row.
  readonly property bool manyLists: new Set(tasks.map(task => task.list)).size > 1

  text: ""
  empty: completed === "only" ? words.noneDone : words.none
  actions: ({
    sort: {
      icon: () => root.settings.sortIcons[root.sort] ?? "",
      detail: () => root.words.sort[root.sort].toLowerCase(),
      available: () => true,
      choices: () => root.choicesOf("sort", root.settings.sortIcons),
      choose: id => Kept.set(root.name + ".sort", id)
    },
    completed: {
      icon: () => root.settings.completedIcons[root.completed] ?? "",
      detail: () => root.completed,
      available: () => true,
      choices: () => root.choicesOf("completed", root.settings.completedIcons),
      choose: id => Kept.set(root.name + ".completed", id)
    },
    lists: {
      icon: () => root.settings.listsIcon,
      // How many show, only while some are hidden.
      detail: () => {
        const shown = root.lists.filter(list => list.active).length;
        return shown < root.lists.length ? shown + "/" + root.lists.length : "";
      },
      available: () => true,
      multiple: true,
      choices: () => root.lists,
      choose: id => Kept.set(root.name + ".hiddenLists", Lib.flip(root.hiddenLists, id))
    }
  })
  // At most two characters, so the row holds still.
  detail: {
    const count = late.length || due.length;
    return count > 9 ? "9+" : count > 0 ? String(count) : "";
  }
  tone: late.length > 0 ? "warning" : ""
  glyphs: late.length > 0 ? [Glyphs.late] : []
  error: [refused ? "" : failure, state.error ?? ""].filter(line => line).join("\n")
  // Whatever the order chosen: late first, then by due.
  fields: ({ title: (late.length > 0 ? late : due).slice().sort((a, b) => Lib.order(a.due, b.due))[0]?.title ?? "", count: detail, updated: updated ? Words.updated(Clock.when(updated, true)) : "" })
  fieldTones: ({ updated: Clock.stale(updated, settings.staleAfter) ? "warning" : "" })
  items: {
    const [day, completed, settled, manyLists] = [root.day, root.completed, root.settled, root.manyLists];
    const lateIds = new Set(JSON.parse(root.lateIds));
    return tasks.map(task => {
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
        tone: late ? "warning" : "",
        verb: task.done ? "untick" : "tick"
      };
    });
  }

  // A setting's values as an action's choices, the one in use active.
  function choicesOf(setting, glyphs) {
    return settings.choices[setting].map(id => ({ id, desc: words[setting][id], icon: glyphs[id] ?? "", active: id === root[setting] }));
  }

  // A tick shows at once; its command queues, as each takes the calendar's lock, which a sync may hold too.
  // A press takes back its task's queued tick, so a task has at most one running and one queued.
  function select(id) {
    const task = tasks.find(task => task.id === id);
    if (!task) return;
    failure = "";
    refused = "";
    pending = Object.assign({}, pending, { [id]: !task.done });
    queue = queue.some(job => ticks(job, id)) ? queue.filter(job => !ticks(job, id)) : queue.concat([{ verb: task.done ? "reopen" : "done", arg: id, title: task.title }]);
    next();
  }

  function ticks(job, id) {
    return job.verb !== "add" && job.arg === id;
  }

  // A tick stays shown while its task has a command queued or running.
  function ticking(id) {
    return queue.some(job => ticks(job, id)) || toggler.running && ticks(toggler.job, id);
  }

  // Dim until the file has it.
  function submit(text, after) {
    failure = "";
    refused = "";
    adding = adding.concat([text]);
    queue = queue.concat([{ verb: "add", arg: text, after: after }]);
    next();
  }

  function next() {
    if (toggler.running || queue.length === 0) return;
    // An add takes the ids as it starts, so a sync landing while it waits in the queue adds nothing to it (showArrived).
    toggler.job = queue[0].verb === "add" ? Object.assign({ before: new Set(Array.from(state.tasks ?? []).map(task => task.id)) }, queue[0]) : queue[0];
    queue = queue.slice(1);
    toggler.command = commandLine(settings[toggler.job.verb], toggler.job.arg, ...("title" in toggler.job ? [toggler.job.title] : []));
    toggler.running = true;
  }

  // Once the file says the same with no command of its task left.
  function landed() {
    pending = kept((id, done) => ticking(id) || Array.from(state.tasks ?? []).find(task => task.id === id)?.done !== done);
  }

  // Once the file holds an added title, it needs showing on its own no longer.
  onStateChanged: {
    landed();
    adding = adding.filter(title => !Array.from(state.tasks ?? []).some(task => task.title === title));
    // Once `tasks` has the change: a task the file adds already due reminds without waiting for the minute.
    Qt.callLater(root.remind);
  }

  // An added task's list shows again if hidden, else the task would vanish as it lands; read once, as the add ends, so no later sync's task counts.
  function showArrived(before) {
    reread();
    const landed = Lib.arrived(Array.from(state.tasks ?? []), before);
    if (hiddenLists.some(list => landed.includes(list))) Kept.set(name + ".hiddenLists", hiddenLists.filter(list => !landed.includes(list)));
  }

  function kept(test) {
    return Object.keys(pending).reduce((kept, id) => test(id, pending[id]) ? Object.assign(kept, { [id]: pending[id] }) : kept, {});
  }

  // A sync when the file is old (syncAfter), and what is done by then hides; a failed tick is old news by then.
  function refresh() {
    failure = "";
    refused = "";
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

  // The file never saying so, the tick is dropped and the file's state shown again.
  Timer {
    id: settle
    interval: 5000
    onTriggered: root.pending = root.kept(id => root.ticking(id))
  }

  // In turn; the sync after the last takes them to the server.
  CommandProcess {
    id: toggler
    // { verb, arg, title, after, before }: done or reopen with an id and its title, or add with a title, what runs once added and the ids before it.
    property var job: null
    onExited: code => {
      // Over as its command is, whatever title the file gave it (a command may read a date out of it).
      if (job.verb === "add") root.adding = root.adding.filter(title => title !== job.arg);
      if (code === 0) {
        if (job.verb === "add") {
          root.refused = "";
          root.showArrived(job.before);
        }
        root.exec(job.after);
        root.landed();
        settle.restart();
      }
      if (code !== 0 && job.verb === "add") {
        root.failure = root.words.addFailed(job.arg);
        root.refused = job.arg;
      } else if (code !== 0) {
        // Its queued reverse goes too, which would run against the file's state and fail again.
        root.queue = root.queue.filter(other => !root.ticks(other, job.arg));
        root.pending = root.kept(id => id !== job.arg);
        root.failure = (job.verb === "done" ? root.words.tickFailed : root.words.reopenFailed)(job.title);
      }
      if (root.queue.length > 0) root.next();
      else root.exec(root.settings.sync);
    }
  }
}
