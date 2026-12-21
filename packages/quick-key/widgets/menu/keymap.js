.pragma library

// The menu's one key map, pure: a binding per key on screen, reached from anywhere (docked letters with their cursor), `?` lists and the check refuses twice.
// A binding: { key, island, what: its handler, desc, detail: on `?`, label: its holder, item: its row, name: a bar or fine key's own, cursor: no key path's }.
// An island (the bar too, while the cursor may stand on it): { name, items, docks: [{ key, desc }], view: [{ key, desc, label }], filters: `/`, focused,
// barShows: the cursor on it or its bar, docked, free: the arrows it takes, takes: those before rows (the bar's ←→), onBar, cursorItem: Return's row }.

// Keys of the island with the cursor alone, a view's too.
const cursorKeys = ["Up", "Down", "Left", "Right", "Return", "Alt+Return"];

function names(key) {
  return (typeof key === "string" ? [key] : Array.from(key ?? [])).filter(name => typeof name === "string" && name !== "");
}

// A bare digit, which a list numbers its items by.
function isDigit(key) {
  return /^[0-9]$/.test(key);
}

function hasMenu(item) {
  return item?.actions?.length > 0 || !!item?.app?.hasMenu;
}

// At rest: `?`, view keys, the holds `?` lists, every island's rows and docked levels' keys, the bar's with Ctrl, the cursor, item menus, `/`, Tab, Escape.
// Where two meet, the first wins: the arrows the cursor's island takes, a view, rows, then the bar and the cursor.
// `at`: { islands, bar: its items, holds: { Ctrl, Super } while each lists something, tab: an input to go to, words: Words }.
function rest(at) {
  const out = [];
  const add = (key, island, what, more) => out.push(Object.assign({ key, island, what }, more));
  const words = at.words ?? {};
  const islands = Array.from(at.islands ?? []);
  const focused = islands.find(island => island.focused);
  add("?", "", "help");
  for (const key of focused?.takes ?? []) add(key, focused.name, "cursor", { desc: words.helpMove, cursor: true });
  for (const island of islands)
    for (const entry of island.view ?? [])
      for (const key of names(entry.key)) if (island.focused || !cursorKeys.includes(key)) add(key, island.name, "view", { desc: entry.desc, label: entry.label });
  if (at.holds?.Ctrl) add("Ctrl+", "", "hold", { desc: words.helpBarKeys });
  if (at.holds?.Super) add("Super+", "", "hold", { desc: words.helpCompositor });
  // A docked level's letters (keys without Ctrl or Alt) act only while it has the cursor, then before the rest; its digits act from anywhere.
  const cursorIn = island => island.barShows ?? island.focused;
  const scoped = island => island.docked && !cursorIn(island);
  for (const island of islands.filter(island => island.docked && cursorIn(island)).concat(islands.filter(island => !island.docked || !cursorIn(island)))) {
    // Its actions on the bar (`barAction`) show only while it has the cursor: `?` names them otherwise, with their value.
    const barAction = item => island.onBar && !item.listed;
    const unshown = item => barAction(item) && !cursorIn(island);
    for (const item of island.items ?? [])
      for (const key of names(item.key).filter(name => !scoped(island) || /^([0-9]|(Ctrl|Alt)\+.+)$/.test(name))) add(key, island.name, "row", Object.assign({ item, label: item.desc, barAction: barAction(item) }, unshown(item) ? { desc: item.desc, detail: item.detail } : {}));
    for (const item of scoped(island) ? [] : island.items ?? []) {
      const desc = words.fine ? words.fine(item.desc) : undefined;
      for (const name of fine(item)) add("Ctrl+" + name, island.name, "fine", { item, name, label: desc ?? item.desc, desc });
    }
    for (const dock of island.docks ?? []) add(dock.key, island.name, "dock", { label: dock.desc, desc: dock.desc });
  }
  out.push(...barred(at.bar, words));
  if (focused?.free?.length) {
    for (const key of focused.free) if (!focused.takes?.includes(key)) add(key, focused.name, "cursor", { desc: words.helpMove, cursor: true });
    add("Return", focused.name, "return", { item: focused.cursorItem ?? null, desc: focused.onBar ? undefined : words.helpRun, cursor: true });
  }
  if (focused && hasMenu(focused.cursorItem)) add("Alt+Return", focused.name, "itemMenu", { item: focused.cursorItem, cursor: true });
  let menus = 0;
  for (const island of islands)
    for (const item of island.items ?? []) if (isDigit(item.key) && hasMenu(item)) add("Alt+" + item.key, island.name, "itemMenu", { item, desc: menus++ ? undefined : words.helpItemMenu });
  for (const island of islands) if (island.filters) add("/", island.name, "filter", { desc: words.helpFilter });
  if (at.tab) {
    add("Tab", "", "tab", { desc: words.helpTab, step: 1 });
    add("Backtab", "", "tab", { step: -1 });
  }
  add("Escape", "", "back", { desc: words.helpBack });
  return out;
}

// A `fine` pair's keys, which step by 1 with Ctrl: a letter or a named key, which Ctrl leaves a name.
function fine(item) {
  return item?.fine && item.paired ? names(item.key).filter(name => /^[A-Za-z][A-Za-z_]*$/.test(name)) : [];
}

