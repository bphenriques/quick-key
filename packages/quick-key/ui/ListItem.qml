pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs

// Lit under the pointer or while current; children laid out in a RowLayout across its width.
Rectangle {
  id: root

  default property alias content: row.data
  property bool dimsWhenDisabled: true
  // The item the keys are on (a selected day, an event in focus).
  property bool current: false
  property real verticalPadding: Metrics.itemPaddingY
  // Above it after a moment under the pointer: an icon alone named, a cut row whole.
  property string tip: ""
  // Its text shortened to fit, so the tip shows while current too, as the keys reach it.
  property bool cut: false

  readonly property bool hovered: mouse.containsMouse

  signal activated
  signal secondaryActivated
  signal middleActivated
  signal scrolled(bool up)

  implicitWidth: row.implicitWidth + 2 * Metrics.itemPaddingX
  // Squeezed, its text shortens, never its icons.
  Layout.minimumWidth: row.Layout.minimumWidth + 2 * Metrics.itemPaddingX
  implicitHeight: row.implicitHeight + 2 * verticalPadding
  radius: Config.theme.itemRadius
  opacity: enabled || !dimsWhenDisabled ? 1 : Config.theme.disabledOpacity
  // Lit on hover only while it takes a click (a disabled item hovers for its tip); no easing, which trails a pointer.
  color: mouse.pressed ? Tone.wash("primary", 2) : current || hovered && enabled ? Tone.wash("primary") : "transparent"

  RowLayout {
    id: row
    anchors.verticalCenter: parent.verticalCenter
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.leftMargin: Metrics.itemPaddingX
    anchors.rightMargin: Metrics.itemPaddingX
    spacing: Config.theme.spacing
  }

  WheelSteps {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    onClicked: event => event.button === Qt.RightButton ? root.secondaryActivated() : event.button === Qt.MiddleButton ? root.middleActivated() : root.activated()
    onStepped: up => root.scrolled(up)
  }

  // Built only with a tip to show, as most rows have none.
  Loader {
    active: root.tip !== ""
    sourceComponent: Tip {
      parent: root
      wanted: root.hovered || root.cut && root.current
      text: root.tip
    }
  }
}
