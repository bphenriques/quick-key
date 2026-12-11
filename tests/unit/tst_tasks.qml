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
    compare([0, 1, 4, 5, 6, 9].map(priority => Tasks.priorityOf({ priority })).concat(Tasks.priorityOf({})), ["", "high", "high", "", "low", "low", ""]);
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
    compare(sorted("due", []), "a,e,f,b,c,d");
    compare(sorted("due", ["e"], ["Undated"]), "d,a,f,b,c,e");
    compare(sorted("due", ["e"]), "a,f,b,c,d,e");
    compare(sorted("priority", ["e"]), "b,a,f,c,d,e");
    compare(sorted("title", ["e"]), "a,c,b,f,d,e");
    compare(sorted("list", ["e"]), "f,b,d,a,c,e");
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

  function test_flip() {
    compare(Tasks.flip([], "home"), ["home"]);
    compare(Tasks.flip(["home", "work"], "home"), ["work"]);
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
