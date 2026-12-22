import QtQuick
import QtTest
import "tasks.js" as Tasks

// At a fixed minute (25 November 2026, 14:00).
TestCase {
  name: "tasks"

  readonly property string now: "2026-11-25T14:00"
  readonly property string today: "2026-11-25"

  // A timed task is late once its minute has passed, today too; one due today without a time only from tomorrow.
  function test_isLate() {
    verify(Tasks.isLate({ due: "2026-11-25T13:59" }, now, today));
    verify(!Tasks.isLate({ due: now }, now, today));
    verify(!Tasks.isLate({ due: today }, now, today));
    verify(Tasks.isLate({ due: "2026-11-24" }, now, today));
    verify(!Tasks.isLate({ due: "2026-11-25T13:59", done: true }, now, today));
    verify(!Tasks.isLate({}, now, today));
  }

  function test_priorityOf() {
    compare([0, 1, 4, 5, 6, 9, 10].map(priority => Tasks.priorityOf({ priority })).concat(Tasks.priorityOf({})), ["", "high", "high", "medium", "low", "low", "", ""]);
  }

  // Those added in the visit first, those settled after the rest, then by the order chosen, then by due (undated last), then by title; priority 1 first, none last.
  function test_compare() {
    const tasks = [
      { id: "d", title: "Undated", list: "home" },
      { id: "c", title: "Later", list: "work", due: "2026-11-26" },
      { id: "b", title: "Now", list: "home", priority: 1, due: now },
      { id: "a", title: "Late", list: "work", priority: 5, due: "2026-11-24" },
      { id: "e", title: "Ticked", list: "home", due: "2026-11-24" },
      { id: "f", title: "Today", list: "home", due: today }
    ];
    const sorted = (sort, settled, added) => tasks.slice().sort((a, b) => Tasks.compare(a, b, sort, new Set(settled), added && new Set(added))).map(task => task.id).join();
    compare(sorted("due", []), "a,e,b,f,c,d");
    compare(sorted("due", ["e"], ["Undated"]), "d,a,b,f,c,e");
    compare(sorted("due", ["e"]), "a,b,f,c,d,e");
    compare(sorted("priority", ["e"]), "b,a,f,c,d,e");
  }

  // By level, not by rank: of two high, the sooner first; in a day, the level before the time.
  function test_compare_levels() {
    const tasks = [
      { id: "a", title: "Top", priority: 1, due: "2026-11-27" },
      { id: "b", title: "High", priority: 4, due: "2026-11-26" },
      { id: "c", title: "Low", priority: 9, due: "2026-11-26T09:00" },
      { id: "d", title: "Medium", priority: 5, due: "2026-11-26T18:00" }
    ];
    const sorted = sort => tasks.slice().sort((a, b) => Tasks.compare(a, b, sort, new Set())).map(task => task.id).join();
    compare(sorted("priority"), "b,a,d,c");
    compare(sorted("due"), "b,d,c,a");
  }

  // The done ones as the menu opens; the same Set while they are the same, so nothing sorts again.
  function test_settle() {
    const tasks = [{ id: "a", done: true }, { id: "b" }, { id: "c", done: true }];
    const settled = Tasks.settle(tasks, new Set());
    compare(Array.from(settled).sort(), ["a", "c"]);
    verify(Tasks.settle(tasks, settled) === settled);
    compare(Array.from(Tasks.settle(tasks.slice(1), settled)), ["c"]);
    compare(Array.from(Tasks.settle([{ id: "a", done: true }, { id: "d", done: true }], settled)).sort(), ["a", "d"]);
  }

  // Once each as it falls due, however late the check; a first check, none fired yet, reminds only this minute's and keeps the rest as fired.
  function test_due() {
    const tasks = [
      { title: "Now", due: now },
      { title: "Missed", due: "2026-11-25T13:55" },
      { title: "Soon", due: "2026-11-25T14:05" },
      { title: "Done", due: "2026-11-25T13:00", done: true },
      { title: "Undated" },
      { title: "Today", due: today }
    ];
    const first = Tasks.due(tasks, undefined, now);
    compare(first.remind.map(task => task.title), ["Now"]);
    compare(first.fired, ["Now " + now, "Missed 2026-11-25T13:55"]);
    const unseen = Tasks.due(tasks, [], now);
    compare(unseen.remind.map(task => task.title), ["Now", "Missed"]);
    const again = Tasks.due(tasks, unseen.fired, now);
    compare(again.remind, []);
    compare(again.fired, unseen.fired);
    // One the file no longer lists is forgotten.
    compare(Tasks.due(tasks.slice(1), unseen.fired, now).fired, ["Missed 2026-11-25T13:55"]);
  }

  // Unnamed, by name whatever the file's order, the first colour given, shown unless hidden; a task without a list names none.
  function test_lists() {
    const tasks = [{ list: "work" }, { list: "home" }, { list: "work", color: "#4285f4" }, { list: "work", color: "#000000" }, {}];
    compare(Tasks.lists(tasks, undefined, ["home"]), [{ id: "home", desc: "home", dot: "", active: false }, { id: "work", desc: "work", dot: "#4285f4", active: true }]);
    compare(Tasks.lists([], undefined, []), []);
  }

  // Named, in the file's order with its colours, a hidden one and one no task names listed too; a task's own colour and list ignored.
  function test_named_lists() {
    const named = [{ name: "work", color: "#4285f4" }, { name: "home", color: "#ff8c00" }, { name: "empty", color: "#00ff00" }];
    compare(Tasks.lists([{ list: "home", color: "#000000" }, { list: "other" }], named, ["work"]), [{ id: "work", desc: "work", dot: "#4285f4", active: false },
      { id: "home", desc: "home", dot: "#ff8c00", active: true }, { id: "empty", desc: "empty", dot: "#00ff00", active: true }]);
    compare(Tasks.lists([{ list: "home" }], [], []), []);
  }

  // A press queues its task's tick, a second takes it back; an add of the same title never counts as its tick.
  function test_toggle() {
    const open = { id: "a", title: "Pay rent" };
    const add = { verb: "add", add: { title: "Pay rent" }, args: ["Pay rent", "", ""] };
    const queued = Tasks.toggle([add], open);
    compare(queued, [add, { verb: "done", arg: "a", title: "Pay rent", args: ["a", "Pay rent"] }]);
    compare(Tasks.toggle(queued, open), [add]);
    compare(Tasks.toggle([], { id: "b", title: "Call", done: true })[0].verb, "reopen");
  }

  function test_ticking() {
    const job = { verb: "done", arg: "a", title: "A", args: ["a", "A"] };
    verify(Tasks.ticking([job], null, "a"));
    verify(Tasks.ticking([], job, "a"));
    verify(!Tasks.ticking([job], null, "b"));
    verify(!Tasks.ticking([{ verb: "add", add: {}, arg: "a" }], null, "a"));
  }

  // Ticked under `hidden` since `leave` last fired: a tick joins, an untick or any tick while shown leaves.
  function test_ticked() {
    compare(Tasks.ticked(["b"], { id: "a" }, true), ["b", "a"]);
    compare(Tasks.ticked(["a", "b"], { id: "a", done: true }, true), ["b"]);
    compare(Tasks.ticked(["a", "b"], { id: "a" }, false), ["b"]);
  }

  // A tick stays pending while its task has a command left or the file says otherwise.
  function test_waiting() {
    const pending = { a: true, b: true, c: false };
    const file = [{ id: "a", done: true }, { id: "b" }, { id: "c", done: true }];
    compare(Tasks.waiting(pending, file, [], null), { b: true, c: false });
    compare(Tasks.waiting(pending, file, [], { arg: "a" }), pending);
    compare(Tasks.waiting({ d: true }, file, [], null), { d: true });
    compare(Tasks.kept(pending, (id, done) => done), { a: true, b: true });
  }

  // Once a sync is in, a tick it gave back is undone; one it kept, or whose task is gone, is not; those before it wait.
  function test_undone() {
    const ticks = [{ id: "a", title: "A", done: true, updated: "T1" }, { id: "b", title: "B", done: false, updated: "T1" },
      { id: "c", title: "C", done: true, updated: "T1" }, { id: "d", title: "D", done: true, updated: "T2" }];
    const file = [{ id: "a", title: "A", done: false }, { id: "b", title: "B" }, { id: "d", title: "D" }];
    compare(Tasks.undone(ticks, file, "T2"), { undone: [ticks[0]], ticks: [ticks[3]] });
    compare(Tasks.undone(ticks.slice(0, 3), file, "T1"), { undone: [], ticks: ticks.slice(0, 3) });
  }

  // An add leaves the top once its command is done and the file lists its title once more than when sent.
  function test_arrived() {
    const file = [{ title: "Pay rent" }, { title: "Pay rent" }, { title: "Call" }];
    const sent = [{ title: "Pay rent", listed: 1 }, { title: "Call", listed: 1 }, { title: "Mail", listed: 0 }, { title: "Pay rent", listed: 1, running: true }];
    compare(Tasks.arrived(sent, file), { landed: ["Pay rent"], sent: sent.slice(1) });
    compare(Tasks.arrived([], file), { landed: [], sent: [] });
  }

  function test_flip() {
    compare(Tasks.flip([], "home"), ["home"]);
    compare(Tasks.flip(["home", "work"], "home"), ["work"]);
  }

  // The write path's events, each step from the last: { state, effects } after the last, and every step's effects.
  function steps(events, from = Tasks.initial()) {
    return events.reduce((done, event) => {
      const next = Tasks.step(done.state, event);
      return { state: next.state, effects: next.effects, all: done.all.concat(next.effects) };
    }, { state: from, effects: [], all: [] });
  }

  readonly property var file: [{ id: "a", title: "Pay rent", done: false }, { id: "b", title: "Call", done: true }, { id: "d", title: "Undated", done: false }]

  function fileWith(id, done) {
    return file.map(task => task.id === id ? Object.assign({}, task, { done }) : task);
  }

  // A tick shows at once and runs, the leave timer restarted; done, the settle timer restarts and a sync follows; the file saying so, it lands.
  function test_step_tick() {
    const pressed = steps([{ on: "press", id: "a", tasks: file, hiding: true }]);
    compare(pressed.state.pending, { a: true });
    const job = { verb: "done", arg: "a", title: "Pay rent", args: ["a", "Pay rent"] };
    compare(pressed.state.running, job);
    compare(pressed.state.queue, []);
    compare(pressed.state.ticked, ["a"]);
    compare(pressed.effects, [{ restart: "leave" }, { run: job }]);
    const exited = steps([{ on: "exited", code: 0, tasks: file, updated: "T1" }], pressed.state);
    compare(exited.state.running, null);
    compare(exited.state.pending, { a: true });
    compare(exited.state.unsynced, [{ id: "a", title: "Pay rent", done: true, updated: "T1" }]);
    compare(exited.effects, [{ restart: "settle" }, { sync: true }]);
    compare(steps([{ on: "file", tasks: fileWith("a", true), updated: "T1" }], exited.state).state.pending, {});
    compare(steps([{ on: "press", id: "gone", tasks: file, hiding: true }]).effects, []);
  }

  // A second press takes back its queued tick, the row back as the file has it; a burst of four on one task runs two commands at most.
  function test_step_untick() {
    const busy = steps([{ on: "press", id: "d", tasks: file, hiding: true }]).state;
    const back = steps([{ on: "press", id: "a", tasks: file, hiding: true }, { on: "press", id: "a", tasks: fileWith("a", true), hiding: true }], busy);
    compare(back.state.queue, []);
    compare(back.state.pending, { d: true, a: false });
    compare(back.state.ticked, ["d"]);
    const burst = steps(["a", "a", "a", "a"].map((id, i) => ({ on: "press", id, tasks: fileWith("a", i % 2 === 1), hiding: true })));
    compare(burst.all.filter(effect => effect.run).length, 1);
    compare(burst.state.queue.map(job => job.verb), ["reopen"]);
    compare(burst.state.pending, { a: false });
    const done = steps([{ on: "exited", code: 0, tasks: file, updated: "" }, { on: "exited", code: 0, tasks: file, updated: "" }], burst.state);
    compare(done.all.filter(effect => effect.run).map(effect => effect.run.verb), ["reopen"]);
    compare(done.state.pending, {});
  }

  // Commands run one at a time: an add queues behind a running tick, runs as it exits with no sync between, and the last one's exit syncs.
  function test_step_queue() {
    const queued = steps([{ on: "press", id: "a", tasks: file, hiding: false }, { on: "submit", text: "Mail @fri", tasks: file, first: "home", hidden: [] }]);
    compare(queued.effects, []);
    compare(queued.state.queue.map(job => job.verb), ["add"]);
    compare(queued.state.queue[0].args, ["Mail", "fri", ""]);
    const next = steps([{ on: "exited", code: 0, tasks: file, updated: "" }], queued.state);
    compare(next.effects, [{ restart: "settle" }, { run: queued.state.queue[0] }]);
    compare(steps([{ on: "exited", code: 0, tasks: file, updated: "" }], next.state).effects, [{ restart: "settle" }, { sync: true }]);
  }

  // A sent add is busy till its command is done and the file lists its title once more; landed, it joins `added`; the add held is never changed.
  function test_step_arrived() {
    const sent = steps([{ on: "submit", text: "! Call @mon", tasks: file, first: "home", hidden: [] }]);
    const add = sent.state.sent[0];
    compare(add, { text: "! Call @mon", running: true, title: "Call", due: "mon", high: true, listed: 1 });
    compare(sent.effects, [{ run: { verb: "add", add, args: ["Call", "mon", "high"] } }]);
    const twin = file.concat([{ id: "x", title: "Call" }]);
    compare(steps([{ on: "file", tasks: twin, updated: "" }], sent.state).state.sent, [add]);
    const exited = steps([{ on: "exited", code: 0, tasks: file, updated: "" }], sent.state);
    compare(exited.state.sent, [Object.assign({}, add, { running: false })]);
    verify(add.running);
    const landed = steps([{ on: "file", tasks: twin, updated: "" }], exited.state).state;
    compare(landed.sent, []);
    compare(Array.from(landed.added), ["Call"]);
    compare(steps([{ on: "exited", code: 0, tasks: twin, updated: "" }], sent.state).state.sent, []);
  }

  // Refused without a title, the state as it was; a hidden first list is shown as the add is asked, another hidden list left so.
  function test_step_submit() {
    const from = Tasks.initial();
    verify(Tasks.step(from, { on: "submit", text: "! @fri", tasks: file, first: "home", hidden: ["home"] }).state === from);
    compare(steps([{ on: "submit", text: "Mail", tasks: file, first: "home", hidden: ["work", "home"] }]).effects[0], { show: "home" });
    compare(steps([{ on: "submit", text: "Mail", tasks: file, first: "home", hidden: ["work"] }]).effects.filter(effect => effect.show), []);
    compare(steps([{ on: "submit", text: "Mail", tasks: file, first: undefined, hidden: ["work"] }]).effects.filter(effect => effect.show), []);
  }

  // The settle timer drops the ticks no command is left for, the file never saying so, and the sent adds whose command is done.
  function test_step_kept() {
    const two = steps([{ on: "press", id: "a", tasks: file, hiding: false }, { on: "press", id: "d", tasks: file, hiding: false },
      { on: "submit", text: "Mail", tasks: file, first: "home", hidden: [] }]).state;
    const settled = steps([{ on: "exited", code: 0, tasks: file, updated: "" }, { on: "settle" }], two).state;
    compare(settled.pending, { d: true });
    const stuck = steps([{ on: "exited", code: 0, tasks: file, updated: "" }, { on: "exited", code: 0, tasks: file, updated: "" }, { on: "settle" }], settled).state;
    compare(stuck.pending, {});
    compare(stuck.sent, []);
    const running = steps([{ on: "submit", text: "Mail", tasks: file, first: "home", hidden: [] }, { on: "settle" }]).state;
    compare(running.sent.length, 1);
  }

  // A failed tick shows the file's state again, its queued reverse dropped too, and says which and why; then the next runs, or a sync.
  function test_step_failed_tick() {
    const burst = steps([{ on: "press", id: "d", tasks: file, hiding: false }, { on: "press", id: "d", tasks: fileWith("d", true), hiding: false },
      { on: "press", id: "a", tasks: file, hiding: false }]).state;
    const failed = steps([{ on: "exited", code: 1, complaint: "tasks changed", tasks: file, updated: "" }], burst);
    compare(failed.state.pending, { a: true });
    compare(failed.state.failures, [{ verb: "done", title: "Undated", why: "tasks changed" }]);
    compare(failed.effects.map(effect => effect.run?.arg), ["a"]);
    compare(steps([{ on: "exited", code: 1, complaint: "", tasks: file, updated: "" }], failed.state).effects, [{ sync: true }]);
    compare(steps([{ on: "press", id: "a", tasks: file, hiding: false }], failed.state).state.failures, []);
  }

  // A failed add drops its row and gives its text back, the failure kept over the next opening if the menu was closed.
  function test_step_failed_add() {
    const sent = steps([{ on: "submit", text: "Fail @someday", tasks: file, first: "home", hidden: [] }]).state;
    const failed = steps([{ on: "exited", code: 1, complaint: "no such day", tasks: file, updated: "", closed: true }], sent);
    compare(failed.state.sent, []);
    compare(failed.state.failures, [{ verb: "add", title: "Fail", why: "no such day" }]);
    compare(failed.state.givenBack, "Fail @someday");
    compare(failed.effects, [{ sync: true }]);
    const kept = steps([{ on: "open", tasks: file, listed: true }], failed.state).state;
    compare([kept.failures.length, kept.givenBack, kept.unseen], [1, "Fail @someday", false]);
    const gone = steps([{ on: "open", tasks: file, listed: true }], kept).state;
    compare([gone.failures.length, gone.givenBack], [0, ""]);
    compare(steps([{ on: "exited", code: 1, complaint: "", tasks: file, updated: "", closed: false }], sent).state.unseen, false);
  }

  // A sync after a tick that gives it back says so; one that keeps it says nothing; before a sync, nothing is checked.
  function test_step_changed_elsewhere() {
    const ticked = steps([{ on: "press", id: "a", tasks: file, hiding: false }, { on: "press", id: "b", tasks: file, hiding: false },
      { on: "exited", code: 0, tasks: file, updated: "T1" }, { on: "exited", code: 0, tasks: file, updated: "T1" }]).state;
    compare(ticked.unsynced.map(tick => tick.id), ["a", "b"]);
    verify(steps([{ on: "file", tasks: file, updated: "T1" }], ticked).state.unsynced === ticked.unsynced);
    const synced = steps([{ on: "file", tasks: fileWith("b", false), updated: "T2", closed: true }], ticked).state;
    compare(synced.unsynced, []);
    compare(synced.failures, [{ verb: "done", title: "Pay rent", elsewhere: true }]);
    verify(synced.unseen);
    compare(steps([{ on: "file", tasks: fileWith("a", true).map(task => task.id === "b" ? Object.assign({}, task, { done: false }) : task), updated: "T2" }], ticked).state.failures, []);
  }

  // Ticked under hidden, a task leaves as the leave timer fires and the level prunes; one ticked and unticked meanwhile stays.
  function test_step_leave() {
    const ticked = steps([{ on: "press", id: "a", tasks: file, hiding: true }, { on: "press", id: "d", tasks: file, hiding: true },
      { on: "press", id: "d", tasks: fileWith("d", true), hiding: true }]).state;
    const left = steps([{ on: "leave", tasks: fileWith("a", true) }], ticked);
    compare(Array.from(left.state.settled), ["a"]);
    compare(left.state.ticked, []);
    compare(left.effects, [{ prune: true }]);
    const none = steps([{ on: "leave", tasks: file }], ticked);
    verify(none.state.settled === ticked.settled);
    compare(none.effects, []);
  }

  // Opening: the visit's added go, the done ones settle, the same Set kept when they are the same; a missing file warns once.
  function test_step_open() {
    const opened = steps([{ on: "open", tasks: file, listed: false }, { on: "open", tasks: file, listed: false }]);
    compare(opened.all, [{ warn: true }]);
    verify(opened.state.warned);
    compare(Array.from(opened.state.settled), ["b"]);
    const again = Tasks.step(opened.state, { on: "open", tasks: file, listed: true }).state;
    verify(again.settled === opened.state.settled && again.added === opened.state.added);
    const landed = Object.assign({}, again, { added: new Set(["Call"]) });
    compare(Tasks.step(landed, { on: "open", tasks: file, listed: true }).state.added.size, 0);
  }

  // The due after the last ` @` whatever it says, a leading `!` alone marking it high; the rest is the title, trimmed.
  function test_split() {
    compare(Tasks.split("Pay rent @fri 18:00"), { title: "Pay rent", due: "fri 18:00", high: false });
    compare(Tasks.split(" ! Mail bob@home.pt @amanhã @ 9h"), { title: "Mail bob@home.pt @amanhã", due: "9h", high: true });
    compare(Tasks.split("Fix it!"), { title: "Fix it!", due: "", high: false });
    compare(Tasks.split("!!"), { title: "!", due: "", high: true });
    compare(Tasks.split("@fri"), { title: "@fri", due: "", high: false });
    compare(Tasks.split("Ping @maria about rent @"), { title: "Ping @maria about rent", due: "", high: false });
  }
}
