import QtQuick
import QtQuick.Layouts
import qs

// A line to send: its key while waiting, else a glyph or spinner, then text growing to `maxLines`; Escape the owner leaves clears it, then emits `back`.
RowLayout {
  id: root

  // A click asks for the keys through `tapped`.
  property bool focused: true
  // Its key reaches nothing now (KeyHint.dim), nor does a click.
  property bool dim: false
  property bool busy: false
  property var key: ""
  property string glyph: Glyphs.prompt
  property alias text: area.text
  property alias placeholder: area.placeholder
  property alias maxLines: area.maxLines
  // A legend on its right, as KeyLegend takes it; a click is `picked`.
  property var keys: []
  // Kept for the legend however little it says, so a change to it never moves the text.
  property real keysWidth: 0
  // As wide as the key's name (TAB), so the text holds still as it takes the keys, or an owner's column (a card's icon).
  property real slot: Math.max(Metrics.line, keyHint.implicitWidth)
  // Return sends (`sent`), in the background with Ctrl+Shift, Shift+Return breaking the line; off, Return reaches `keyPressed` (a filter's).
  property bool sends: true
  // So one line is `Metrics.prompt` tall and more grow by lines.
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
      visible: !root.busy && !root.focused && root.key !== ""
      key: root.key
      dim: root.dim
    }

    Icon {
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      visible: root.busy || root.focused || root.key === ""
      square: false
      busy: root.busy
      tone: root.focused && !root.busy ? "primary" : "dim"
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
      if (!event.accepted && event.key === Qt.Key_Escape) {
        root.stepBack();
        event.accepted = true;
      }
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
    Layout.alignment: Qt.AlignTop
    Layout.topMargin: root.margin
    verticalPadding: 0
    visible: root.keys.length > 0
    Layout.preferredWidth: Math.max(implicitWidth, root.keysWidth)
    keys: root.keys
    onPicked: key => root.picked(key)
  }
}
