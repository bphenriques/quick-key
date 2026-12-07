.pragma library

// `hide` by id (an entry's `hide`); here so a unit test reads it without a tray.
function shown(items, hide) {
  return items.filter(item => !hide.includes(item.id));
}
