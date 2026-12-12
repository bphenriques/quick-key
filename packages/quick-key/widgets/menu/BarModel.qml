import QtQuick
import qs
import qs.services
import qs.ui
import qs.builtins
import "../../ui/places.js" as Places

// The bar (docs/src/menu.md#bars): its slots, Ctrl keys, left side and cursor stops; the menu keeps whether the cursor is on it.
QtObject {
  id: root

  required property MenuModel menu

  readonly property var top: ({ left: Config.barSlot("left"), center: Config.barSlot("center"), right: Config.barSlot("right") })
  // The body's level's, which Ctrl reaches wherever the cursor is: what the bar draws follows the cursor, its keys never.
  readonly property var keyed: itemsOf(slotsAt(menu.body))
  // The cursor island's bar: its actions and legend, then its level's slots, a docked level having none.
  readonly property var slots: slotsAt(menu.focused)
  readonly property var items: itemsOf(slots)
  // Its parts on islands apart: every bar with `menu.splitBar`, else one holding a group.
  readonly property bool split: Config.menu.splitBar || items.some(item => item.pill)
  // Other islands' keys act unlisted (`?` lists them); filtering, the filter's keys alone.
  readonly property var actions: menu.focused.barActions.map(item => ({ item: isCurrent(actionId(item)) ? Object.assign({ current: true }, item) : item, model: menu.focused }))
  // A level of a bar alone leads its bar with its name (LevelModel.barOnly): its icon, desc and status's value; null elsewhere.
  readonly property var head: menu.focused.barOnly ? headOf(menu.focused.level.entry) : null
  readonly property var legend: legendOf(menu.focused)
  // Every legend the cursor may show: the actions' room keeps the widest whether it shows or not, so moving the cursor never folds their labels.
  readonly property var legends: menu.focused.filtering || menu.focused.asking ? [legend] : menu.focused.cursorLegends.map(keys => ownLegend(menu.focused).concat(keys))
  // For every island the cursor may be on, so its moving never adds or removes the bar; it shows empty unless at either end (Places.shown).
  readonly property bool empty: keyed.length === 0 && items.length === 0 && menu.shown.every(model => model.barActions.length === 0 && legendOf(model).length === 0)

  // Its actions by their glyphs alone, as the level's `fold` says or its widths decide, so `?` names them with their value.
  readonly property bool folded: narrowed || menu.focused.fold !== ""
  // Folded on this visit for want of room (MenuBar).
  property bool narrowed: false

  function crowd(on) {
    narrowed = on;
  }

  // A level of a bar alone fits what its bar takes (MenuBar.wanted), twelve characters to menu.width: { level, width }.
  // Only growing once a frame has drawn its level (MenuBar), so a bar item's changing value never resizes it while it shows.
  property var fitted: null
  property var settled: null

  function fit(level, wanted) {
    const width = Places.fitted(wanted, 2 * Config.theme.padding, 12 * Metrics.cell, Config.menu.width);
    fitted = { level, width: settled === level && fitted?.level === level ? Math.max(fitted.width, width) : width };
  }

  function settle(level) {
    settled = level;
  }

  // Where the cursor crosses onto it (MenuModel.cross).
  readonly property string island: "bar"
  // Left to right: actions but a pair, which a click never runs, then each item a click runs, a disabled one too; one only shown is passed.
  readonly property var stops: !menu.layout.includes("bar") ? [] : menu.focused.barActions.filter(item => !item.paired).map(item => ({ id: actionId(item), item }))
    .concat(items.filter(item => menu.runs(item) && Statuses.shown(item)).map(item => ({ id: String(item.uid), item })))
  readonly property Cursor cursor: Cursor {
    ids: root.stops.map(stop => stop.id)
    columns: Math.max(1, ids.length)
    // ↑↓ only where no row on screen binds either; ←→ always, taken from a row binding them (a level's volume) while the cursor is here.
    free: [["Up", "Down"]].filter(pair => root.stops.length && !pair.some(key => root.menu.shown.some(model => root.menu.find(model.items, key))))
      .reduce((all, pair) => all.concat(pair), root.takes)
  }
  readonly property var takes: stops.length ? ["Left", "Right"] : []
  readonly property var cursorItem: stops.find(stop => stop.id === cursor.current)?.item ?? null

  function actionId(item) {
    return "action:" + menu.focused.idOf(item);
  }

  function headOf(entry) {
    const shape = Statuses.of(entry.status ?? "");
    return { icon: entry.icon || shape.glyph, desc: entry.desc ?? "", value: entry.format ? Statuses.value({}, shape.fields, entry.format).text : shape.text ?? "" };
  }

  // By a slot item's `uid`.
  function isCurrent(id) {
    return menu.cursorOnBar && cursor.current === String(id);
  }

  // A key that reaches nothing now keeps its place, dim (MenuModel.yields); the filter's all act.
  function legendOf(model) {
    return model.filtering || model.asking ? model.legend : ownLegend(model).concat(model.cursorLegend).map(key => menu.yields(key, model) ? Object.assign({}, key, { dim: true }) : key);
  }

  function ownLegend(model) {
    return model.levelLegend.filter(key => menu.owns(model, key.key));
  }

  // The top's, an entry's `bar`, an app menu's own.
  function slotsAt(model) {
    return model.level === null ? slotsOf(top) : model.kinds[model.level.kind].bar(model.level);
  }

  function slotsOf(bar) {
    return { left: barOf(bar.left), center: barOf(bar.center), right: barOf(bar.right) };
  }

  function itemsOf(slots) {
    return slots.left.concat(slots.center, slots.right);
  }

  // A name is a status or plugin, an entry with a list and no key each of its items; `uid` is what the view follows an item by.
  // A group's items, `within` its place, carry it as their `pill` (BarSlot).
  function barOf(slot, within = "") {
    return Array.from(slot ?? []).reduce((items, part, index) => items.concat(part.group ? barOf(part.group, index + ":").map(item => Object.assign({}, item, { pill: index + ":" }))
      : part === "spacer" || part.spacer != null ? [{ key: "", desc: "", status: "", spacer: part.spacer ?? 2 * Metrics.itemPaddingX, uid: within + "spacer:" + index }]
      : typeof part === "string" ? [{ key: "", desc: Plugins.get(part)?.title ?? part, status: part, uid: part }]
      : part.list && !part.key ? barList(part).map(item => Object.assign({}, item, { uid: part.list + ":" + (item.id ?? "more") }))
      : [Object.assign(menu.body.itemOf(part), { uid: part.key || part.desc })]), []);
  }

  function shortcutOf(item) {
    return item.entry ? item.entry.shortcut ?? "" : Plugins.get(item.status)?.shortcut ?? "";
  }

  function hint(item, key) {
    const glyph = Statuses.of(item.status).glyph;
    return Object.assign({}, item, { key, status: "", format: "", paired: typeof key !== "string", icon: item.icon || (item.image ? "" : glyph) });
  }

  // blueman › Plugins.
  function appOf(menus) {
    return { key: "", desc: menus.map(menu => menu.title).join(" › "), image: menus[0]?.image ?? "", named: true };
  }

  // `limit` items on digits, then 0 for the rest, filtered on a level of its own.
  function barList(entry) {
    const all = Lists.items(entry.list, entry.hide);
    const shown = menu.body.numbered(entry.list, entry.pins, all).slice(0, entry.limit ?? 9);
    const onBar = shown.map(item => item.id);
    const more = all.filter(item => !item.hidden && !onBar.includes(item.id)).length;
    return more > 0 ? shown.concat({ key: "0", desc: "+" + more, select: () => menu.pickList(entry.list, entry.hide, entry.pins) }) : shown;
  }
}