// With Ctrl wherever the keys are: its entries, and a listed item's own menu with Alt too, the first named on `?` given `words`.
function barred(bar, words) {
  const out = [];
  let menus = 0;
  for (const item of bar ?? []) {
    for (const name of names(item.key)) out.push({ key: "Ctrl+" + name, island: "bar", what: "bar", item, name, label: item.desc });
    if (isDigit(item.key) && hasMenu(item)) out.push({ key: "Ctrl+Alt+" + item.key, island: "bar", what: "itemMenu", item, desc: menus++ ? undefined : words?.helpBarItemMenu });
  }
  return out;
}

// Digits pick the rows shown and never type, a docked list's tenth on 0; arrows move the filter's cursor, Return picks its row. `at`: { island, rows, item, bar }.
function filtering(at) {
  const out = [];
  const add = (key, what, more) => out.push(Object.assign({ key, island: at.island, what }, more));
  for (let i = 1; i <= Math.max(9, at.rows.length); i++) {
    add(String(i % 10), "choose", { item: at.rows[i - 1] });
    add("Alt+" + i % 10, "itemMenu", { item: at.rows[i - 1] });
  }
  add("Return", "choose", { item: at.item });
  add("Alt+Return", "itemMenu", { item: at.item });
  for (const [key, by] of [["Up", -1], ["Down", 1]]) add(key, "move", { by });
  for (const [key, by] of [["Page_Up", -1], ["Page_Down", 1]]) add(key, "page", { by });
  out.push(...barred(at.bar));
  add("Escape", "back");
  return out;
}

// Typing: every key is the input's but what leaves it and the bar's; Return and C-S-RET are its own, listed on `?`.
// `at`: { tab: an input to type in, bar, clears: text for Escape to clear, words }.
function typing(at) {
  const words = at.words ?? {};
  const out = [];
  const add = (key, what, more) => out.push(Object.assign({ key, island: "", what }, more));
  if (at.tab) {
    add("Tab", "tab", { step: 1, desc: words.helpTab });
    add("Backtab", "tab", { step: -1 });
    add("Ctrl+Shift+Return", "send", { desc: words.helpSendLeave });
  }
  out.push(...barred(at.bar));
  add("Escape", "back", { desc: at.clears ? words.helpClear : words.helpBack });
  return out;
}

// Any key closes it.
function helping() {
  return [{ key: "*", island: "", what: "closeHelp" }];
}

// The first, as the check leaves one per key; null for none.
function route(bindings, name) {
  if (!name) return null;
  return bindings.find(binding => binding.key === name || binding.key === "*") ?? null;
}

// A key shown on `island` that reaches neither it nor the menu under `bindings`, so its hint dims: a letter while an input has the caret.
function yields(bindings, key, island) {
  const all = names(key);
  return all.length > 0 && !all.some(name => ["", island].includes(route(bindings, name)?.island));
}

// Each described binding once, in order, keys sharing a description as one (the arrows, a pair).
// `folded`: the island whose actions the bar shows by their glyphs alone, named with their value too.
function help(bindings, folded) {
  const out = [];
  for (const binding of bindings) {
    const named = binding.barAction && binding.island === folded ? { desc: binding.item.desc, detail: binding.item.detail } : binding;
    if (!named.desc) continue;
    const same = out.find(entry => entry.desc === named.desc);
    if (!same) out.push({ key: binding.key, desc: named.desc, detail: named.detail ?? "", paired: false });
    else if (!names(same.key).includes(binding.key)) Object.assign(same, { key: names(same.key).concat(binding.key), paired: true });
  }
  return out;
}

// What the check refuses.
function overlaps(bindings) {
  const by = new Map();
  for (const binding of bindings) by.set(binding.key, (by.get(binding.key) ?? []).concat([binding]));
  return Array.from(by).filter(([, held]) => held.length > 1).map(([key, held]) => ({ key, held }));
}

// The keys a level of the config puts on screen at once, for the check: rows, fine steps, view keys, docked entries' digits and view keys, the bar's.
// `level`: { entries, docked: the keys its layout docks, bar: its entries, view, list }; `views`: Views.builtin; `actions`: Actions.builtin; `words`: Words.
function ofLevel(level, views, actions, words) {
  const entries = Array.from(level.entries ?? []).filter(entry => entry && typeof entry === "object");
  const docked = [...new Set(level.docked ?? [])];
  const viewOf = name => Array.from(views[name]?.keys ?? []).map(entry => ({ key: entry.key, label: "the " + name + " view" }));
  const docks = docked.map(key => entries.find(entry => entry.key === key)).filter(entry => entry);
  const digits = (list, limit, desc) => list ? Array.from({ length: Math.min(9, limit ?? 9) }, (_, i) => ({ key: String(i + 1), desc })) : [];
  const stepping = entry => actions?.[entry.action]?.fine ? Object.assign({ fine: true, paired: true }, entry) : entry;
  const rows = entry => Array.from(entry.submenu ?? []).filter(row => row && typeof row === "object").map(stepping).concat(digits(entry.list, entry.limit, entry.desc));
  // Its own list's digits only beside a docked level: a row of its own on a digit is its entry's problem ("binds a digit").
  const body = entries.filter(entry => !docks.includes(entry)).map(stepping).concat(docks.length ? digits(level.list, 9, level.list) : []);
  const islands = [{ name: "body", focused: true, items: body, docks: docks.map(entry => ({ key: entry.key, desc: entry.desc })), view: viewOf(level.view) }]
    .concat(docks.map(entry => ({ name: entry.key, items: rows(entry), view: viewOf(entry.view), docked: true })));
  return rest({ islands, bar: Array.from(level.bar ?? []).filter(entry => entry && typeof entry === "object"), words })
    .filter(binding => ["view", "row", "fine", "dock", "bar"].includes(binding.what));
}
