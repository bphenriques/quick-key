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
    glyph: filter ? Glyphs.search : Glyphs.prompt
    placeholder: filter ? Words.filterPrompt : root.model.desc
    // Filtering, its range; else Escape while it clears.
    keys: filter ? root.menu.focused.filter.range : root.menu.inputFocused && text !== "" ? [{ key: "Escape", what: Words.clear, clickable: true }] : []
    onPicked: stepBack()
    maxLines: 1
    onTapped: if (root.model.input) root.menu.focusOn("input")
    onBack: root.menu.stepBack()
    // As it opens or moves to another input; filtering, the filter's.
    readonly property string owner: root.model.draftKey
    onOwnerChanged: if (!filter) set(root.model.draftOf(owner))
    onFilterChanged: set(filter ? "" : root.model.draftOf(owner))
    Component.onCompleted: set(filter ? "" : root.model.draftOf(owner))
    onTextChanged: {
      if (!filter) root.model.keepDraft(text);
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
    }

    // The draft, the caret at its end.
    Connections {
      target: root.menu

      function onOpened() {
        prompt.set(prompt.filter ? "" : root.model.draftOf(prompt.owner));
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
