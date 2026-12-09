.pragma library

.import "clock.js" as Dates

// Pure: each takes `now`, so a unit test fixes it (tests/unit).

// Text on one line, as a row shows it: an address often comes as several.
function line(text) {
  return (text ?? "").trim().replace(/\s*\n\s*/g, ", ");
}

// The file's calendars in its order, each { name, color, hidden }: hidden as `kept` says by name, else as the file does.
function calendars(json, kept) {
  return Array.from(json.calendars ?? []).filter(calendar => typeof calendar?.name === "string" && calendar.name !== "")
    .map(calendar => ({ name: calendar.name, color: calendar.color ?? "", hidden: kept?.[calendar.name] ?? !!calendar.hidden }));
}

// `kept` with one calendar flipped, keeping only what differs from the file, so a default changed there reaches those never flipped.
function toggled(json, kept, name) {
  const now = Object.assign({}, kept);
  const calendar = calendars(json, kept).find(calendar => calendar.name === name);
  if (!calendar) return now;
  if (!calendar.hidden === calendars(json, {}).find(given => given.name === name).hidden) delete now[name];
  else now[name] = !calendar.hidden;
  return now;
}

// The calendar `event` names, when `calendars` lists it, else "": a name the file's list lacks is none it shows.
function calendarOf(event, calendars) {
  return calendars.some(calendar => calendar.name === event?.calendar) ? event.calendar : "";
}

// Each colour of `events` once, in their calendars' order, so a calendar's dot keeps its place; those of no listed calendar after, as they come.
function colors(events, calendars) {
  const rank = event => {
    const at = calendars.findIndex(calendar => calendar.name === event.calendar);
    return at < 0 ? calendars.length : at;
  };
  const ranked = events.map((event, at) => ({ color: event.color, rank: rank(event), at }));
  return [...new Set(ranked.sort((a, b) => a.rank - b.rank || a.at - b.at).map(each => each.color))];
}

// `timeline`'s read without the `hidden` calendars' events, so they show nowhere.
function shown(read, hidden) {
  if (hidden.length === 0) return read;
  const shows = event => !hidden.includes(event.calendar);
  const days = {};
  for (const key of Object.keys(read.days)) {
    const kept = read.days[key].filter(shows);
    if (kept.length > 0) days[key] = kept;
  }
  return { events: read.events.filter(shows), synced: read.synced, days, rows: read.rows.filter(row => shows(row.event)) };
}

// `days` by key, all-day first, then by start; `rows` in order, { id, key, day, event }, `id` stable across reads.
function timeline(json, now) {
  const events = Array.from(json.events ?? []).map(event => {
    const start = Dates.parse(event.start);
    const end = Dates.parse(event.end);
    // An all-day event's end is its last day; it runs to the start of the next.
    if (event.allDay) end.setDate(end.getDate() + 1);
    const title = line(event.title);
    // Two alike in title, time and colour differ by uid, which the file may leave out.
    return { id: event.uid ? event.start + " " + event.uid : [event.start, event.color, title].join(" "), title, start, end, allDay: !!event.allDay, color: event.color ?? "", location: line(event.location), calendar: event.calendar ?? "" };
  }).sort((a, b) => a.start - b.start);
  const synced = json.synced?.from && json.synced?.to ? { from: json.synced.from, to: json.synced.to } : null;
  // Within the synced days, else a year either side of now, so one spanning centuries is not a row a day.
  const from = synced ? Dates.parse(synced.from) : new Date(now.getFullYear() - 1, now.getMonth(), now.getDate());
  const to = synced ? Dates.parse(synced.to) : new Date(now.getFullYear() + 1, now.getMonth(), now.getDate());
  const days = {};
  for (const event of events) {
    const last = new Date(Math.min(event.end > event.start ? event.end - 1 : event.start, to));
    const first = event.start > from ? event.start : from;
    for (let day = new Date(first.getFullYear(), first.getMonth(), first.getDate()); day <= last;
         day = new Date(day.getFullYear(), day.getMonth(), day.getDate() + 1)) {
      const key = Dates.dayKey(day);
      if (!days[key]) days[key] = [];
      days[key].push(event);
    }
  }
  const rows = [];
  for (const key of Object.keys(days).sort()) {
    days[key].sort((a, b) => (b.allDay - a.allDay) || (a.start - b.start));
    const day = Dates.parse(key);
    for (const event of days[key]) rows.push({ id: key + " " + event.id, key, day, event });
  }
  return { events, synced, days, rows };
}

