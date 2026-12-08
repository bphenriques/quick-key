import QtQuick
import qs

// After a moment `wanted`, names what the pointer rests on (an icon alone says nothing to a mouse) or shows a cut row whole.
Surface {
  id: root

  property bool wanted: false
  property string text

  Timer {
    id: rest
    property bool done: false
    interval: 500
    running: root.wanted && !done
    onTriggered: done = true
  }

  Fade {
    id: fade
    shown: root.wanted && rest.done
    // Its own visibility follows the fade.
    eases: root.parent?.visible ?? true
  }

  onWantedChanged: if (!wanted) rest.done = false

  visible: fade.loaded && text !== ""
  opacity: fade.value
  width: label.implicitWidth + 2 * Metrics.itemPaddingX
  height: label.implicitHeight + 2 * Metrics.itemPaddingY
  radius: Config.theme.itemRadius
  anchors.horizontalCenter: parent.horizontalCenter
  // Away from the menu's edge, so it never leaves the screen.
  anchors.bottom: parent.top
  anchors.bottomMargin: Config.theme.spacing

  Label {
    id: label
    anchors.centerIn: parent
    text: root.text
  }
}
