pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs
import qs.ui
import "keymap.js" as Keymap

// The line to send; filtering, the line is the filter.
ColumnLayout {
  id: root

  required property MenuModel menu
  readonly property InputModel model: menu.input
  spacing: Config.theme.spacing / 2

  Prompt {
    id: prompt
    Layout.fillWidth: true
    readonly property bool filter: root.menu.focused.filtering
    focused: root.menu.inputFocused || filter
    dim: root.model.yielded
    key: filter || !root.model.input ? "" : "Tab"
    // An action's for the text typed (docs/src/plugins.md#prompt): { desc, glyphs, swatch, given }.
    readonly property var asked: root.model.input?.action?.prompt(text) ?? null
    glyph: filter ? Glyphs.search : (root.model.input?.action?.icon ? root.model.input.action.icon() : "") || Glyphs.prompt
    placeholder: filter ? Words.filterPrompt : asked?.desc ?? root.model.desc
    glyphs: asked?.glyphs ?? []
    swatch: asked?.swatch ?? ""
    // Filtering, its range; else Escape while it clears.
    keys: filter ? root.menu.focused.filter.range : root.menu.inputFocused && text !== "" ? [{ key: "Escape", what: Words.clear, clickable: true }] : []
    onPicked: stepBack()
    onTapped: if (root.model.input) root.menu.focusOn("input")
    onBack: root.menu.stepBack()
    // As it opens or moves to another input; filtering, the filter's.
    readonly property string owner: root.model.draftKey
    onOwnerChanged: if (!filter) load()
    onFilterChanged: load()
    Component.onCompleted: load()
    // Text its action gave back (a failed add), selected, unless another is typed; read apart from the text, which setting it changes.
    readonly property string given: root.model.input?.action?.prompt("").given ?? ""
    // Cleared, it stays gone until the next send or opening.
    property string dropped: ""
    readonly property string giving: given !== dropped ? given : ""
    onGivingChanged: if (giving && text === "") set(giving, true)

    function load() {
      const draft = filter ? "" : root.model.draftOf(owner);
      const back = !filter && !draft && giving !== "";
      set(back ? giving : draft, back);
    }
    onTextChanged: {
      if (!filter) root.model.keepDraft(text);
      if (!filter && text === "" && given) dropped = given;
      else if (!root.menu.focused.filter.search(text)) clear();
    }
    sends: !filter
    onSent: background => send(background)
    // Escape clears first; the bar's keys reach the menu only as the text leaves them (c stays copy).
    onKeyPressed: event => {
      const name = MenuKeys.name(event);
      if (prompt.focused && name !== "Escape" && Keymap.route(root.menu.bindings, name)?.island !== "bar" && root.menu.dispatch(name)) event.accepted = true;
    }

    function send(background) {
      // Cleared first: sending may close the menu, and the prompt with it.
      const text = prompt.text;
      prompt.clear();
      if (!root.model.submit(text, background)) prompt.set(text);
      prompt.dropped = "";
    }

    // The draft, the caret at its end.
    Connections {
      target: root.menu

      function onOpened() {
        prompt.dropped = "";
        prompt.load();
      }
    }

    Connections {
      target: root.model

      function onEscaped() {
        prompt.stepBack();
      }
    }
  }
}
