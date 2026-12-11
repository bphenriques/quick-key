import QtQuick
import Quickshell
import qs
import qs.services
import qs.ui
import qs.builtins
import "keymap.js" as Keymap
import "../../ui/places.js" as Places

Scope {
  id: root

  // Leaving the stack resets its levels.
  readonly property bool open: Panels.top === root
  readonly property bool inStack: Panels.owners.includes(root)
  onInStackChanged: if (!inStack) reset()
  onOpenChanged: if (open) opened()
  // Its surface stays built, so a view resets what it keeps for itself (a scroll, a caret) here.
  signal opened
  // An entry ("entry"), app menu ("menu"), item menu ("actions") or choices ("choices"), each keeping the island, input and bar stop it opened from, for Escape.
  property var levels: []
  // Escape closes there.
  property int base: 0
  // "Ctrl" or "Super" held a second (so a chord does not flash them), or "Help" after `?`.
  readonly property string held: internal.held
  readonly property bool inputFocused: internal.focus === "input"
  // { island, entry, action }: an action taking text, typed in the input while it has the keys (ask).
  readonly property var asking: internal.asking

  readonly property var entries: Array.from(Config.menu.entries ?? Config.starterEntries)
  // The level's own layout, else the nearest it opened from with a body, where it opens; null for menu.layout's.
  readonly property var home: levels.filter(level => level.kind !== "choices" && Config.kind(level.entry?.layout) === "list" && (level === under || Array.from(level.entry.layout).includes("body"))).pop() ?? null
  readonly property var homeLayout: layoutOf(home)
  // A docked level shows on its declaring level only, stepping aside on those opened from it.
  readonly property var levelLayout: under === home ? homeLayout : homeLayout.filter(name => Validation.islands.includes(name))
  readonly property var pinnedKeys: pinsOf(levelLayout)
  // The island open choices act on, theirs while it shows, else the body; they hang beside it (Island.beside), none while closed.
  readonly property string actedOn: !choosing ? "" : levelLayout.includes(level.over) ? level.over : "body"
  // The showing layout has no body; LevelModel.barOnly, per level, also stays false on a top layout without one, which the check refuses.
  readonly property bool barOnly: !levelLayout.includes("body")
  // A held key's list where the body draws nowhere: on an island of its own right above the bar (Menu's keys).
  readonly property bool hintsApart: held !== "" && !choosing && barOnly
  // Choices listed right above the island they act on, where they stack on a screen without the room beside it.
  readonly property var layout: {
    if (hintsApart) {
      const bar = Math.max(0, levelLayout.indexOf("bar"));
      return levelLayout.slice(0, bar).concat(["keys"], levelLayout.slice(bar));
    }
    if (!choosing) return levelLayout;
    const at = Math.max(0, levelLayout.indexOf(actedOn));
    return levelLayout.slice(0, at).concat(["choices"], levelLayout.slice(at));
  }
  // A docked level never shrinks within it.
  readonly property string visit: inStack ? JSON.stringify(homeLayout) : ""
  readonly property var level: levels[levels.length - 1] ?? null
  // An action's choices open over the level they act on, which the body keeps showing.
  readonly property bool choosing: level?.kind === "choices"
  readonly property var under: choosing ? levels[levels.length - 2] ?? null : level
  // A pick-one action's choices with a `preview`, which shows the one under the cursor; leaving them uncommitted tells it null, a pick before its choose.
  readonly property bool previews: choosing && !!level.action.preview && !level.action.multiple
  readonly property var previewed: previews && choices.cursorItem ? { action: level.action, id: choices.cursorItem.id } : null
  onPreviewedChanged: {
    const shown = internal.previewed;
    if (shown && previewed && shown.action === previewed.action && shown.id === previewed.id) return;
    internal.previewed = previewed;
    if (shown && shown.action !== previewed?.action) shown.action.preview(null);
    if (previewed) previewed.action.preview(previewed.id);
  }
  readonly property LevelModel body: LevelModel {
    menu: root
    level: root.under
  }
  readonly property LevelModel choices: LevelModel {
    menu: root
    // None while closed, as a null level is the top's.
    level: root.choosing ? root.level : ({ kind: "choices", entry: {}, action: { choices: () => [] } })
    island: "choices"
  }
  // The body, or a docked level; one leaving the layout gives them back to the body. Open choices keep it till they close.
  readonly property LevelModel focused: choosing ? choices : modelOf(internal.island) ?? body
  // An arrow past the island above, a click, or Escape back from a level opened there puts it there; its keys act as ever.
  readonly property bool cursorOnBar: internal.cursorOnBar && bar.stops.length > 0
  readonly property var cursorAt: cursorOnBar ? bar : focused
  readonly property var pinnedLevels: Array.from(pinnedModels.instances).filter(model => pinnedKeys.includes(model.island))
  // Never the body: the input, a filter and the bar mark the cursor themselves.
  readonly property var outlined: focused !== body && !cursorOnBar && !inputFocused && !focused.filtering ? focused : null
  // For a list that works while shown (Lists.scanning).
  readonly property var lists: [body].concat(pinnedLevels).map(model => model.level?.entry?.list ?? "")
  readonly property InputModel input: InputModel {
    menu: root
  }
  readonly property BarModel bar: BarModel {
    menu: root
  }
  // It then shows empty, unless at either end (Places.shown).
  readonly property bool inputEmpty: input.input === null && !focused.filtering
  // A level of a bar alone draws its body nowhere, its keys acting from the bar (LevelModel.barOnly).
  readonly property var shown: (barOnly ? [body] : []).concat(layout.map(name => modelOf(name)).filter(model => model))
  // Whose keys act: open choices alone, those beneath dimmed (yields), so no key reaches two.
  readonly property var live: choosing ? [choices] : shown
  readonly property var inputs: layout.includes("input") ? live.filter(model => model.input).map(model => model.island) : []
  // What holding Ctrl or Super lists: the bar's keys and each fine step (keymap.js), and the bar's compositor shortcuts.
  readonly property var holds: ({
      Ctrl: bar.keyed.filter(item => item.key).map(item => bar.hint(item, MenuKeys.names(item.key).map(name => "Ctrl+" + name)))
        .concat([].concat(...live.map(model => model.items)).filter(item => Keymap.fine(item).length)
          .map(item => Object.assign(bar.hint(item, Keymap.fine(item).map(name => "Ctrl+" + name)), { desc: Words.fine(item.desc) }))),
      Super: bar.keyed.filter(item => bar.shortcutOf(item)).map(item => bar.hint(item, bar.shortcutOf(item)))
    })
  // Every island's at rest, the input's while typing, the filter's while filtering, any key closing `?`'s list.
  readonly property var rest: Keymap.rest({ islands: live.map(islandOf).concat([{ name: bar.island, focused: cursorOnBar, free: bar.cursor.free, takes: bar.takes, cursorItem: bar.cursorItem }]), bar: bar.keyed, holds: { Ctrl: holds.Ctrl.length > 0, Super: holds.Super.length > 0 }, tab: inputs.length > 0, words: Words })
  readonly property var typing: Keymap.typing({ tab: input.input !== null, bar: bar.keyed, clears: inputFocused && input.draft !== "" || focused.filtering && focused.filter.query !== "", words: Words })
  // The island whose draft row has the caret (LevelModel.editing), typed into as an input is, wherever the cursor is.
  readonly property var editor: live.find(model => model.editing) ?? null
  // A docked level's `+` pressed from the body gives that island the cursor, its outline and bar going with the caret, as `t +` does.
  // Later, as moving the cursor while the rows that made the editor settle loops their binding.
  onEditorChanged: Qt.callLater(followEditor)

  function followEditor() {
    if (editor && editor !== focused) focusIsland(editor.island);
  }
  // What acts beneath `?`'s list, which any key closes; what dims follows it, so rows under open choices stay dim while it shows.
  readonly property var acting: editor ? Keymap.typing({ bar: bar.keyed, clears: true, words: Words }) : focused.filtering ? Keymap.filtering({ island: focused.island, rows: focused.filter.rows, item: focused.filter.item, bar: bar.keyed }) : inputFocused ? typing : rest
  readonly property var bindings: held === "Help" ? Keymap.helping() : acting
  // Keys no row shows: at rest, then in the input while Tab reaches one (not under open choices).
  readonly property var unlisted: inputs.length ? rest.filter(binding => binding.what !== "back").concat(typing) : rest
  readonly property var help: Keymap.help(unlisted)
  // `?` names the bar's actions folded to glyphs too; only here, as a legend's width decides the folding.
  readonly property var hints: held === "Help" ? Keymap.help(unlisted, bar.folded ? focused.island : "") : holds[held] ?? []
  // Where they list: over open choices, so the level beneath stays in sight.
  readonly property LevelModel hinted: choosing ? choices : body

  // The island or the menu itself (`?`, ESC, TAB), not another island: a view's RET is its own only while it has the cursor.
  function owns(model, key) {
    const island = Keymap.route(rest, MenuKeys.names(key)[0])?.island ?? "";
    return island === "" || island === model.island;
  }

  function islandOf(model) {
    return {
      name: model.island,
      items: model.items,
      pins: model === body ? pinnedLevels.map(pin => ({ key: pin.island, desc: pin.level.entry.desc })) : [],
      view: model.viewModel?.keys ?? [],
      filters: model.slashFilters,
      focused: model.focused,
      barShows: model === focused,
      free: model.cursor.free,
      onBar: model.actionsOnBar,
      cursorItem: model.cursorItem
    };
  }

  // Given the binding, the key's name and its island; false when it did nothing.
  readonly property var handlers: ({
      help: () => hold("Help"),
      closeHelp: () => hold(""),
      back: () => stepBack(),
      view: (binding, name, model) => model.viewModel.handleKey(name),
      row: (binding, name, model) => activate(binding.item, name, model),
      fine: (binding, name, model) => binding.item.enabled !== false && run(binding.item.entry, binding.name, model, 1) !== false,
      pin: binding => focusIsland(binding.key),
      // Typed in the input, which shows the cursor island's.
      filter: (binding, name, model) => {
        focusIsland(model.island);
        model.startFilter();
      },
      itemMenu: binding => openMenu(binding.item),
      bar: binding => activate(binding.item, binding.name, body),
      // Return acts on the island with the cursor's level, on the bar too.
      cursor: (binding, name) => cross(name) || cursorAt.cursor.key(name),
      return: binding => !!binding.item && activate(binding.item, binding.item.key, focused) !== false,
      choose: binding => choose(binding.item),
      move: (binding, name, model) => model.filter.move(binding.by),
      page: (binding, name, model) => model.filter.page(binding.by),
      tab: binding => tab(binding.step),
      send: () => false,
      hold: () => false
    })

  // As typing it would; a key path's never moves or runs the cursor, so a binding never drifts from what it shows.
  function dispatch(name, withCursor = true) {
    const binding = Keymap.route(bindings, name);
    if (!binding || binding.cursor && !withCursor) return false;
    return handlers[binding.what](binding, name, modelOf(binding.island) ?? body) !== false;
  }

  function entriesAt(at) {
    return at ? Array.from(at.entry.submenu ?? []) : entries;
  }

  // Top to bottom, each once, a docked level by its entry's key (Validation names what else is wrong).
  function layoutOf(at) {
    return Array.from(at ? at.entry.layout : Config.menu.layout)
      .map(part => typeof part === "string" ? part : entriesAt(at).some(entry => entry.key === part?.level && (entry.submenu || entry.list || entry.view)) ? part.level : "")
      .filter((name, index, all) => name && all.indexOf(name) === index);
  }

  function pinsOf(layout) {
    return layout.filter(name => !Validation.islands.includes(name));
  }

  function modelOf(name) {
    return name === "body" ? body : name === choices.island ? (choosing ? choices : null) : pinnedLevels.find(model => model.island === name) ?? null;
  }

  // Kept by key while its declaring level is open, so it comes back as it was; a reload, or another layout docking that key, makes it anew.
  Variants {
    id: pinnedModels
    model: root.pinsOf(root.homeLayout)

    LevelModel {
      required property string modelData
      readonly property var entry: root.entriesAt(root.home).find(entry => entry.key === modelData) ?? ({})
      menu: root
      island: modelData
      level: ({ kind: "entry", entry: entry, width: entry.width })
      limit: entry.limit ?? 9
    }
  }

  function keyChars(group) {
    return Math.max(1, ...group.map(item => MenuKeys.label(item.key, item.paired).length));
  }

  function show() {
    // Sources without change events are read as the menu opens.
    Compositor.refresh();
    Config.refresh();
    Plugins.refresh();
    Daemons.refresh();
    Resources.refresh();
    Panels.open(root);
  }

  function toggle() {
    if (open) hide();
    else show();
  }

  // A row, docked level or bar entry by its top-level key (without Ctrl), as a compositor shortcut opens it; a docked level takes the cursor.
  function toggleEntry(key) {
    // Whichever layout shows.
    const pins = pinsOf(layoutOf(null));
    const rows = entries.filter(entry => !pins.includes(entry.key)).map(entry => body.itemOf(entry));
    const top = Keymap.rest({ islands: [{ name: "body", items: rows, pins: pins.map(key => ({ key })) }], bar: bar.itemsOf(bar.slotsOf(bar.top)) });
    const binding = [key, "Ctrl+" + key].map(name => Keymap.route(top, name)).find(binding => ["row", "pin", "bar"].includes(binding?.what));
    if (!binding) return;
    const pin = binding.what === "pin";
    // A bar list's item has no entry to toggle: it runs.
    if (pin ? open && !home && focused.island === key : binding.item.entry && level?.entry === binding.item.entry) {
      hide();
      return;
    }
    levels = [];
    if (!open) show();
    focusIsland(pin ? key : "body");
    if (!pin) activate(binding.item, key, body);
    base = levels.length;
  }

  // "body" or "input": the input, or the island it shows the input of.
  function focusOn(where) {
    if (where === "input" && !inputFocused) internal.tabFrom = focused.island;
    place(internal.island, where, false);
  }

  // The island with the cursor, whether its input has the keys, whether the cursor stands on its bar.
  function place(island, focus, cursorOnBar) {
    if (focus !== "input" || island !== internal.island) internal.asking = null;
    internal.island = island;
    internal.focus = focus;
    internal.cursorOnBar = cursorOnBar;
  }

  // ↑↓ past the first or last row cross to the nearest row beyond, or the bar's nearest stop if it leaves that arrow free; never an input, view or out of choices.
  function cross(name) {
    if (choosing) return false;
    const places = layout.map(island => island === bar.island ? bar : modelOf(island)).filter(place => place);
    const next = places[places.indexOf(cursorAt) + (name === "Down" ? 1 : -1)];
    if (!next?.cursor.free.includes(name) || !cursorAt.cursor.atEdge(name)) return false;
    // The bar's island keeps the cursor.
    if (next === bar) place(internal.island, internal.focus, true);
    else focusIsland(next.island);
    next.cursor.point(next.cursor.ids[name === "Down" ? 0 : next.cursor.ids.length - 1]);
    return true;
  }

  // The input of the island whose rows TAB left, each other input top to bottom, then those rows; S-TAB (step -1) the reverse.
  function tab(step) {
    const from = inputFocused && modelOf(internal.tabFrom) ? internal.tabFrom : focused.island;
    const stops = [""].concat(inputs.filter(name => name === from), inputs.filter(name => name !== from));
    const next = stops[(stops.indexOf(inputFocused ? focused.island : "") + step + stops.length) % stops.length];
    focusIsland(next || from, next ? "input" : "body");
    internal.tabFrom = from;
  }

  // The island that had the keys stops its filter; given `focus`, its input or its rows.
  function focusIsland(name, focus) {
    const moved = name !== focused.island;
    if (moved) focused.stopFilter();
    place(name, focus ?? (moved ? "body" : internal.focus), false);
  }

  // As its RET would, the cursor standing on it, but on a level of a bar alone, where none stands.
  function clickBar(item) {
    focused.stopFilter();
    if (!focused.barOnly) {
      place(internal.island, "body", true);
      bar.cursor.point(String(item.uid));
    }
    activate(item, item.key, body);
  }

  // Over choices that preview, the pointer moves the cursor as the arrows do; not while a held key lists over them.
  function hover(item, from) {
    if (from === choices && previews && held === "" && item.enabled !== false) from.cursor.point(from.idOf(item));
  }

  function click(item, from) {
    focusIsland(from.island);
    activate(item, undefined, from);
  }

  // Its island takes the keys first, so stepping back returns to it.
  function secondaryClick(item, from) {
    focusIsland(from.island);
    openMenu(item);
  }

  // The status's toggle (mute, power), as the wheel steps, the cursor staying put.
  function middleClick(item, from) {
    const action = toggleOf(item);
    if (action?.available(from.levelList)) action.run(false, from.levelList, root);
  }

  function toggleOf(item) {
    return Actions.builtin[Statuses.builtin[item.status ?? ""]?.toggle ?? ""] ?? null;
  }

  function hold(modifier) {
    internal.held = modifier;
  }

  function hide() {
    Panels.close();
    reset();
  }

  function reset() {
    levels = [];
    base = 0;
    for (const model of [body].concat(pinnedLevels)) {
      model.stopFilter();
      model.cursor.point(undefined);
    }
    bar.cursor.point(undefined);
    internal.held = "";
    place("body", "body", false);
  }

  // The island it was opened from takes the keys again, the body if the layout no longer shows it, and the cursor its bar stop.
  function back() {
    const left = level;
    levels = levels.slice(0, -1);
    base = Math.min(base, levels.length);
    bar.cursor.point(left?.barAt);
    // Choices leave the body as it was.
    if (left?.kind !== "choices") {
      body.stopFilter();
      body.cursor.point(left?.cursor);
      body.clearViews();
    }
    place(modelOf(left?.island) ? left.island : "body", left?.inputFocused ? "input" : "body", !!left?.cursorOnBar);
  }

  // Opened from any island, a level shows in the body; choices over the island `next.over` names, the body showing on beneath.
  function push(next) {
    focused.stopFilter();
    // Before they show, so none opens under the row the last ones left it on, which a preview would show.
    if (next.kind === "choices") choices.cursor.point(undefined);
    levels = levels.concat([Object.assign({ inputFocused: inputFocused, island: focused.island, cursor: body.cursor.current, cursorOnBar: cursorOnBar, barAt: bar.cursor.current }, next)]);
    if (next.kind === "choices") return place(choices.island, "body", false);
    body.stopFilter();
    body.cursor.point(undefined);
    body.clearViews();
    place("body", "body", false);
  }

  function find(candidates, name) {
    return candidates.find(item => MenuKeys.matches(item.key, name));
  }

  // So its key dims: a pair the bar's cursor takes, or one reaching nothing on `model`'s island while text has the caret (the input, a filter) or choices are open.
  function yields(item, model) {
    return cursorOnBar && bar.takes.some(name => MenuKeys.matches(item.key ?? "", name))
      || (inputFocused || focused.filtering || choosing || editor !== null) && Keymap.yields(acting, item.key ?? "", model.island);
  }

  // What acts elsewhere closes the menu: a lone cmd. A pair, a toggle, an action and a plugin's activate change what it shows. `closes` overrides.
  function closes(entry) {
    return entry.closes ?? (typeof entry.cmd === "string" && entry.activeWhen == null);
  }

  // A click on a pair runs nothing. `from` is the island it acts on; `by`, a fine pair's step.
  // One with choices opens them, unless it cycles (the entry's `cycle`, else the action's; never toggles), running the one after the one in use.
  function run(entry, name, from = focused, by) {
    const action = from.actionOf(entry);
    const cycles = !!action?.choices && !action.multiple && (entry.cycle ?? action.cycle ?? false);
    if (action?.choices && !cycles) return openChoices(entry, action, from);
    if (action?.prompt) return ask(entry, action, from);
    const second = MenuKeys.names(entry.key ?? "").indexOf(name);
    if (action?.pair && second < 0) return;
    // Read before hide(), which leaves the level.
    const list = from.levelList;
    if (closes(entry)) hide();
    ranEntry(entry);
    if (cycles) {
      const next = nextChoice(Array.from(action.choices()));
      if (next !== undefined) action.choose(next);
      return;
    }
    if (action) return action.run(second === 1, list, root, by);
    const cmd = MenuKeys.isPair(entry) ? Array.from(entry.cmd)[second] : entry.cmd;
    // No command: an entry showing a plugin activates it, as a click on it in a bar does.
    if (!cmd) return Plugins.get(entry.status ?? "")?.activate();
    Commands.run(cmd);
  }

  // Its island's input takes the keys for it, until they leave (place).
  function ask(entry, action, from) {
    focusIsland(from.island, "input");
    internal.asking = { island: from.island, entry: entry, action: action };
  }

  // A key path that opened the menu closes it at its end, unless the entry it ends on sets `closes = false`.
  function ranEntry(entry) {
    internal.ran = entry;
    internal.stays = entry.closes === false;
  }

  function pickList(list, hide, pins) {
    push({ kind: "entry", entry: { list: list, hide: hide, pins: pins }, picking: true, width: Config.menu.width });
    body.filterSlots = 9;
  }

  // Once the input is cleared: an input or the bar gives the keys back to its island first, and a docked level to the body.
  function stepBack() {
    if (focused.filtering && !focused.level.picking) return focused.stopFilter();
    if (inputFocused) return focusOn("body");
    if (cursorOnBar) return focusIsland(focused.island);
    // As a docked level gives the keys back, closing the menu only where a shortcut or path opened them.
    if (choosing) return levels.length > base ? back() : Panels.back();
    if (focused.viewModel && focused.viewModel.stepBack()) return;
    if (focused !== body) return focusIsland("body");
    if (levels.length <= base) Panels.back();
    else back();
  }

  function choose(item) {
    if (!item) return;
    focused.filter.point(item.id);
    activate(item, item.key);
  }

  // A name only shows, unless it is a plugin's, by name or an entry's status.
  function runs(item) {
    const entry = item.entry;
    return !!(item.select || Plugins.get(item.status ?? "") || entry && (entry.cmd || entry.action || entry.submenu || entry.list || entry.view));
  }

  function activate(item, name, from = focused) {
    if (item.enabled === false) return;
    // Quickshell's onlyMenu.
    if (item.app?.onlyMenu) return openMenu(item);
    if (item.select) {
      if (item.closes) hide();
      internal.ran = item;
      item.select();
    } else if (!item.entry) {
      internal.ran = item;
      Plugins.get(item.status)?.activate();
    } else if (item.entry.submenu || item.entry.list || item.entry.view) {
      body.viewModelOf(item.entry.view)?.reset();
      push({ kind: "entry", entry: item.entry, width: item.entry.width });
    } else {
      run(item.entry, name, from);
    }
  }

  // The first after the last; none without any.
  function nextChoice(choices) {
    return choices[(choices.findIndex(choice => choice.active) + 1) % choices.length]?.id;
  }

  // Beside `from`'s island (LevelModel's choices), as wide as the entry says, else fitted to them; others open replace them.
  function openChoices(entry, action, from) {
    const owner = Actions.builtin[entry.action] ? "menu" : "plugin " + (from.level?.entry?.list ?? "");
    warnsChoices(owner, entry.action, Array.from(action.choices()).length);
    warnsCycle(owner, entry, action);
    // The body holds the rows it had while they show (LevelModel.minRows), replaced ones included, so they never move.
    const heldRows = choosing ? level.heldRows : body.rows.length;
    if (choosing) back();
    push({ kind: "choices", entry: entry, action: action, width: entry.width ?? choicesWidth(action, Array.from(action.choices()).slice(0, 9)), over: from.island, heldRows: heldRows });
  }

  // The widest label with its glyphs (the one in use's check) past a row's key, icon and any dot (MenuRow): twelve characters to a third of a level.
  // Each part rounded up, as the row's layout lays it out, else a label a pixel short is cut.
  function choicesWidth(action, choices) {
    const cell = Math.ceil(Metrics.cell);
    const dot = choices.some(choice => choice.dot) ? Config.theme.spacing + cell : 0;
    const chrome = 2 * Metrics.itemPaddingX + cell + Config.theme.spacing + Config.theme.iconSize + dot + Config.theme.spacing + 2 * Config.theme.padding;
    const glyph = Config.theme.spacing + Math.ceil(Metrics.line);
    const glyphs = choice => Array.from(choice.glyphs ?? []).length + (choice.active && !action.multiple ? 1 : 0);
    const widest = Math.max(0, ...choices.map(choice => Math.ceil(Metrics.advance(String(choice.desc ?? choice.id ?? ""))) + glyphs(choice) * glyph));
    return Places.fitted(widest, chrome, 12 * Metrics.cell, Math.round(Config.menu.width / 3));
  }

  // Once per action, as the rest have no digit; whether it warned.
  function warnsChoices(owner, name, count) {
    return count > 9 && warnsOnce(owner + " " + name, owner + ": " + name + " has " + count + " choices; the menu shows the first 9");
  }

  // A plugin's action is known only as it runs, so the check cannot refuse this; whether it warned.
  function warnsCycle(owner, entry, action) {
    return entry.cycle != null && !!action.multiple && warnsOnce(owner + " " + entry.action + " cycle", owner + ": " + entry.action + " toggles its choices, so cycle does nothing");
  }

  function warnsOnce(key, message) {
    if (internal.warned.includes(key)) return false;
    internal.warned.push(key);
    console.warn(message);
    return true;
  }

  // Alt with its digit, or a right click; in the body.
  function openMenu(item) {
    if (item?.actions?.length > 0) push({ kind: "actions", title: item.desc, icon: item.icon ?? "", actions: item.actions, width: body.width });
    else if (item?.app?.hasMenu) push({ kind: "menu", title: item.desc, image: item.image ?? "", handle: item.app.menu, width: body.width });
  }

  // Up as a pair's second key (more): a listed item adjusts itself, a pair steps, a row opening a level steps the pair its status adjusts.
  function act(item, up, from = focused) {
    // Dimmed beneath open choices, as it takes no click.
    if (choosing && from.yielded(item)) return;
    if (item.adjust) return item.adjust(up);
    const adjust = Statuses.of(item.status ?? "").adjust;
    const pair = item.entry?.submenu ? Array.from(item.entry.submenu).find(entry => adjust && entry.action === adjust) : item.paired ? item.entry : null;
    if (pair && from.available(pair)) run(pair, MenuKeys.names(pair.key)[up ? 1 : 0], from);
  }

  // Escape and Tab are kept free by Validation.
  function handleKey(event) {
    // A bare modifier has no name, and Super belongs to the compositor.
    if (event.modifiers & Qt.MetaModifier) return false;
    // A held key repeats on the level it was pressed on, never into the one it opened.
    if (event.isAutoRepeat && level !== internal.pressedOn) return true;
    if (!event.isAutoRepeat) internal.pressedOn = level;
    const name = MenuKeys.name(event);
    // Held, a row acts once, as Return does on the cursor's; a pair steps on.
    const item = event.isAutoRepeat ? Keymap.route(bindings, name)?.item : null;
    if (item && !item.paired) return true;
    return dispatch(name);
  }

  // As typing it from the top level at rest would, the same through a docked level: what a binding reaches.
  function press(path) {
    const closed = !open;
    reset();
    if (!open) show();
    for (const [i, name] of path.trim().split(/\s+/).entries()) {
      // So none past it opens a level on the closed menu.
      if (i > 0 && !inStack) return false;
      internal.ran = null;
      internal.stays = false;
      if (!dispatch(name, false)) return false;
    }
    base = levels.length;
    // Opened for the path, the menu closes after the action it ends on, unless that opened a picker, a draft row or another surface.
    if (closed && internal.ran && !internal.stays && open && !focused.filtering && !editor) hide();
    return true;
  }

  function keyPaths() {
    const lines = [];
    const path = (prefix, key) => MenuKeys.names(key).map(name => "`" + (prefix + " " + name).trim() + "`").join(" ");
    // On Ctrl in their level: a list without a key on its digits, the rest on 0.
    function bar(slots, prefix, depth) {
      for (const part of Validation.barParts(slots)) {
        if (typeof part === "string" || !part.key && !part.list) continue;
        const shown = Math.min(part.limit ?? 9, 9);
        const names = part.key ? MenuKeys.names(part.key) : [shown > 1 ? "1-" + shown : "1", "0"];
        const keys = names.map(name => "`" + (prefix + " Ctrl+" + name).trim() + "`").join(" ");
        lines.push("  ".repeat(depth) + "- " + keys + " " + (part.desc ?? part.status ?? ""));
        if (part.key) walk(part.submenu, (prefix + " Ctrl+" + MenuKeys.names(part.key)[0]).trim(), depth + 1);
      }
    }
    function walk(entries, prefix, depth) {
      for (const entry of Array.from(entries ?? [])) {
        const at = (prefix + " " + MenuKeys.names(entry.key ?? "")[0]).trim();
        lines.push("  ".repeat(depth) + "- " + path(prefix, entry.key ?? "") + " " + (entry.desc ?? entry.status ?? ""));
        for (const [i, pin] of Array.from(entry.pins ?? []).entries()) lines.push("  ".repeat(depth + 1) + "- `" + at + " " + (i + 1) + "` " + pin.desc);
        if (entry.list) lines.push("  ".repeat(depth + 1) + "- `" + at + " 1-9` " + entry.list);
        walk(entry.submenu, at, depth + 1);
        bar(entry.bar, at, depth + 1);
      }
    }
    walk(entries, "", 0);
    bar(root.bar.top, "", 0);
    return lines.join("\n");
  }

  // So a stop coming back later takes no keys.
  Connections {
    target: root.bar

    function onStopsChanged() {
      if (root.bar.stops.length === 0) internal.cursorOnBar = false;
    }
  }

  QtObject {
    id: internal
    property string held: ""
    property string focus: "body"
    property string island: "body"
    property var asking: null
    property bool cursorOnBar: false
    property var pressedOn: null
    // Where TAB comes back to.
    property string tabFrom: "body"
    // The entry or item whose action the last key ran.
    property var ran: null
    // Whether it set `closes = false`.
    property bool stays: false
    // What warnsOnce has warned of, by key.
    property var warned: []
    // The action and choice last previewed, till it is told null.
    property var previewed: null
  }
}
