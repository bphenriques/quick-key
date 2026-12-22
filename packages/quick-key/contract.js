.pragma library

// What an entry of config.json takes, pure: MenuValidation.qml checks a config by it, docs/reference.qml reads each field's comment here.

// Whether a range has a most: undefined or Infinity for none.
function capped([, most]) {
  return most !== undefined && most !== Infinity;
}

// As the check and the reference say a range.
function bounds(range) {
  return capped(range) ? range[0] + " to " + range[1] : range[0] + " or more";
}

// By its rule ({ range, whole, choices }: a setting's, a plugin's or a field's), each after `subject`.
function valueProblems(subject, value, rule) {
  const said = subject + (typeof value === "string" ? "'" + value + "'" : value) + ", not ";
  return [rule.whole && !Number.isInteger(value) ? "a whole number" : "", rule.range && (value < rule.range[0] || value > (rule.range[1] ?? Infinity)) ? bounds(rule.range) : "",
    rule.choices && !rule.choices.includes(value) ? "one of " + rule.choices.join(", ") : ""].filter(why => why).map(why => said + why);
}

// Arguments follow the text ("$1" "$2"), so one ending in a control operator would run the first as a program; an escaped \; is none.
function endsInOperator(path, text) {
  const end = typeof text === "string" ? text.match(/[^\\\s]\s*([;&|]+)\s*$/) : null;
  return end ? [path + " ends in '" + end[1] + "', so an argument given it would run as a command"] : [];
}

// What a setting asks past its kind, which the check holds and the reference says: `ranges` past which no screen lays the shell out (a number else 0 or
// more, an opacity at most 1), `wholes` (counts and point sizes, which a fraction would be cut from), `choices`, and `unsetKinds`, which a null default
// cannot say. `islands`, each at most once in a layout; `barSlots`; `reservedKeys`, the menu's own.
const settings = {
  ranges: {
    "theme.fontSize": [6, 32],
    "theme.iconSize": [4, 128],
    "theme.padding": [0, 50],
    "theme.spacing": [0, 50],
    "theme.islandGap": [0, 50],
    "theme.borderWidth": [0, 20],
    "theme.radius": [0, 100],
    "theme.itemRadius": [0, 100],
    "theme.dimOpacity": [0.2, 1],
    "theme.disabledOpacity": [0.2, 1],
    "theme.animationDuration": [0, 2000],
    "popups.timeout": [100, 60000],
    "theme.edgeMargin": [0, 400],
    "menu.width": [200],
    "menu.columns": [1, 9],
    "audio.step": [1],
    "audio.max": [1, 150],
    "brightness.step": [1],
    "clock.firstDayOfWeek": [-1, 6],
    "battery.low": [0, 100],
    "battery.critical": [0, 100]
  },
  wholes: ["theme.fontSize", "menu.columns"],
  choices: {
    "theme.appIcons": ["colour", "grey", "tint"],
    "theme.highlight": ["normal", "primary"]
  },
  unsetKinds: { "menu.entries": "list", "menu.bar.left": "list", "menu.bar.center": "list", "menu.bar.right": "list", "menu.input": "map", "menu.height": "integer" },
  islands: ["input", "body", "bar"],
  barSlots: ["left", "center", "right"],
  reservedKeys: ["Escape", "?", "Tab", "Backtab"]
};

// A setting's rule at `path`, as valueProblems reads one.
function settingRule(path, kind) {
  return kind === "number" ? { range: settings.ranges[path] ?? [0, path.endsWith("Opacity") ? 1 : Infinity], whole: settings.wholes.includes(path) } : { choices: settings.choices[path] };
}

// Where an entry sits, as a field's `on` lists them: a row or a bar entry, opening a level or not, a docked level, a list in a bar without a key.
const places = ["row", "level", "docked", "bar", "barLevel", "barList"];

function opensLevel(entry) {
  return entry.submenu != null || entry.list != null || entry.view != null;
}

// Its key, or each of a pair, of whatever kind given.
function keysOf(entry) {
  return [].concat(entry.key ?? []);
}

// One docked that opens no level is the layout's problem, so it checks as a row.
function placeOf(entry, inBar, docked) {
  const level = opensLevel(entry);
  if (docked && level) return "docked";
  if (inBar && entry.list != null && keysOf(entry).length === 0) return "barList";
  if (inBar) return level ? "barLevel" : "bar";
  return level ? "level" : "row";
}

// The widest first, so a field taking both rows and bar entries says so once.
const groups = [[["row", "level", "bar", "barLevel"], "a row or bar entry"], [["row", "level"], "a row"], [["bar", "barLevel"], "a bar entry"],
  [["row", "bar"], "a row or bar entry opening no level"], [["level", "barLevel"], "a row or bar entry opening a level"], [["row"], "a row opening no level"],
  [["level"], "a row opening a level"], [["docked"], "a docked level"], [["bar"], "a bar entry opening no level"], [["barLevel"], "a bar entry opening a level"],
  [["barList"], "a keyless list in a bar"]];

// As the check and the reference join alternatives: "a, b or c".
function either(words) {
  return words.length > 1 ? words.slice(0, -1).join(", ") + " or " + words[words.length - 1] : words[0] ?? "";
}

function placesSaid(given) {
  let left = Array.from(given);
  const said = [];
  for (const [group, words] of groups)
    if (group.every(place => left.includes(place))) {
      said.push(words);
      left = left.filter(place => !group.includes(place));
    }
  return either(said);
}

