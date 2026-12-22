import QtQuick
import Quickshell
import qs
import qs.services
import qs.ui
import qs.builtins
import "keymap.js" as Keymap
import "../../ui/cursor.js" as Steps

// What a level shows and does by itself; the menu keeps its history, bar and keys.
Scope {
  id: root

  required property MenuModel menu
  // Null at the top.
  required property var level
  // The body, or a docked level by its key.
  property string island: "body"
  // On digits: a docked level's `limit`.
  property int limit: Metrics.digits
  readonly property bool focused: menu.cursorAt === root
  readonly property var input: menu.asking?.island === island ? menu.asking : level === null ? Config.menu.input ?? null : level.entry?.input ?? null
  // Its input taking an action's text (MenuModel.ask), the bar showing the input's keys alone.
  readonly property bool asking: !!input?.action

  // Made as a level first shows it.
  readonly property var viewModel: viewModelOf(level?.entry?.view)
  readonly property var view: viewModel ? Views.builtin[level.entry.view] : null
  // A level opened only to pick from its list (a bar's +N), so it opens filtering.
  property bool filterOn: false
  readonly property bool filtering: (filterOn || !!level?.picking) && !!level?.entry?.list
  // While filtering, so the body keeps its height; a docked list grows to ten, as its limit is for at rest.
  property int filterSlots: Metrics.digits
  readonly property ListFilter filter: ListFilter {
    size: root.filterSlots
    items: root.filtering ? root.ordered(root.level.entry.list, root.level.entry.pins, root.levelList).filter(item => item.id !== undefined) : []
  }
  // Read once for every entry that acts on it.
  readonly property var levelList: Lists.items(level?.entry?.list, level?.entry?.hide)
  readonly property var items: itemsOf(level)
  readonly property var actions: items.filter(item => !item.listed)
  // A list or a view makes it content, its actions on its bar (DESIGN.md, layout); any other is a menu, its actions its rows.
  readonly property bool content: level !== null && kinds[level.kind].content(level)
  // One column, the first arrow from the one in use: an action's choices.
  readonly property bool picks: level !== null && !!kinds[level.kind].picks
  // Its own layout leaves out the body (layout = [ "bar" ]): its actions show on the bar alone, the body drawing nowhere.
  readonly property bool barOnly: level !== null && level === menu.home && !menu.homeLayout.includes("body")
  // How the bar shows its actions (contract.js fields): "" or "icons".
  readonly property string fold: level?.entry?.fold ?? ""
  // Where the layout shows a bar; without one they stay its rows.
  readonly property bool actionsOnBar: (content || barOnly) && menu.levelLayout.includes("bar")
  readonly property var bodyActions: actionsOnBar ? [] : actions.map(marked)
  readonly property var barActions: actionsOnBar && !filtering && !asking ? actions : []
  readonly property var rows: filtering ? filter.rows : items.filter(item => item.listed).map(marked)
  // At rest the arrows move over a list level's rows, or a menu's grid, by the pairs its rows leave free (DESIGN.md, keys); `press` never reaches it.
  readonly property var cursorRows: filtering || viewModel || barOnly ? [] : content ? items.filter(item => item.listed && item.id !== undefined) : actions
  readonly property Cursor cursor: Cursor {
    ids: root.cursorRows.map(root.idOf)
    columns: root.content ? 1 : root.columns
    free: Steps.freed(root.cursorRows.length ? [["Up", "Down"]].concat(root.content ? [] : [["Left", "Right"]]) : [], key => root.menu.find(root.items, key))
    // The one in use, where a row marks it: a list's item or an action's choice; a menu's lit rows are toggles, not one in use.
    from: root.content || root.picks ? root.cursorRows.filter(row => row.active).map(root.idOf)[0] : undefined
  }
  readonly property var cursorItem: filtering ? filter.rows.find(row => row.current) ?? null : cursorRows.find(row => idOf(row) === cursor.current) ?? null
  // A bar alone's, once its bar has measured it (BarModel.fit).
  readonly property int width: level?.width ?? (barOnly && menu.bar.fitted?.level === level ? menu.bar.fitted.width : Config.menu.width)
  // A view fitting; the body beneath open choices, as many as it had (MenuModel.openChoices).
  readonly property int minRows: level?.entry?.view ? 0 : Math.max(level?.entry?.height ?? Config.menu.height ?? 0, root === menu.body && menu.choosing ? menu.level.heldRows ?? 0 : 0)
  // The body beneath open choices shows the rows it had as they opened, the rest out of sight until they close, so it never grows either.
  readonly property int shownRows: root === menu.body && menu.choosing && !filtering ? Math.min(rows.length, Math.max(1, menu.level.heldRows ?? 0)) : rows.length
  // As MenuBody lays them out, numbered rows apart from letters by its spacing, so a level of that many is as tall.
  readonly property real minHeight: minRows * Metrics.row + (minRows && rows.length && bodyActions.length ? Config.theme.padding : 0)
  readonly property int pruned: Plugins.get(level?.entry?.list ?? "")?.pruned ?? 0
  // A docked island keeps its tallest till this changes: a visit, a filter, or the user's own hand taking items from its list.
  readonly property string holdKey: menu.visit + (filtering ? " filtering" : "") + (pruned ? " " + pruned : "")
  // About twelve characters each.
  readonly property int columns: picks ? 1 : Math.max(1, Math.min(level?.entry?.columns ?? Config.menu.columns, Math.floor(width / Metrics.labelMin)))
  readonly property string emptyText: level?.entry?.list && rows.length === 0 ? (filtering && filter.emptyText) || Lists.empty(level.entry.list) : ""
  // Only with something to filter, hidden items included; the legend and `?` both read it.
  readonly property bool slashFilters: levelList.length > 0 && !menu.find(items, "/") && menu.layout.includes("input")
  readonly property int unhidden: levelList.filter(item => !item.hidden && !item.sent).length
  // A thumb draws it when short of all, a docked list's past its limit; `/` reaches the rest.
  readonly property real shownFraction: island !== "body" && unhidden > limit && !filtering ? limit / unhidden : rows.length ? shownRows / rows.length : 1
  // Only keys the state changes; fixed ones are listed on `?`, and here as the entry's `legend` names them.
  readonly property var levelLegend: (viewModel ? viewModel.legend : Lists.builtin[level?.entry?.list]?.legend ?? [])
    .concat(slashFilters ? MenuKeys.range("/", 0, limit, unhidden) : [])
    // Every surface with such a list shows it so.
    .concat(Config.menu.keysHint ? [{ key: "?", what: Words.help, clickable: true }] : [])
    .concat(MenuKeys.pick(menu.help, level?.entry?.legend))
  readonly property var cursorLegend: !focused ? [] : (cursorItem && (content || filtering) ? [{ key: "Return", what: cursorItem.verb || Words.pick, clickable: true }] : [])
    .concat(Keymap.hasMenu(cursorItem) ? [{ key: "Alt+Return", what: Words.menu, clickable: true }] : [])
  // Each the cursor may add, one per verb its rows or plugin may show, so the bar keeps room for the widest wherever the cursor is (MenuBar.compact).
  readonly property var cursorLegends: !content || cursorRows.length === 0 ? [[]] : [...new Set(cursorRows.map(row => row.verb || Words.pick)
    .concat(Plugins.get(level?.entry?.list ?? "")?.verbs ?? []))].map(verb => [{ key: "Return", what: verb }]
    .concat(cursorRows.some(Keymap.hasMenu) ? [{ key: "Alt+Return", what: Words.menu }] : []))
  // Without an input to show it, a filter past its rows says its range here.
  readonly property var pageLegend: menu.layout.includes("input") ? [] : filter.range
  readonly property var legend: filtering ? filter.legend.concat(pageLegend, cursorLegend, filter.query ? [{ key: "Escape", what: Words.clear, clickable: true }] : [])
    : asking ? [{ key: "Return", what: Words.send }].concat(menu.input.draft ? [{ key: "Escape", what: Words.clear, clickable: true }] : []) : levelLegend.concat(cursorLegend)
  readonly property string error: viewModel ? viewModel.error : Plugins.get(level?.entry?.list ?? "")?.error ?? (level ? "" : Config.broken)

  function itemOf(entry) {
    const action = actionOf(entry);
    return {
      key: entry.key ?? "",
      desc: entry.desc,
      status: entry.status ?? "",
      format: entry.format ?? "",
      icon: entry.icon ?? (action ? action.icon() : ""),
      detail: action?.detail ? action.detail(levelList) : "",
      enabled: available(entry),
      paired: isPair(entry),
      fine: !!Actions.builtin[entry.action]?.fine,
      // Its detail counts what a show-or-hide list shows (`2/3`).
      hides: !!action?.multiple,
      active: isOn(entry.activeWhen ?? action?.state),
      shows: entry.showWhen == null || isOn(entry.showWhen),
      entry: entry
    };
  }

  // A new kind of level is one more here.
  readonly property var kinds: ({
      entry: {
        content: level => !!(level.entry.list || level.entry.view),
        bar: level => root.menu.bar.slotsOf(level.entry.bar ?? {}),
        // Own rows by letter (inLevel: a value beside the label, with its meter), then the list by digit.
        items: level => Array.from(level.entry.submenu ?? [])
          .map(entry => Object.assign(root.itemOf(entry), { listed: Keymap.isDigit(entry.key), inLevel: true }))
          .concat(root.numbered(level.entry.list, level.entry.pins, root.levelList))
      },
      menu: {
        content: () => false,
        bar: () => ({ left: [root.menu.bar.appOf(root.menu.levels.filter(level => level.kind === "menu"))], center: [], right: [] }),
        items: level => {
          const children = Array.from(menuOpener.children.values).filter(child => !child.isSeparator && child.enabled);
          const labels = children.map(child => child.text.replace(/_/g, ""));
          const keys = MenuKeys.assign(labels);
          // Labels in one column where any entry has an icon.
          const iconed = children.some(child => child.icon);
          return children.map((child, i) => ({
            key: keys[i],
            desc: labels[i],
            image: child.icon,
            iconHeld: iconed,
            glyphs: child.checkState === Qt.Checked ? [Glyphs.check] : child.hasChildren ? [Glyphs.submenu] : [],
            select: child.hasChildren ? () => root.menu.push({ kind: "menu", title: labels[i], handle: child, width: level.width }) : () => {
              // Before hide(), which releases the menu this entry belongs to.
              child.triggered();
              root.menu.hide();
            }
          }));
        }
      },
      actions: {
        content: () => false,
        bar: level => ({ left: [{ key: "", desc: level.title, icon: level.icon, named: true }], center: [], right: [] }),
        items: level => Array.from(level.actions).map(action => ({
            key: action.key,
            desc: action.desc,
            icon: action.icon,
            closes: action.closes,
            select: () => {
              if (!action.closes) root.menu.back();
              action.select();
            }
          }))
      },
      // An action's, read live, nine at most; a pick steps back first, so a key path ends where it began.
      choices: {
        content: () => false,
        picks: true,
        bar: level => ({ left: [{ key: "", desc: root.choicesTitle(level), icon: level.entry.icon ?? (level.action.icon ? level.action.icon() : ""), named: true }], center: [], right: [] }),
        items: level => Array.from(level.action.choices()).slice(0, Metrics.digits).map((choice, i) => root.choiceOf(level, choice, String(i + 1)))
      }
    })

  // As an item shows, on its digit, the one in use checked; a `multiple` action's toggle by a checkbox and stay, so another can flip.
  // A pick runs as its entry does: closing the menu where its `closes` says (activate hides first), ending a key path as its entry would.
  function choiceOf(level, choice, key) {
    const [action, entry] = [level.action, level.entry];
    const item = Lists.fields(choice);
    const multiple = !!action.multiple;
    const closes = root.menu.closes(entry);
    return Object.assign(item, {
      key: key,
      icon: multiple ? Glyphs.checkboxOf(item.active) : item.icon,
      active: !multiple && item.active,
      glyphs: item.glyphs.concat(item.active && !multiple ? [Glyphs.check] : []),
      closes: closes,
      select: () => {
        if (!multiple && !closes) root.menu.back();
        root.menu.ranEntry(entry);
        action.choose(choice.id);
      }
    });
  }

  // Its entry's label, then what its entry shows beside it: toggles' value (`Lists... 2/3`), as they have no one in use, else the one in use past nine.
  function choicesTitle(level) {
    const action = level.action;
    const past = action.multiple ? null : Array.from(action.choices()).slice(Metrics.digits).find(choice => choice.active);
    const value = action.multiple ? action.detail ? action.detail(menu.modelOf(level.over)?.levelList ?? []) : "" : past ? past.desc ?? past.id : "";
    return [level.entry.desc ?? "", value].filter(part => part).join(" ");
  }

  // A docked entry's row leaves the level declaring the layout for its island.
  function itemsOf(level) {
    const items = level === null ? menu.entries.map(itemOf) : kinds[level.kind].items(level);
    return level === menu.home ? items.filter(item => !item.entry || !menu.dockedKeys.includes(item.entry.key)) : items;
  }

  function viewModelOf(name) {
    if (!name || !Views.builtin[name]) return null;
    if (!internal.viewModels[name]) internal.viewModels[name] = Qt.createComponent(Views.builtin[name].model).createObject(root);
    return internal.viewModels[name];
  }

  function clearViews() {
    for (const model of Object.values(internal.viewModels)) model.clearFocus();
  }

  // Pins keep their digit, dimmed while what they match is absent.
  function ordered(list, pins, items) {
    const rest = Array.from(items);
    const pinned = Array.from(pins ?? []).map(pin => {
      const index = rest.findIndex(item => MenuKeys.glob(pin.match, item.id));
      if (index < 0) return { desc: pin.desc, icon: pin.icon ?? Lists.builtin[list]?.icon ?? Glyphs.tray, enabled: false };
      const item = rest.splice(index, 1)[0];
      return Object.assign({}, item, { desc: pin.desc, icon: pin.icon ?? item.icon });
    });
    return pinned.concat(rest);
  }

  // A hidden item shows only when filtering; sent ones above the digits, on none, each taking a slot of the limit, so the list never grows past it.
  function numbered(list, pins, items = Lists.items(list)) {
    const shown = Array.from(items).filter(item => !item.hidden);
    const sent = shown.filter(item => item.sent);
    return sent.map(item => Object.assign({}, item, { key: "", listed: true }))
      .concat(ordered(list, pins, shown.filter(item => !item.sent)).slice(0, Math.max(0, limit - sent.length)).map((item, i) => Object.assign({}, item, { key: String(i + 1), listed: true })));
  }

  // A listed item by its id, a row by its first key, else its label.
  function idOf(item) {
    return item.listed ? item.id : MenuKeys.names(item.key ?? "")[0] || item.desc;
  }

  // An island without the keys shows no cursor.
  function marked(item) {
    return focused && item === cursorItem ? Object.assign({ current: true }, item) : item;
  }

  // Its key dims (MenuModel.yields), the cursor's never; read by its row, not marked on it, so dimming rows under open choices keeps their bindings.
  function yielded(item) {
    return !item.current && menu.yields(item, root);
  }

  // Actions flow across, so a column is every nth.
  function columnChars(index, columns) {
    return menu.keyChars(bodyActions.filter((_, i) => i % columns === index % columns));
  }

  // A command can always run; an action when it has something to act on, one with choices when it has any, one taking text where an input shows.
  function available(entry) {
    const action = entry.action ? actionOf(entry) : null;
    return !entry.action || !!action?.available(levelList) && (!action.choices || action.choices().length > 0) && (!action.prompt || menu.layout.includes("input"));
  }

  function actionOf(entry) {
    return Actions.builtin[entry.action] ?? Plugins.get(level?.entry?.list ?? "")?.actions?.[entry.action];
  }

  // Down and Up.
  function isPair(entry) {
    return MenuKeys.isPair(entry) || !!actionOf(entry)?.pair;
  }

  function isOn(state) {
    if (state?.startsWith("!")) return !isOn(state.slice(1));
    const read = States.builtin[state];
    return read ? read() : Plugins.get(state)?.active ?? false;
  }

  function startFilter() {
    if (!level?.entry?.list) return;
    filterSlots = Math.max(1, rows.length, island === "body" ? 0 : Math.min(10, unhidden));
    filter.point(cursor.current ?? "");
    filterOn = true;
  }

  function stopFilter() {
    // At rest, the cursor is on the row the filter's arrows moved to, if any.
    if (filtering) cursor.point(filter.current);
    filterOn = false;
    filter.reset();
  }

  QsMenuOpener {
    id: menuOpener
    menu: root.level?.handle ?? null
  }

  QtObject {
    id: internal
    // Each made on first use.
    property var viewModels: ({})
  }
}
