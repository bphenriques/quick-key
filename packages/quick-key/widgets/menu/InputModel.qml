import QtQuick
import qs.services
import "keymap.js" as Keymap

// A level's input and what it starts (docs/src/menu.md#input); the menu keeps which part has the keys.
QtObject {
  id: root

  required property MenuModel menu

  // { desc, cmd, plugin, context, after }: the focused island's (LevelModel.input); none where the layout shows no input.
  readonly property var input: menu.layout.includes("input") ? menu.focused.input : null
  // Without a `cmd`: its own plugin, else the one its level lists.
  readonly property var plugin: input && !input.cmd ? Plugins.get(input.plugin ?? menu.focused.level?.entry?.list ?? "") : null
  readonly property bool busy: plugin?.busy ?? false
  readonly property var turn: plugin?.turn ?? null
  // Its plugin's keys marked `input` that act now, while a turn shows here, but those the bar holds (Plugin.keys).
  readonly property var keys: !turn ? [] : Array.from(plugin.keys ?? []).filter(entry => entry.input && entry.shows() && !Keymap.barred(menu.bar.keyed).some(binding => binding.key === entry.key))
  // The text last sent, which a failed turn gives back to the input.
  property string lastSent: ""

  // By draftKey, kept as the menu closes and over a reload (Kept).
  readonly property var drafts: keptDrafts.value ?? ({})
  readonly property KeptValue keptDrafts: KeptValue {
    key: "drafts"
  }
  // The keys of the levels down to its own, a pinned level's as its level's, which a change to the input's label leaves be; "" without an input.
  readonly property string draftKey: !input ? "" : JSON.stringify(menu.focused === menu.body ? menu.levels.map(level => level.entry?.key ?? "")
    : menu.levels.slice(0, menu.levels.indexOf(menu.home) + 1).map(level => level.entry?.key ?? "").concat(menu.focused.island))
  readonly property string draft: draftOf(draftKey)

  // By island, the plugin its input showed while the menu stays on the same levels, whose leaving, or the menu closing, ends them all (Plugin.endVisit); the keys moving between islands end none.
  property var visiting: ({})
  // The open levels' keys the visits belong to, "" out of the menu's stack.
  property string lastVisit: ""
  // What its island's height holds for (Island.holdKey): the visit, until a key of its plugin's ends the turn it shows.
  property int conversation: 0
  readonly property string holdKey: lastVisit && lastVisit + conversation

  // Called last by each of the menu's transitions, so it reads them settled; only the input on screen is displayed (Plugin.displayed).
  function settle() {
    const key = menu.inStack ? JSON.stringify(menu.levels.map(level => level.entry?.key ?? level.kind)) : "";
    if (key !== lastVisit) {
      for (const each of new Set(Object.values(visiting).filter(Boolean))) each.endVisit();
      visiting = ({});
      lastVisit = key;
    }
    const shown = key ? plugin : null;
    const left = visiting[menu.focused.island];
    const before = Object.values(visiting);
    visiting = Object.assign({}, visiting, { [menu.focused.island]: shown });
    const now = Object.values(visiting).filter(Boolean);
    if (left && !now.includes(left)) left.endVisit();
    if (shown && !before.includes(shown)) shown.startVisit();
    for (const each of now) each.display(each === shown && menu.open);
  }

  // A turn the island cannot hold opens the plugin's panel by itself, as a popup does: once, so coming back does not open it again.
  property var expandedTurn: null

  // ESC clicked in the bar's legend while filtering, for the prompt to step back as the key does.
  signal escaped

  // True when taken; the input keeps the text if not.
  function submit(text, background) {
    text = text.trim();
    if (!text || !input || busy) return false;
    if (input.cmd) Commands.runThen(input.cmd, input.after ?? "", text);
    // A plugin that failed to load takes nothing.
    else if (!plugin || plugin.submit(text, input.after ?? "", input.context ?? "") === false) return false;
    lastSent = text;
    if (background) menu.hide();
    return true;
  }

  function recall() {
    return !!plugin?.recall();
  }

  function press(key) {
    const entry = keys.find(entry => entry.key === key);
    if (!entry || entry.run() === false) return false;
    if (!turn) conversation++;
    return true;
  }

  // The plugin's own panel on the conversation, over the menu: stepping back from it shows this level again with its input focused, the visit going on.
  function expand() {
    menu.focusOn("input");
    plugin?.expand();
  }

  function overflowed() {
    if (turn === expandedTurn || turn?.phase === "working") return;
    expandedTurn = turn;
    expand();
  }

  function draftOf(key) {
    return key ? drafts[key] ?? "" : "";
  }

  function keepDraft(text) {
    if (draftKey && text !== draft) Kept.set("drafts", Object.assign({}, drafts, { [draftKey]: text }));
  }
}