// The list folds today's past timed events into one line.
function earlier(row, now) {
  return row.key === Dates.dayKey(now) && !!row.event && !row.event.allDay && row.event.end <= now;
}

// Of `rows`, sorted by key as each list here is, the first past `key` when `past`, else the first not before it: a search, not a scan.
function bound(rows, key, past) {
  let low = 0;
  let high = rows.length;
  while (low < high) {
    const mid = (low + high) >> 1;
    if (rows[mid].key < key || past && rows[mid].key === key) low = mid + 1;
    else high = mid;
  }
  return low;
}

// `key`'s rows, as [first, past the last].
function span(rows, key) {
  return [bound(rows, key, false), bound(rows, key, true)];
}

// The row with `id`, which starts with its key (see `timeline`), else -1.
function rowAt(rows, id) {
  const [from, to] = span(rows, id.split(" ")[0]);
  for (let at = from; at < to; at++) if (rows[at].id === id) return at;
  return -1;
}

// The ids of those `earlier` folds.
function earlierIds(rows, now) {
  const [from, to] = span(rows, Dates.dayKey(now));
  return rows.slice(from, to).filter(row => earlier(row, now)).map(row => row.id);
}

// For the list to rest on and Return to focus: today, its first timed event not over yet; else the day's first row.
function firstOn(rows, key, now) {
  const [from, to] = span(rows, key);
  if (key === Dates.dayKey(now))
    for (let at = from; at < to; at++) if (rows[at].event && !rows[at].event.allDay && rows[at].event.end > now) return at;
  return from < rows.length ? from : -1;
}

// With `key`'s day even without events, and two or more `ids` folded into one line where the first was,
// so today's heading and what is next stay in view; one alone keeps its row, as the line would cost as much.
function rows(timeline, key, ids) {
  const at = bound(timeline, key, false);
  const all = timeline[at]?.key === key ? timeline : timeline.slice(0, at).concat([{ id: "", key, day: Dates.parse(key), event: null }], timeline.slice(at));
  const over = all.filter(row => ids.includes(row.id));
  if (over.length < 2) return all;
  const first = over[0];
  const folded = { id: first.key + " earlier", key: first.key, day: first.day, event: null, earlier: over.map(row => row.event) };
  return all.filter(row => row === first || !ids.includes(row.id)).map(row => row === first ? folded : row);
}

// Timed ones first: an all-day one (a daily habit) would otherwise hold it every day.
function next(events, now) {
  return events.find(event => !event.allDay && event.end > now) ?? events.find(event => event.end > now) ?? null;
}

// Today's all-day ones have started by then.
function more(events, next, now) {
  const today = Dates.dayKey(now);
  return events.filter(event => event !== next && !event.allDay && event.start > now && Dates.dayKey(event.start) === today).length;
}

// Each timed event once, `before` minutes ahead: those due at `now`, and every one fired by id (`reminded`) still to come.
function due(events, reminded, now, before) {
  const until = new Date(now.getTime() + before * 60000);
  const fired = reminded.filter(id => events.some(event => event.id === id && event.start >= now));
  const remind = [];
  for (const event of events) {
    if (event.allDay || event.start < now || event.start > until || fired.includes(event.id)) continue;
    fired.push(event.id);
    remind.push(event);
  }
  return { remind, fired };
}
