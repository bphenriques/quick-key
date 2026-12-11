import QtQuick
import qs.services
import "keymap.js" as Keymap

// A level's input and what it starts (docs/src/menu.md#input); the menu keeps which part has the keys.
QtObject {
  id: root

  required property MenuModel menu

  // The focused island; under open choices, the one they give the cursor back to, its input staying with its keys yielded.
  readonly property var owner: menu.choosing ? menu.modelOf(menu.level.island) ?? menu.body : menu.focused
  readonly property bool yielded: menu.choosing
  // Open choices leave its draft and visit as they were.
  readonly property var levels: menu.choosing ? menu.levels.slice(0, -1) : menu.levels

  // { desc, cmd, plugin, context, after }: the owner's; none where the layout shows no input.
  readonly property var input: menu.layout.includes("input") ? owner.input : null
  // Without a `cmd`: its own plugin, else the one its level lists.
  readonly property var named: input && !input.cmd ? Plugins.get(input.plugin ?? owner.level?.entry?.list ?? "") : null
  // The top input's agents (Ask's C-t), the one it last stepped to kept as drafts are; one no longer among them gives way to the config's.
  readonly property var agents: input && owner.level === null ? Array.from(named?.agents ?? []) : []
  readonly property KeptValue keptAgent: KeptValue {
    key: "menu.agent"
  }
  readonly property var plugin: agents.includes(keptAgent.value) ? Plugins.get(keptAgent.value) : named
  // Past conversations (C-r) are the top input's, as its agents are; a level's input only adds to its level.
  readonly property bool recalls: !!input && owner.level === null && !!plugin?.recalls
  // Its desc, {title} naming the plugin it gives the text to, so a C-t shows there.
  readonly property string desc: (input?.desc ?? "").replace(/\{title\}/g, plugin?.title ?? "")
  readonly property bool busy: plugin?.busy ?? false
  readonly property var turn: plugin?.turn ?? null
  // Its plugin's `input` keys that act now, while a turn shows here, and the top input's C-t, but those the bar holds (Plugin.keys).
  readonly property var keys: (!turn ? [] : Array.from(plugin.keys ?? []).filter(entry => entry.input && entry.shows()))
    .concat(agents.length > 1 ? [{ key: "Ctrl+t", what: plugin?.nextAgent?.title ?? "", run: () => stepAgent() }] : [])
    .filter(entry => !Keymap.barred(menu.bar.keyed).some(binding => binding.key === entry.key))
  // A failed turn gives it back to the input.
  property string lastSent: ""

  // By draftKey, kept as the menu closes and over a reload.
  readonly property var drafts: keptDrafts.value ?? ({})
  readonly property KeptValue keptDrafts: KeptValue {
    key: "drafts"
  }
  // The keys of the levels down to its own, a pinned level's as its level's, so a change to the input's label leaves it be.
  readonly property string draftKey: !input ? "" : JSON.stringify(owner === menu.body ? levels.map(level => level.entry?.key ?? "")
    : menu.levels.slice(0, menu.levels.indexOf(menu.home) + 1).map(level => level.entry?.key ?? "").concat(owner.island))
  readonly property string draft: draftOf(draftKey)

  // By island; leaving these levels or closing the menu ends them all (Plugin.endVisit), moving between islands none.
  property var visiting: ({})
  // "" out of the menu's stack.
  property string lastVisit: ""
  // Island.holdKey: the visit, until a key of its plugin's ends the turn it shows.
  property int conversation: 0
  readonly property string holdKey: lastVisit && lastVisit + conversation

  // Called last by each of the menu's transitions, so it reads them settled; only the input on screen is displayed (Plugin.displayed).
  function settle() {
    const key = menu.inStack ? JSON.stringify(levels.map(level => level.entry?.key ?? level.kind)) : "";
    if (key !== lastVisit) {
      for (const each of new Set(Object.values(visiting).filter(Boolean))) each.endVisit();
      visiting = ({});
      lastVisit = key;
    }
    const shown = key ? plugin : null;
    const left = visiting[owner.island];
    const before = Object.values(visiting);
    visiting = Object.assign({}, visiting, { [owner.island]: shown });
    const now = Object.values(visiting).filter(Boolean);
    if (left && !now.includes(left)) left.endVisit();
    if (shown && !before.includes(shown)) shown.startVisit();
    for (const each of now) each.display(each === shown && menu.open);
  }

  // A turn the island cannot hold opens the plugin's panel once, as a popup does, so coming back does not open it again.
  property var expandedTurn: null

  // For the prompt to step back as the key does.
  signal escaped

  // The input keeps the text if not taken.
  function submit(text, background) {
    text = text.trim();
    if (!text || !input || busy) return false;
    if (input.cmd) Commands.runThen(input.cmd, input.after ?? "", text);
    else if (!plugin || plugin.submit(text, input.after ?? "", input.context ?? "") === false) return false;
    lastSent = text;
    if (background) menu.hide();
    return true;
  }

  function recall() {
    return recalls && !!plugin.recall();
  }

  // The draft stays, being the level's.
  function stepAgent() {
    Kept.set("menu.agent", plugin.nextAgent.name);
    settle();
  }

  function press(key) {
    const entry = keys.find(entry => entry.key === key);
    if (!entry || entry.run() === false) return false;
    if (!turn) conversation++;
    return true;
  }

  // Over the menu: stepping back from it shows this level again with its input focused, the visit going on.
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
