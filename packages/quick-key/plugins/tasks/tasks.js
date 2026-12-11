.pragma library

// Pure: `now` and `today` are the file's minute and day keys (Clock.minuteKey, Clock.dayKey), fixed by tests/unit.

// Dates by code point: a locale may sort the undated mark (~) before digits.
function order(a, b) {
  return a < b ? -1 : a > b ? 1 : 0;
}

// A timed task is late once its minute has passed, one without a time from the day after.
function isLate(task, now, today) {
  return !task.done && !!task.due && (task.due.includes("T") ? task.due < now : task.due < today);
}

// As iCalendar ranks them: 1 to 4 high, 6 to 9 low; medium (5), unset or 0, none.
function priorityOf(task) {
  const rank = task.priority ?? 0;
  return rank <= 0 || rank === 5 ? "" : rank < 5 ? "high" : "low";
}

// Titles in the Set `added` first, those in the Set `settled` (done as the menu opened) last, then by `sort`, then by due (undated last), then by title;
// priority 1 first, none last. The title only on a tie: localeCompare is a sort's dearest step.
function compare(a, b, sort, settled, added = new Set()) {
  const fresh = added.has(b.title) - added.has(a.title);
  if (fresh) return fresh;
  const done = settled.has(a.id) - settled.has(b.id);
  if (done) return done;
  const due = order(a.due ?? "~", b.due ?? "~");
  if (sort === "title") return a.title.localeCompare(b.title) || due;
  if (sort === "priority") return rank(a) - rank(b) || due || a.title.localeCompare(b.title);
  if (sort === "list") return order(a.list ?? "", b.list ?? "") || due || a.title.localeCompare(b.title);
  return due || a.title.localeCompare(b.title);
}

function rank(task) {
  return task.priority > 0 ? task.priority : 10;
}

// The done ones' ids as a Set, `settled` itself when it holds the same, so a reopened menu sorts nothing again.
function settle(tasks, settled) {
  const done = tasks.filter(task => task.done).map(task => task.id);
  return done.length === settled.size && done.every(id => settled.has(id)) ? settled : new Set(done);
}

// Open timed tasks once due, however late the check (a suspend, the shell off): those to remind, and all `fired` by title and due, unlisted ones forgotten.
// With none fired yet (`reminded` unset), only this minute's remind.
function due(tasks, reminded, now) {
  const key = task => task.title + " " + task.due;
  const timed = tasks.filter(task => task.due && task.due.includes("T"));
  const fired = Array.from(reminded ?? []).filter(each => timed.some(task => key(task) === each));
  const remind = [];
  for (const task of timed) {
    if (task.done || task.due > now || fired.includes(key(task))) continue;
    fired.push(key(task));
    if (reminded || task.due === now) remind.push(task);
  }
  return { remind, fired };
}

// The lists the file names (`named`), in its order; else those the tasks name, by name so their digits hold, each with the first colour a task of it gives.
// Each shown unless in `hidden`.
function lists(tasks, named, hidden) {
  const colours = new Map();
  if (named) for (const list of named) colours.set(list.name, list.color ?? "");
  else for (const task of tasks) if (task.list && !colours.get(task.list)) colours.set(task.list, task.color ?? "");
  const names = Array.from(colours.keys());
  if (!named) names.sort((a, b) => a.localeCompare(b));
  return names.map(name => ({ id: name, desc: name, dot: colours.get(name), active: !hidden.includes(name) }));
}

// `hidden` with the list `name` shown if hidden, else hidden.
function flip(hidden, name) {
  return hidden.includes(name) ? hidden.filter(other => other !== name) : hidden.concat([name]);
}

// A new task's text, split and never read: a leading `!` marks it high, the text after the last ` @` is its due as typed.
function split(text) {
  const at = text.lastIndexOf(" @");
  const head = (at < 0 ? text : text.slice(0, at)).trim();
  const high = head.startsWith("!");
  return { title: (high ? head.slice(1) : head).trim(), due: at < 0 ? "" : text.slice(at + 2).trim(), high };
}
