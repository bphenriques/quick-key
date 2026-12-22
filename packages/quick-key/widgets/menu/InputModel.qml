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

  // { desc, cmd }: the owner's, or { entry, action } for an action's text (MenuModel.ask); none where the layout shows no input.
  readonly property var input: menu.layout.includes("input") ? owner.input : null
  readonly property string desc: input?.desc ?? ""

  // By draftKey, kept as the menu closes and over a reload.
  readonly property var drafts: keptDrafts.value ?? ({})
  readonly property KeptValue keptDrafts: KeptValue {
    key: "drafts"
  }
  // The keys of the levels down to its own, a docked level's as its level's, then an action's taking text; a change to the input's label leaves it be.
  readonly property string draftKey: !input ? "" : JSON.stringify((owner === menu.body ? levels.map(level => level.entry?.key ?? "")
    : menu.levels.slice(0, menu.levels.indexOf(menu.home) + 1).map(level => level.entry?.key ?? "").concat(owner.island)).concat(input.entry ? [input.entry.key] : []))
  readonly property string draft: draftOf(draftKey)
  // Text its action gave back (a failed add), read apart from the typed text, which setting it changes.
  readonly property string given: input?.action?.prompt("").given ?? ""
  // What the empty input takes: the given text, unless cleared since the last send or opening.
  readonly property string giving: given !== internal.dropped ? given : ""

  readonly property QtObject internal: QtObject {
    property string dropped: ""
  }

  // For the prompt to step back as the key does.
  signal escaped

  // The input keeps the text if not taken.
  function submit(text, background) {
    text = text.trim();
    if (!text || !input?.cmd && !input?.action) return false;
    // An action's send refuses with false.
    if (input.action && input.action.send(text) === false) return false;
    if (!input.action) Commands.run(input.cmd, text);
    if (background) menu.hide();
    return true;
  }

  // The input cleared: what it was given stays gone.
  function drop() {
    internal.dropped = given;
  }

  // On a send or an opening, it may be given back again.
  function undrop() {
    internal.dropped = "";
  }

  function draftOf(key) {
    return key ? drafts[key] ?? "" : "";
  }

  function keepDraft(text) {
    if (draftKey && text !== draft) Kept.set("drafts", Object.assign({}, drafts, { [draftKey]: text }));
  }
}
