pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell

// A third of a bar; crowded, the sides and the centre shorten their text together, each item to its least (see StatusLine).
Item {
  id: slot

  required property MenuModel menu
  property var items: []
  property int alignment: Qt.AlignLeft
  readonly property bool centre: alignment === Qt.AlignHCenter
  // Summed from its items: asking the row while the bar tears down its old items reads freed memory (a crash moving between levels).
  readonly property real contentMinimum: Array.from(row.children).reduce((sum, item) => sum + (item.visible && item.implicitWidth > 0 ? item.Layout.minimumWidth : 0), 0)
  readonly property real wanted: row.implicitWidth
  // Its items' values' whole widths, and what a crowded bar leaves each (BarItem).
  readonly property var values: Array.from(row.children).reduce((all, item) => item.visible && item.values ? all.concat(item.values) : all, [])
  property real keeps: 0
  // For an island behind it.
  readonly property Item content: row
  // On the sides: what their items need, or what either needs when there is a centre to keep centred.
  property real sideMinimum: 0
  property bool centred: false
  // Its items take the cursor (BarItem).
  property bool menuBar: false

  visible: !centre || slot.items.length > 0
  Layout.fillWidth: true
  Layout.minimumWidth: centre ? contentMinimum : sideMinimum
  Layout.preferredWidth: centre || !centred ? row.implicitWidth : sideMinimum
  Layout.maximumWidth: centre ? row.implicitWidth : Number.POSITIVE_INFINITY
  implicitHeight: row.implicitHeight

  RowLayout {
    id: row
    anchors.verticalCenter: parent.verticalCenter
    // Its items' text gives way instead (see StatusLine).
    width: Math.min(implicitWidth, slot.width)
    x: slot.alignment === Qt.AlignRight ? slot.width - width : slot.alignment === Qt.AlignHCenter ? (slot.width - width) / 2 : 0
    // Each item's own padding spaces them.
    spacing: 0

    Repeater {
      // By item, so a tray icon's hover and tip follow it as others come and go.
      model: ScriptModel {
        values: slot.items
        objectProp: "uid"
      }

      BarItem {
        required property var modelData
        item: modelData
        menu: slot.menu
        menuBar: slot.menuBar
        keeps: slot.keeps
      }
    }
  }
}
