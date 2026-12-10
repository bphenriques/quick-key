.pragma library

// What an entry of config.json takes, pure: Validation.qml checks a config by it, docs/reference.qml reads each field's comment here.

// Most undefined or Infinity for none, as the check and the reference say it.
function bounds([least, most]) {
  return most === undefined || most === Infinity ? least + " or more" : least + " to " + most;
}

// By its rule ({ range, whole, choices }: a setting's, a plugin's or a field's), each after `subject`.
function valueProblems(subject, value, rule) {
  const said = subject + (typeof value === "string" ? "'" + value + "'" : value) + ", not ";
  return [rule.whole && !Number.isInteger(value) ? "a whole number" : "", rule.range && (value < rule.range[0] || value > (rule.range[1] ?? Infinity)) ? bounds(rule.range) : "",
    rule.choices && !rule.choices.includes(value) ? "one of " + rule.choices.join(", ") : ""].filter(why => why).map(why => said + why);
}

// Given { states, lists, views, statuses }, the built-in tables, `columns`, menu.columns' range, `kind`, Config.kind, and `legend`, a legend's problem.
// Each field an entry takes, its comment the docs' reference, and what it asks: `kind`, the kinds it takes; `level`, a level's (submenu, list or view);
// `needs`, one of these set; `bar`, only in a bar (`pinned`: or pinned); `names`, a table it names one of, else a plugin; `excludes`, fields it cannot sit beside;
// `range`, `whole` and `choices`, as a setting's rule; `invalid`, what else is wrong with its value, else "".
function fields(given) {
  return Object.assign(Object.create(null), {
    // Its key, or a pair of keys sharing a row (["Down", "Up"]); a bar entry needs none.
    key: { kind: ["string", "list"] },
    // Its label, which never changes.
    desc: { kind: "string" },
    // A shell command; a list pairs one with each key.
    cmd: { kind: ["string", "list"] },
    // A built-in action, or one of the plugin its level lists.
    action: { kind: "string" },
    // For an action with choices: true steps to the one after the one in use, false opens them; unset, as the action does.
    cycle: { kind: "boolean", needs: ["action"] },
    // Its glyph; an action brings its own.
    icon: { kind: "string" },
    // Its level's width in pixels, over menu.width; its action's choices', over their fitted width.
    width: { kind: "number", range: [1] },
    // The rows its level's body holds at least, over menu.height: unset, it fits what it shows.
    height: { kind: "number", needs: ["submenu", "list"], excludes: ["view", "limit"], range: [1], whole: true },
    // Its level's entries.
    submenu: { kind: "list" },
    // Whether running it closes the menu; unset, only a lone cmd without activeWhen does. false keeps open a key path that opened it.
    closes: { kind: "boolean", needs: ["cmd", "action", "status"] },
    // Lights it while the state it names is on.
    activeWhen: { kind: "string", names: given.states },
    // The columns its level lays its actions out in, over menu.columns.
    columns: { kind: "number", level: true, range: given.columns, whole: true },
    // Its level lists these items on digits.
    list: { kind: "string", names: given.lists },
    // Items kept on their digits, in order, dim while absent: each { match, desc, icon }, a glob on the item's id, what it is called, and an optional icon.
    pins: { kind: "list", needs: ["list"], invalid: pins => pins.length > 9 ? "has more pins than digits"
      : Array.from(pins).every(pin => given.kind(pin) === "map" && typeof pin.match === "string" && typeof pin.desc === "string") ? "" : "takes each pin as { match, desc }, two strings" },
    // Tray items its list leaves out, by their id (blueman's is "blueman"); only with list "tray".
    hide: { kind: "list", needs: ["list"], invalid: ids => Array.from(ids).every(id => typeof id === "string") ? "" : "takes each item's id as a string" },
    // Its level shows this view in place of a menu.
    view: { kind: "string", excludes: ["list"], choices: Object.keys(given.views) },
    // Live state on the right of its row.
    status: { kind: "string", names: given.statuses },
    // Its status's fields to show ("{song}"), what follows a | kept whole on the right.
    format: { kind: "string", needs: ["status"] },
    // Its level's bar: left, center and right, as menu.bar.
    bar: { kind: "map", level: true },
    // A gap of this many pixels in a bar, drawing nothing and taking nothing else; "spacer" by name is the gap between two items.
    spacer: { kind: "number", bar: true, range: [1], whole: true },
    // Its compositor key (Mod+N), only a label: shown while Super is held.
    shortcut: { kind: "string", bar: true },
    // The most items of its list a bar shows (without a key) or its pinned level; past it, the rest on 0.
    limit: { kind: "number", bar: true, pinned: true, needs: ["list"], range: [1, 9], whole: true },
    // A line of text over its level, given to a command or a plugin: { desc, cmd or plugin, context, after }.
    input: { kind: "map", level: true },
    // Its level's islands, as menu.layout, until ESC; unset, it opens in the current layout's body.
    layout: { kind: "list", level: true },
    // Its level's entries on its bar: unset, labelled till crowded; "icons", key and icon; "name", the level's name alone, their keys still acting.
    fold: { kind: "string", level: true, choices: ["icons", "name"] },
    // Keys of its level's `?` list to show in its bar too, after the bar's own: ["Ctrl+Up"].
    legend: { kind: "list", level: true, invalid: names => given.legend(names) }
  });
}
