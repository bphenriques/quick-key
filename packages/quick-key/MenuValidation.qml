pragma Singleton

import QtQuick
import Quickshell
import qs
import qs.builtins
import qs.ui
import "widgets/menu/keymap.js" as Keymap
import "contract.js" as Contract

// What config.json's menu can get wrong; Validation checks the rest and gathers both.
Singleton {
  id: root

  // `plugins`: the names under plugins.
  function check(json, plugins) {
    // The starter's slots included.
    const bar = Object.assign({}, json.menu?.bar);
    for (const slot of Contract.settings.barSlots) bar[slot] = bar[slot] ?? Config.starterBar[slot];
    // An input shows only on a layout's input island; one without a body is its own problem, the rest checked as if it had one.
    const layout = Object.assign({ said: "menu.layout", input: true, bar: true }, shownBy(json.menu?.layout, "menu.layout"), { body: true });
    const input = json.menu?.input == null ? [] : inputProblems(json.menu.input).map(problem => "menu.input " + problem)
      .concat(layout.input ? [] : ["menu.input is set, but menu.layout shows no input"]);
    return levelProblems("the top level", json.menu?.entries ?? [], bar, plugins, null, layout, docksOf(json.menu?.layout).map(dock => dock.level)).concat(input,
      json.menu?.layout == null ? [] : layoutProblems("menu.layout", "menu.layout's", json.menu.layout, json.menu.entries ?? Config.starterEntries, bar, "top-level entry"),
      json.menu?.height == null ? [] : Config.kind(json.menu.height) === "number" ? Contract.valueProblems("menu.height is ", json.menu.height, fields.height) : ["menu.height takes a number"]);
  }

  // Told the statuses there are.
  function noStatus() {
    return "is neither a status (" + Object.keys(Statuses.builtin).join(", ") + ") nor a plugin under plugins";
  }

  // A slot of another kind is its own problem; a group's members follow it, a group in one only refused (contract.js).
  function barParts(bar) {
    return Contract.settings.barSlots.reduce((parts, slot) => parts.concat(Config.kind(bar?.[slot]) !== "list" ? []
      : Array.from(bar[slot]).reduce((all, part) => all.concat([part], Config.kind(part?.group) === "list" ? Array.from(part.group) : []), [])), []);
  }

  // What a layout shows, `said` naming it; null for none, as a level without one shows the layout it opens in.
  function shownBy(layout, said) {
    if (Config.kind(layout) !== "list") return null;
    const names = Array.from(layout);
    return { said, input: names.includes("input"), bar: names.includes("bar"), body: names.includes("body") };
  }

  // Each { level = "t"; }.
  function docksOf(layout) {
    return Config.kind(layout) === "list" ? Array.from(layout).filter(island => Config.kind(island) === "map") : [];
  }

  // Each entry with a level docked at most once; `said` names it, `whose` its own, `where` what it docks, `entry` its level (none at the top).
  function layoutProblems(said, whose, layout, given, bar, where, entry = null) {
    layout = Array.from(layout);
    const islands = Contract.settings.islands;
    const found = layout.filter(island => !islands.includes(island) && Config.kind(island) !== "map")
      .map(island => typeof island === "string" ? said + " names '" + island + "', none of " + islands.join(", ") : said + " holds a " + Config.kind(island) + ", not an island's name or a docked level");
    if (!shownBy(layout, said).body) found.push(...(entry ? barOnlyProblems(said, entry, layout, given) : [said + " shows no body, where levels draw"]));
    found.push(...islands.filter(name => layout.filter(island => island === name).length > 1).map(name => said + " shows " + name + " more than once"));
    const entries = Array.from(given).filter(entry => Config.kind(entry) === "map");
    const barred = barParts(bar);
    const keys = docksOf(layout).map(dock => dock.level);
    for (const [i, dock] of docksOf(layout).entries()) {
      const entry = entries.find(entry => entry.key === dock.level);
      const docking = said + " docks '" + dock.level + "'";
      const unknown = Object.keys(dock).filter(field => field !== "level");
      const named = typeof dock.level === "string";
      if (unknown.length) found.push(whose + " docked level " + (named ? "on '" + dock.level + "'" : i + 1) + " sets " + unknown.join(", ") + ", which a docked level does not take" + (named ? ": set it on its entry" : ""));
      if (!named) found.push(whose + " docked level " + (i + 1) + " takes a key: { level = \"t\"; } docks the " + where + " on t");
      else if (/\s/.test(dock.level)) found.push(docking + ", a key path: a docked level takes the key of one " + where);
      else if (!entry) found.push(docking + (barred.some(part => part?.key === dock.level) ? ", a bar entry: a docked level takes one " + where : ", which no " + where + " binds"));
      else if (!Contract.opensLevel(entry)) found.push(docking + ", which opens no level");
      else if (keys.indexOf(dock.level) < i) found.push(docking + " more than once");
    }
    return found;
  }

  function onDigit(row) {
    return Contract.keysOf(row).some(Keymap.isDigit);
  }

  // Without a body, a level's entries are its bar's actions: what only the body draws has nowhere to show.
  function barOnlyProblems(said, entry, layout, given) {
    const shows = shownBy(layout, said);
    if (!shows.bar) return [said + " shows neither body nor bar, so its entries show nowhere: add \"bar\" to it"];
    const drawn = ["list", "view", "height", "columns"].filter(field => entry[field] != null);
    const rows = Array.from(given).filter(row => Config.kind(row) === "map" && onDigit(row));
    return (drawn.length ? [said + " shows no body, which its " + drawn.join(", ") + (drawn.length > 1 ? " need: add \"body\" to it, or drop them" : " needs: add \"body\" to it, or drop it")] : [])
      .concat(docksOf(layout).length ? [said + " shows no body, which a docked level sits beside: add \"body\" to it"] : [])
      // Its levels open in the layout it opened from, input included, so its own input would stay empty.
      .concat(shows.input ? [said + " shows no body, so its input shows nothing: drop \"input\" from it"] : [])
      .concat(entry.list == null && entry.view == null && !given.length && !barParts(entry.bar).length ? [said + " shows its bar alone, which shows only its name, as its level has no entries"] : [])
      .concat(rows.map(row => said + " shows no body, so " + called(row) + " on a digit, a row, shows nowhere: give it a letter"));
  }

  // A level's shape, its keys in its body and its bar, then each entry and the level under it.
  // `layout`: what the layout its entries open in shows (shownBy), a body always; `docked`: the keys of its entries the layout docks; `view`: what it shows.
  function levelProblems(path, given, bar, plugins, list, layout, docked = [], view = "") {
    if (Config.kind(given) !== "list") return ["menu: " + path + " takes a list of entries"];
    const entries = Array.from(given).filter(entry => Config.kind(entry) === "map");
    const parts = barParts(bar);
    const barEntries = parts.filter(part => Config.kind(part) === "map");
    // Key names only: one of another kind is its entry's own problem.
    const keys = entries.reduce((keys, entry) => keys.concat(Contract.keysOf(entry)), []).filter(key => typeof key === "string");
    const barKeys = barEntries.reduce((keys, entry) => keys.concat(Contract.keysOf(entry)), []).filter(key => typeof key === "string");
    const found = [];
    for (const slot of Object.keys(bar ?? {})) {
      if (!Contract.settings.barSlots.includes(slot)) found.push("menu: " + path + "'s bar sets " + slot + ", none of " + Contract.settings.barSlots.join(", "));
      else if (bar[slot] != null && Config.kind(bar[slot]) !== "list") found.push((path === "the top level" ? "menu.bar." : "menu: " + path + "'s bar.") + slot + " takes a list");
    }
    Array.from(given).forEach((entry, i) => {
      if (Config.kind(entry) !== "map") found.push("menu: " + path + "'s " + ordinal(i + 1) + " entry is not one");
    });
    for (const slot of Contract.settings.barSlots.filter(slot => Config.kind(bar?.[slot]) === "list"))
      Array.from(bar[slot]).forEach((part, i) => {
        if (Config.kind(part) !== "map" && typeof part !== "string") found.push("menu: " + path + "'s bar." + slot + "'s " + ordinal(i + 1) + " entry is not one");
      });
    const wrong = (which, why) => {
      if (which.length) found.push("menu: " + why + " in " + path + ": " + [...new Set(which)].join(", "));
    };
    // Two things on one key on one screen (keymap.js); one docked level's own are its level's to name.
    const clashes = new Map();
    const owner = binding => (binding.what === "view" ? binding.label : "'" + (binding.label ?? binding.key) + "'")
      + (binding.island === "bar" ? " on the bar" : binding.island === "body" ? "" : " on docked " + binding.island);
    for (const { key, held } of Keymap.overlaps(Keymap.ofLevel({ entries, docked, bar: barEntries, view, list }, Views.builtin, Actions.builtin, Words))) {
      const owners = held.map(owner).join(" and ");
      if (!held.every(binding => binding.island === held[0].island && !["body", "bar"].includes(binding.island))) clashes.set(owners, (clashes.get(owners) ?? []).concat(key));
    }
    for (const [owners, keys] of clashes) found.push("menu: " + path + " puts two things on " + keys.join(", ") + ": " + owners);
    // As MenuKeys names a key event: a named key, letter or digit after Ctrl+ or Alt+; a symbol after Alt+ at most, as Ctrl gives a symbol no name.
    const named = Object.keys(MenuKeys.named).filter(name => MenuKeys.named[name].bindable !== false);
    const sendable = key => new RegExp("^((Ctrl|Alt)\\+)*(" + named.join("|") + "|[A-Za-z0-9])$").test(key) || /^(Alt\+)?[^\sA-Za-z0-9]$/.test(key);
    wrong(keys.filter(key => !sendable(key)), "keys the menu does not take (an arrow, space, Return, BackSpace, a letter or a digit, after Ctrl+ or Alt+, or one symbol: C for Shift+c, Return for Enter, space for Space; Super is the compositor's)");
    wrong(keys.filter(key => /^((Ctrl|Alt)\+)+[0-9]$/.test(key)), "keys that reach a listed item's own menu or the bar's list");
    wrong(keys.filter(key => Contract.settings.reservedKeys.includes(key)), "keys reserved for the menu");
    wrong(barKeys.filter(key => key !== "+" && key.includes("+")), "bar keys with a modifier, which Ctrl already takes");
    wrong(barKeys.filter(key => /^[^\sA-Za-z0-9]$/.test(key)), "bar keys on a symbol, which Ctrl gives no name");
    wrong(barKeys.filter(Keymap.isDigit), "bar keys on a digit, reserved for its lists");
    // Each keyless list numbers its items from 1 (BarModel), so a second's digits would reach the first's.
    const lists = barEntries.filter(entry => entry.list != null && !entry.key).map(called);
    if (lists.length > 1) found.push("menu: " + path + "'s bar shows " + lists.join(" and ") + " as lists without a key, whose items would share its digits: give all but one a key");
    for (const name of parts.filter(part => typeof part === "string"))
      if (!(name in Statuses.builtin) && !plugins.includes(name) && name !== "spacer") found.push("menu: '" + name + "' in " + path + "'s bar " + noStatus()
        + (name in Lists.builtin ? ": it is a list, so write { desc = \"" + name[0].toUpperCase() + name.slice(1) + "\"; list = \"" + name + "\"; }" : ""));
    for (const [entry, inBar] of entries.map(entry => [entry, false]).concat(barEntries.map(entry => [entry, true]))) {
      // Its level shows in its own layout, else in the one it opens from; one without a body opens its levels in the one it opened from (MenuModel.home).
      const shown = shownBy(entry.layout, "its level's layout") ?? layout;
      found.push(...entryProblems(entry, plugins, inBar, list, shown, !inBar && docked.includes(entry.key)).map(problem => "menu: " + called(entry) + " in " + path + (inBar ? "'s bar " : " ") + problem));
      // A submenu of another kind is its entry's own problem (fields).
      if (entry.submenu || entry.bar) found.push(...levelProblems(path + " > " + (typeof entry.desc === "string" ? entry.desc : called(entry)), Config.kind(entry.submenu) === "list" ? entry.submenu : [], entry.bar, plugins, entry.list,
        shown.body ? shown : layout, docksOf(entry.layout).map(dock => dock.level), entry.view));
    }
    return found;
  }

  // By desc and key, two of one desc told apart, else its key, else what it shows or runs, as a bar entry may have neither.
  function called(entry) {
    const key = Contract.keysOf(entry).filter(key => typeof key === "string").join(", ");
    if (entry.group != null) return "a group";
    if (typeof entry.desc === "string") return "'" + entry.desc + "'" + (key ? " (" + key + ")" : "");
    if (key) return "the entry on '" + key + "'";
    if (entry.spacer != null) return "a spacer";
    const shows = [entry.status, entry.list, entry.action].find(name => typeof name === "string");
    return shows ? "the " + shows + " entry" : "an entry";
  }

  function ordinal(n) {
    return n + (n % 100 >= 11 && n % 100 <= 13 ? "th" : ["th", "st", "nd", "rd"][n % 10] ?? "th");
  }

  // Its text goes to its cmd.
  function inputProblems(input) {
    const found = [];
    const unknown = Object.keys(input).filter(key => !["desc", "cmd"].includes(key));
    if (unknown.length) found.push("sets input." + unknown.join(", input.") + ", which no input takes");
    if (typeof input.desc !== "string") found.push("needs an input with a desc");
    if (input.cmd == null) found.push("gives its input's text to nothing: needs input.cmd");
    found.push(...Contract.endsInOperator("input.cmd", input.cmd));
    return found;
  }

  // "" unless it names no key as `?` names one (Ctrl+Up, Page_Down, Ctrl+ for a hold); what a level lists follows its state, unknown here.
  function legendProblem(names) {
    const key = new RegExp("^(?=.)((Ctrl|Alt|Shift|Super)\\+)*(" + Object.keys(MenuKeys.named).join("|") + "|\\S)?$");
    const wrong = Array.from(names).filter(name => typeof name !== "string" || !key.test(name));
    return wrong.length ? "legend names no key as ? names them (Ctrl+Up, Page_Down): " + wrong.join(", ") : "";
  }

  // As contract.js says.
  readonly property var fields: Contract.fields({ states: States.builtin, lists: Lists.builtin, views: Views.builtin, statuses: Statuses.builtin, kind: Config.kind, legend: legendProblem })

  // As `fields` says, at `place` (Contract.placeOf); one refused is told nothing else.
  function fieldProblems(entry, plugins, place) {
    const found = [];
    for (const [field, rule] of Object.entries(fields)) {
      const value = entry[field];
      if (value == null) continue;
      const kinds = [].concat(rule.kind);
      if (!kinds.includes(Config.kind(value))) {
        found.push("sets " + field + " to a " + Config.kind(value) + ", not a " + kinds.join(" or a "));
        continue;
      }
      if (rule.needs && !rule.needs.some(other => entry[other] != null)) {
        found.push("can only set " + field + " with " + Contract.either(rule.needs));
        continue;
      }
      if (!rule.on.includes(place)) {
        found.push("sets " + field + ", which does nothing on " + Contract.placesSaid([place]) + ": it works on " + Contract.placesSaid(rule.on));
        continue;
      }
      const named = rule.negates ? value.replace(/^!/, "") : value;
      if (rule.names && !(named in rule.names) && !plugins.includes(named)) found.push("names " + field + " '" + value + "', neither built in nor a plugin");
      for (const other of rule.excludes ?? []) if (entry[other] != null) found.push("cannot combine " + field + " with " + other);
      found.push(...Contract.valueProblems("sets " + field + " to ", value, rule));
      if (rule.invalid && rule.invalid(value)) found.push(rule.invalid(value));
    }
    return found;
  }

  // In a bar an entry needs no key and may only show its status; past what `fields` says, what spans fields. `shown`: what its level's layout shows.
  function entryProblems(entry, plugins, inBar, list, shown, docked) {
    for (const [field, why] of [["spacer", "draws nothing"], ["group", "takes nothing else"]]) {
      if (entry[field] == null) continue;
      const others = Object.keys(entry).filter(key => key !== field);
      return fieldProblems({ [field]: entry[field] }, plugins, inBar ? "bar" : "row").concat(others.length ? ["sets " + others.join(", ") + " beside " + field + ", which " + why] : []);
    }
    const found = [];
    const unknown = Object.keys(entry).filter(key => !(key in fields));
    const keys = Contract.keysOf(entry);
    const rows = Config.kind(entry.submenu) === "list" ? Array.from(entry.submenu).filter(row => Config.kind(row) === "map") : [];
    if (Config.kind(entry.key) === "list" && !keys.every(key => typeof key === "string")) found.push("sets key to no key names");
    const action = Actions.builtin[entry.action];
    const level = Contract.opensLevel(entry);
    const does = [entry.cmd != null, entry.action != null, level].filter(set => set).length;
    if (unknown.length) found.push("sets " + unknown.join(", ") + ", which no entry takes");
    const status = Statuses.builtin[entry.status];
    const named = status && typeof entry.format === "string" ? (entry.format.match(/\{\w+\}/g) ?? []).filter(name => name !== "{icon}" && !status.names.includes(name.slice(1, -1))) : [];
    if (named.length) found.push("formats " + named.join(", ") + ", which " + entry.status + " has not (" + (status.names.map(name => "{" + name + "}").join(", ") || "none") + ")");
    if (typeof entry.desc !== "string") found.push("needs a desc");
    if (!inBar && !keys.length) found.push("needs a key");
    // A plugin's actions are its own, known only once it runs: on a level listing one, any name may be one.
    if (entry.action != null && !action && !plugins.includes(list)) found.push("runs action '" + entry.action + "', which is neither built in nor its level's plugin's");
    const place = Contract.placeOf(entry, inBar, docked);
    const works = field => entry[field] != null && fields[field].on.includes(place);
    found.push(...fieldProblems(entry, plugins, place));
    if (entry.cycle != null && action && !action.choices) found.push("sets cycle, but '" + entry.action + "' has no choices");
    if (works("layout") && Config.kind(entry.layout) === "list") found.push(...layoutProblems("sets a layout that", "sets a layout whose", entry.layout, rows, Config.kind(entry.bar) === "map" ? entry.bar : {}, "entry of its level", entry));
    // A built-in status runs nothing, so only closing would.
    if (works("closes") && entry.cmd == null && entry.action == null && entry.status in Statuses.builtin) found.push("sets closes, but runs nothing: '" + entry.status + "' is a built-in status, not a plugin's");
    // Only where its bar shows its level's entries: a list's, a view's or a bar alone's, on a layout with a bar, and some not on a digit.
    const onBar = (entry.list != null || entry.view != null || !shown.body) && shown.bar && rows.some(row => !onDigit(row));
    if (works("fold") && !onBar) found.push("sets fold, but its bar shows none of its level's entries");
    if (works("legend") && !shown.bar) found.push("sets legend, but its level's layout shows no bar");
    if (entry.hide != null && entry.list != null && entry.list !== "tray") found.push("can only set hide with list 'tray'");
    if (entry.list != null && rows.some(onDigit)) found.push("binds a digit, reserved for its list");
    if (Array.isArray(entry.cmd) && entry.cmd.length !== keys.length) found.push("pairs keys and commands, so needs as many of each");
    if (action?.pair && keys.length !== 2) found.push("runs '" + entry.action + "' per key of a pair, so needs two keys");
    if (works("input")) found.push(...inputProblems(entry.input));
    if (works("input") && !shown.input) found.push("sets input, but " + shown.said + " shows no input");
    // Only when nothing else is wrong, which is often why it does nothing (command for cmd).
    if (!found.length && (does > 1 || does === 0 && !(inBar && entry.status != null)))
      found.push("needs one of cmd, action, submenu, list or view" + (inBar ? ", or only a status" : ""));
    return found;
  }
}
