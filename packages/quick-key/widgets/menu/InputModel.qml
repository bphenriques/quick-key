import QtQuick
import qs.services

// A level's input and the command it runs (docs/src/menu.md#input); the menu keeps which part has the keys.
QtObject {
  id: root

  required property MenuModel menu

  // The focused island; under open choices, the one they give the cursor back to, its input staying with its keys yielded.
  readonly property var owner: menu.choosing ? menu.modelOf(menu.level.island) ?? menu.body : menu.focused
  readonly property bool yielded: menu.choosing
  // Open choices leave its draft as it was.
  readonly property var levels: menu.choosing ? menu.levels.slice(0, -1) : menu.levels

  // { desc, cmd, after }: the owner's; none where the layout shows no input.
  readonly property var input: menu.layout.includes("input") ? owner.input : null
  readonly property string desc: input?.desc ?? ""

  // By draftKey, kept as the menu closes and over a reload.
  readonly property var drafts: keptDrafts.value ?? ({})
  readonly property KeptValue keptDrafts: KeptValue {
    key: "drafts"
  }
  // The keys of the levels down to its own, a docked level's as its level's, so a change to the input's label leaves it be.
  readonly property string draftKey: !input ? "" : JSON.stringify(owner === menu.body ? levels.map(level => level.entry?.key ?? "")
    : menu.levels.slice(0, menu.levels.indexOf(menu.home) + 1).map(level => level.entry?.key ?? "").concat(owner.island))
  readonly property string draft: draftOf(draftKey)

  // For the prompt to step back as the key does.
  signal escaped

  // The input keeps the text if not taken.
  function submit(text, background) {
    text = text.trim();
    if (!text || !input?.cmd) return false;
    Commands.runThen(input.cmd, input.after ?? "", text);
    if (background) menu.hide();
    return true;
  }

  function draftOf(key) {
    return key ? drafts[key] ?? "" : "";
  }

  function keepDraft(text) {
    if (draftKey && text !== draft) Kept.set("drafts", Object.assign({}, drafts, { [draftKey]: text }));
  }
}
