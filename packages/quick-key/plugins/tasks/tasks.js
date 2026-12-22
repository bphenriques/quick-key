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

// As iCalendar ranks them: 1 to 4 high, 5 medium, 6 to 9 low; unset, 0 or past 9, none.
function priorityOf(task) {
  const rank = task.priority ?? 0;
  return rank <= 0 || rank > 9 ? "" : rank < 5 ? "high" : rank === 5 ? "medium" : "low";
}

// Titles in the Set `added` first, those in the Set `settled` (done as the menu opened) last, then by `sort`: the level, or the due's day
// (undated last) then the level, as wristlist orders a day; then by due, then by title. The title only on a tie: localeCompare is a sort's dearest step.
function compare(a, b, sort, settled, added = new Set()) {
  const fresh = added.has(b.title) - added.has(a.title);
  if (fresh) return fresh;
  const done = settled.has(a.id) - settled.has(b.id);
  if (done) return done;
  const level = rank(a) - rank(b);
  return (sort === "priority" ? level : order(dayOf(a), dayOf(b)) || level) || order(a.due ?? "~", b.due ?? "~") || a.title.localeCompare(b.title);
}

function dayOf(task) {
  return (task.due ?? "~").slice(0, 10);
}

// High first, none last.
function rank(task) {
  return ["high", "medium", "low", ""].indexOf(priorityOf(task));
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

// The commands' queue, run one at a time: each job a tick ({ verb: done or reopen, arg: its task's id, title, args }) or an add ({ verb, add, args }).
function ticks(job, id) {
  return !job.add && job.arg === id;
}

// `queue` with `task`'s queued tick taken back, else its tick queued, so a task has at most one running and one queued.
function toggle(queue, task) {
  if (queue.some(job => ticks(job, task.id))) return queue.filter(job => !ticks(job, task.id));
  return queue.concat([{ verb: task.done ? "reopen" : "done", arg: task.id, title: task.title, args: [task.id, task.title] }]);
}

// Whether `id` has a tick queued or `running` (the job running, else null).
function ticking(queue, running, id) {
  return queue.some(job => ticks(job, id)) || !!running && ticks(running, id);
}

// Those ticked under `hidden` since the last leave, given a press on `task`.
function ticked(ticked, task, hiding) {
  return task.done || !hiding ? ticked.filter(other => other !== task.id) : ticked.concat([task.id]);
}

// The ticks shown before the file has them (`pending`, id to done) that `keep(id, done)` keeps.
function kept(pending, keep) {
  return Object.keys(pending).reduce((kept, id) => keep(id, pending[id]) ? Object.assign(kept, { [id]: pending[id] }) : kept, {});
}

// Those still waiting: the file's `tasks` saying otherwise, or a command of their task left.
function waiting(pending, tasks, queue, running) {
  return kept(pending, (id, done) => ticking(queue, running, id) || tasks.find(task => task.id === id)?.done !== done);
}

// Of the ticks run here ({ id, title, done as ticked, updated: the file's then}), those a sync since (the file's `updated`) gave back as they were,
// and those left to check; a sync can lose a tick to another client's change, the server's winning.
function undone(ticks, tasks, updated) {
  const synced = ticks.filter(tick => tick.updated !== updated);
  return {
    undone: synced.filter(tick => tasks.some(task => task.id === tick.id && task.title === tick.title && !!task.done !== tick.done)),
    ticks: ticks.filter(tick => !synced.includes(tick))
  };
}

function listed(tasks, title) {
  return tasks.filter(task => task.title === title).length;
}

// Of the adds `sent`, the titles of those whose command is done and the file lists once more than it did (`listed`), and the rest.
function arrived(sent, tasks) {
  const landed = sent.filter(add => !add.running && listed(tasks, add.title) > add.listed);
  return { landed: landed.map(add => add.title), sent: sent.filter(add => !landed.includes(add)) };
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
