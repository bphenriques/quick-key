import QtQuick
import QtQuick.Layouts
import qs
import qs.ui

// Yours (`mine`) a bubble on the right, the other plain on the left; as wide as its content, up to `maximumWidth`.
Rectangle {
  id: root

  default property alias content: column.data
  property bool mine: false
  // A message that did not go through.
  property bool faded: false
  property real maximumWidth: Infinity
  // Takes `maximumWidth` whatever it holds: cut text reports the width it was cut to, and sized by it the bubble would never settle.
  property bool full: false

  readonly property real paddingX: mine ? Metrics.itemPaddingX : 0

  Layout.alignment: mine ? Qt.AlignRight : Qt.AlignLeft
  Layout.preferredWidth: full ? maximumWidth : Math.min(column.implicitWidth + 2 * paddingX, maximumWidth)
  implicitHeight: column.implicitHeight + 2 * Metrics.itemPaddingY
  radius: Config.theme.itemRadius * 2
  color: mine ? Config.colors.bubble : "transparent"
  opacity: faded ? Config.theme.disabledOpacity : 1

  ColumnLayout {
    id: column
    anchors.fill: parent
    anchors.leftMargin: root.paddingX
    anchors.rightMargin: root.paddingX
    anchors.topMargin: Metrics.itemPaddingY
    anchors.bottomMargin: Metrics.itemPaddingY
    spacing: Config.theme.spacing / 2
  }
}
