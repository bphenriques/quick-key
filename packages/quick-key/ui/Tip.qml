import QtQuick
import qs

// What the pointer rests on, named above it after a moment: an icon alone (a tray app) says nothing to a mouse.
Surface {
  id: root

  property bool hovered: false
  property string text

  Timer {
    id: rest
    property bool done: false
    interval: 500
    running: root.hovered && !done
    onTriggered: done = true
  }

  Fade {
    id: fade
    shown: root.hovered && rest.done
    // While what it names shows: its own visibility follows the fade.
    eases: root.parent?.visible ?? true
  }

  onHoveredChanged: if (!hovered) rest.done = false

  visible: fade.loaded && text !== ""
  opacity: fade.value
  width: label.implicitWidth + 2 * Metrics.itemPaddingX
  height: label.implicitHeight + 2 * Metrics.itemPaddingY
  radius: Config.theme.itemRadius
  anchors.horizontalCenter: parent.horizontalCenter
  // Above, away from the menu's edge, so it never leaves the screen.
  anchors.bottom: parent.top
  anchors.bottomMargin: Config.theme.spacing

  Label {
    id: label
    anchors.centerIn: parent
    text: root.text
  }
}
