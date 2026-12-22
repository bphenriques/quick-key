.pragma library

// Which islands the menu shows, pure, given its open levels and the layouts they declare (MenuModel); `islands` the menu's own (Contract.settings.islands).

// The last open level whose layout lists the body, or the one showing (`under`) with any layout: where it opens; null for menu.layout's.
function home(levels, under) {
  const listed = value => value !== null && typeof value === "object"
    && (Array.isArray(value) || typeof value.length === "number");
  const opens = level => level.kind !== "choices" && listed(level.entry?.layout)
    && (level === under || Array.from(level.entry.layout).includes("body"));
  return levels.filter(opens).pop() ?? null;
}

// Top to bottom, each once, a docked level by its entry's key, among the keys there that open a level (`opening`).
function parts(layout, opening) {
  const name = part => typeof part === "string" ? part : opening.includes(part?.level) ? part.level : "";
  return [...new Set(Array.from(layout, name))].filter(Boolean);
}

// A docked level shows on its declaring level (`onHome`) only, stepping aside on those opened from it.
function shown(layout, onHome, islands) {
  return onHome ? layout : layout.filter(name => islands.includes(name));
}

function docked(layout, islands) {
  return layout.filter(name => !islands.includes(name));
}

// A held key's list right above the bar where no body draws (`apart`), else open choices right above the island they act on (`actedOn`, "" while none).
function arranged(layout, apart, actedOn) {
  if (apart) {
    const bar = Math.max(0, layout.indexOf("bar"));
    return layout.slice(0, bar).concat(["keys"], layout.slice(bar));
  }
  if (!actedOn) return layout;
  const at = Math.max(0, layout.indexOf(actedOn));
  return layout.slice(0, at).concat(["choices"], layout.slice(at));
}
