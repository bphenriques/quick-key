import QtQuick
import QtQuick.Layouts
import qs

// Row with pointer input and a highlight under the pointer or while current; children are laid out in a RowLayout spanning its width.
Rectangle {
  id: root

  default property alias content: row.data
  property bool dimsWhenDisabled: true
  // The item the keys are on (a selected day, an event in focus), highlighted as the pointer does.
  property bool current: false
  property real verticalPadding: Metrics.itemPaddingY

  readonly property bool hovered: mouse.containsMouse

  signal activated
  signal secondaryActivated
  signal middleActivated
  signal scrolled(bool up)

  implicitWidth: row.implicitWidth + 2 * Metrics.itemPaddingX
  // Squeezed in a layout, no narrower than its content can go (its text shortened, never its icons).
  Layout.minimumWidth: row.Layout.minimumWidth + 2 * Metrics.itemPaddingX
  implicitHeight: row.implicitHeight + 2 * verticalPadding
  radius: Config.theme.itemRadius
  // Disabled rows dim whole, images included.
  opacity: enabled || !dimsWhenDisabled ? 1 : Config.theme.disabledOpacity
  // Highlighted under the pointer while it takes a click (a disabled item still gets hover, for its tip) or while current, more so while pressed, so a click is felt; at once, as easing trails a moving pointer.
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
}
