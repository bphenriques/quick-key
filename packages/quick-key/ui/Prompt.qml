pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs

// A line to send: its key while waiting, else a glyph, then its text; Escape the owner leaves clears it, then emits `back`.
RowLayout {
  id: root

  // A click asks for the keys through `tapped`.
  property bool focused: true
  // Its key reaches nothing now (KeyHint.dim), nor does a click.
  property bool dim: false
  property var key: ""
  property string glyph: Glyphs.prompt
  property alias text: area.text
  property alias placeholder: area.placeholder
  // A legend on its right, as KeyLegend takes it; a click is `picked`.
  property var keys: []
  // Past the legend, what the text says (a task's priority, the list it lands in), as a row's glyphs and swatch sit.
  property var glyphs: []
  property string swatch: ""
  // As wide as the key's name (TAB), so the text holds still as it takes the keys, or an owner's column (a row's icon).
  property real slot: Math.max(Metrics.line, keyHint.implicitWidth)
  // Return sends (`sent`), in the background with Ctrl+Shift; off, Return reaches `keyPressed` (a filter's).
  property bool sends: true
  // Its glyph in the middle of `slot`, where an owner's column centres its icons (a task's checkbox); else on its left, where its key starts.
  property bool centred: false
  // So its line is `Metrics.prompt` tall.
  readonly property real margin: (Metrics.prompt - Math.ceil(Metrics.line)) / 2

  signal sent(bool background)
  signal keyPressed(var event)
  signal tapped
  signal back
  signal picked(var key)

  // Escape's own steps: clear, then the owner's.
  function stepBack() {
    if (text === "") back();
    else area.clear();
  }

  function clear() {
    area.clear();
  }

  function set(text, selected) {
    area.set(text, selected);
  }

  spacing: Config.theme.spacing

  Item {
    Layout.alignment: Qt.AlignTop
    Layout.topMargin: root.margin
    implicitWidth: root.slot
    implicitHeight: Metrics.line

    KeyHint {
      id: keyHint
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      visible: !root.focused && root.key !== ""
      key: root.key
      dim: root.dim
    }

    Icon {
      x: root.centred ? (parent.width - width) / 2 : 0
      anchors.verticalCenter: parent.verticalCenter
      visible: root.focused || root.key === ""
      square: false
      tone: root.focused ? "primary" : "dim"
      glyph: root.glyph
      size: Metrics.line
    }
  }

  TextArea {
    id: area
    Layout.fillWidth: true
    Layout.preferredHeight: implicitHeight
    Layout.topMargin: root.margin
    Layout.bottomMargin: root.margin
    activeFocusOnPress: root.focused
    onKeyPressed: event => {
      const send = root.sends ? MenuKeys.sends(event) : "";
      if (send) {
        root.sent(send === "background");
        event.accepted = true;
        return;
      }
      root.keyPressed(event);
      if (!event.accepted && event.key === Qt.Key_Escape) root.stepBack();
      // One line: a Return it does not send (S-RET) breaks none.
      if (!event.accepted && [Qt.Key_Escape, Qt.Key_Return, Qt.Key_Enter].includes(event.key)) event.accepted = true;
    }

    // Over the text, which takes the press itself: focused, it hands the text the pointer again.
    MouseArea {
      anchors.fill: parent
      enabled: !root.focused
      onClicked: if (!root.dim) root.tapped()
    }
  }

  // Unpadded, so showing it never grows the prompt.
  KeyLegend {
    id: legend
    Layout.alignment: Qt.AlignTop
    Layout.topMargin: root.margin
    verticalPadding: 0
    visible: root.keys.length > 0
    keys: root.keys
    onPicked: key => root.picked(key)
  }

  Repeater {
    model: root.glyphs.length

    Icon {
      required property int index
      Layout.alignment: Qt.AlignTop
      Layout.topMargin: root.margin
      size: Metrics.line
      tone: "dim"
      glyph: root.glyphs[index] ?? ""
    }
  }

  Swatch {
    Layout.alignment: Qt.AlignTop
    Layout.topMargin: root.margin + (Metrics.line - Metrics.cell) / 2
    visible: root.swatch !== ""
    size: Metrics.cell
    fill: root.swatch || "transparent"
  }
}