// Given { states, lists, views, statuses }, the built-in tables, `kind`, Config.kind, and `legend`, a legend's problem.
// Each field an entry takes, its comment the docs' reference, and what it asks: `kind`, the kinds it takes; `on`, the places it works, refused elsewhere;
// `needs`, one of these set; `names`, a table it names one of, else a plugin, after a `!` if `negates`; `excludes`, fields it cannot sit beside;
// `range`, `whole` and `choices`, as a setting's rule; `invalid`, what else is wrong with its value, else "".
function fields(given) {
  const entries = ["row", "level", "bar", "barLevel"];
  const levels = ["level", "docked", "barLevel"];
  // By role: an entry that runs something, one opening a level, a docked level aside, and a level or bar list listing items.
  const runs = ["row", "bar"];
  const opens = ["level", "barLevel"];
  const lists = levels.concat("barList");
  return Object.assign(Object.create(null), {
    // Its key, or a pair of keys sharing a row (["Down", "Up"]); a bar entry needs none.
    key: { kind: ["string", "list"], on: entries.concat("docked") },
    // Its label, which never changes.
    desc: { kind: "string", on: places },
    // A shell command; a list pairs one with each key.
    cmd: { kind: ["string", "list"], on: runs },
    // A built-in action, or one of the plugin its level lists.
    action: { kind: "string", on: runs },
    // For an action with choices: true steps to the one after the one in use, false opens them; unset, as the action does.
    cycle: { kind: "boolean", on: runs, needs: ["action"] },
    // Its glyph; an action brings its own.
    icon: { kind: "string", on: entries },
    // Its level's width in pixels, over menu.width or a bar alone's fitted width; its action's choices', over their fitted width.
    width: { kind: "number", on: entries.concat("docked"), range: [1] },
    // The rows its level's body holds at least, over menu.height: unset, it fits what it shows.
    height: { kind: "number", on: opens, needs: ["submenu", "list"], excludes: ["view"], range: [1], whole: true },
    // Its level's entries.
    submenu: { kind: "list", on: levels },
    // Whether running it or a pick of its choices closes the menu; unset, only a lone cmd without activeWhen does. false keeps open a key path that opened it.
    closes: { kind: "boolean", on: runs, needs: ["cmd", "action", "status"] },
    // Lights it while the state it names is on; a `!` before the name, while it is off (`!bluetooth`).
    activeWhen: { kind: "string", on: entries, names: given.states, negates: true },
    // Shows it on its bar only while the state it names is on, or off after a `!`; its key works either way.
    showWhen: { kind: "string", on: ["bar", "barLevel"], names: given.states, negates: true },
    // The columns its level lays its actions out in, over menu.columns.
    columns: { kind: "number", on: levels, range: settings.ranges["menu.columns"], whole: true },
    // Its level lists these items on digits.
    list: { kind: "string", on: lists, names: given.lists },
    // Items kept on their digits, in order, dim while absent: each { match, desc, icon }, a glob on the item's id, what it is called, and an optional icon.
    pins: { kind: "list", on: lists, needs: ["list"], invalid: pins => {
      const unknown = [...new Set([].concat(...Array.from(pins).map(pin => given.kind(pin) === "map" ? Object.keys(pin).filter(key => !["match", "desc", "icon"].includes(key)) : [])))];
      return pins.length > 9 ? "has more pins than digits"
        : !Array.from(pins).every(pin => given.kind(pin) === "map" && typeof pin.match === "string" && typeof pin.desc === "string") ? "takes each pin as { match, desc }, two strings"
        : unknown.length ? "sets " + unknown.join(", ") + " on a pin, which takes match, desc and icon" : "";
    } },
    // Tray items its list leaves out, by their id (blueman's is "blueman"); only with list "tray".
    hide: { kind: "list", on: lists, needs: ["list"], invalid: ids => Array.from(ids).every(id => typeof id === "string") ? "" : "takes each item's id as a string" },
    // Its level shows this view in place of a menu.
    view: { kind: "string", on: levels, excludes: ["list"], choices: Object.keys(given.views) },
    // Live state on the right of its row.
    status: { kind: "string", on: entries, names: given.statuses },
    // Its status's fields to show ("{song}"), what follows a | kept whole on the right.
    format: { kind: "string", on: entries, needs: ["status"] },
    // Its level's bar: left, center and right, as menu.bar.
    bar: { kind: "map", on: opens },
    // A gap of this many pixels in a bar, drawing nothing and taking nothing else; "spacer" by name is the gap between two items.
    spacer: { kind: "number", on: ["bar"], range: [1], whole: true },
    // Entries and names held together, as a slot holds them, on an island of their own: the bar holding one splits as menu.splitBar does.
    group: { kind: "list", on: ["bar"], invalid: members => !members.length ? "holds nothing"
      : !Array.from(members).every(member => typeof member === "string" || given.kind(member) === "map") ? "takes each member as an entry or a name"
      : Array.from(members).some(member => given.kind(member) === "map" && member.group != null) ? "holds a group, as groups do not nest" : "" },
    // Its compositor key (Mod+N), only a label: shown while Super is held.
    shortcut: { kind: "string", on: ["bar", "barLevel"] },
    // The most items of its list a bar shows (without a key) or its docked level; past it, a bar's rest on 0, a docked level's by /.
    limit: { kind: "number", on: ["docked", "barList"], needs: ["list"], range: [1, 9], whole: true },
    // A line of text over its level, given to a command: { desc, cmd }.
    input: { kind: "map", on: levels },
    // Its level's islands, as menu.layout, until ESC; unset, it opens in the nearest layout with a body.
    layout: { kind: "list", on: opens },
    // Its level's entries on its bar: unset, labelled till crowded; "icons", key and icon.
    fold: { kind: "string", on: levels, choices: ["icons"] },
    // Keys of its level's `?` list to show in its bar too, where its layout shows a bar, after the bar's own: ["Ctrl+Up"].
    legend: { kind: "list", on: levels, invalid: names => given.legend(names) }
  });
}
