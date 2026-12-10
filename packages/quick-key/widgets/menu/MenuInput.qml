pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs
import qs.ui
import qs.ui.conversation
import "keymap.js" as Keymap

// The last turn (Exchange) over the line to send; filtering, the line is the filter.
ColumnLayout {
  id: root

  required property MenuModel menu
  readonly property InputModel model: menu.input
  spacing: Config.theme.spacing / 2

  // A click opens the plugin's panel on the whole conversation.
  // It grows and never shrinks within a visit but for a new conversation (Island.holdKey, InputModel.holdKey).
  ListItem {
    id: last
    // Opens once, as the answer ends: while it streams in, its size is not known.
    readonly property bool expands: visible && exchange.overflows && root.model.turn !== root.model.expandedTurn && root.model.turn?.phase !== "working"
    visible: root.model.turn !== null && !root.menu.focused.filtering
    Layout.fillWidth: true
    // So the turn lines up with the prompt.
    Layout.leftMargin: -Metrics.itemPaddingX
    Layout.rightMargin: -Metrics.itemPaddingX
    onExpandsChanged: if (expands) settle.restart()
    verticalPadding: Metrics.itemPaddingY / 2
    dim: root.model.yielded
    onActivated: root.model.expand()

    // Once laid out, so a line cut only for a moment opens nothing, and outside the binding that noticed it.
    Timer {
      id: settle
      interval: 100
      onTriggered: if (last.expands) root.model.overflowed()
    }

    Exchange {
      id: exchange
      Layout.fillWidth: true
      lines: 3
      maximumWidth: root.width * 0.85
      question: root.model.turn?.question ?? ""
      text: root.model.turn?.text ?? ""
      phase: root.model.turn?.phase ?? "done"
      kind: root.model.turn?.kind ?? ""
      activity: root.model.turn?.activity ?? ""
      table: !!root.model.turn?.table
      images: root.model.turn?.images ?? []
      replyImages: root.model.turn?.replyImages ?? []
    }
  }

  Prompt {
    id: prompt
    Layout.fillWidth: true
    readonly property bool filter: root.menu.focused.filtering
    focused: root.menu.inputFocused || filter
    dim: root.model.yielded
    // A turn shows its own spinner; without one (a chat in the plugin's panel), the prompt does.
    busy: root.model.busy && root.model.turn === null && !filter
    key: filter || !root.model.input ? "" : "Tab"
    glyph: filter ? Glyphs.search : Glyphs.prompt
    placeholder: filter ? Words.filterPrompt : root.model.turn ? Words.next(root.model.turn.phase, root.model.input?.desc ?? "") : root.model.input?.desc ?? ""
    // Filtering, its range; else Escape while it clears, its plugin's keys that act here, past conversations while it can list them and the text is empty,
    // then the agent it asks, with two or more, as a panel's prompt names it.
    keys: filter ? root.menu.focused.filter.range : !root.menu.inputFocused ? []
      : (text !== "" ? [{ key: "Escape", what: Words.clear, clickable: true }] : [])
        .concat(root.model.keys.map(entry => ({ key: entry.key, what: entry.what, clickable: true })))
        .concat(text === "" && root.model.plugin?.recalls ? [{ key: "Ctrl+r", what: Words.history, clickable: true }] : [])
        .concat(root.model.agents.length > 1 ? [{ key: "", what: root.model.plugin?.title ?? "" }] : [])
    onPicked: key => key === "Escape" ? stepBack() : key === "Ctrl+r" ? root.model.recall() : root.model.press(key)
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

    // Selected, so Return retries it and typing replaces it.
    Connections {
      target: root.model.plugin

      function onTurnChanged() {
        if (root.model.plugin?.turn?.phase === "error" && prompt.text === "") prompt.set(root.model.lastSent, true);
      }
    }
  }
}
