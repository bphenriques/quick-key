pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.ui

// A held key's list (MenuModel.hints), each row still running on a click; `fits`, its rows as wide as they draw, else sharing its columns evenly.
GridLayout {
  id: root

  required property MenuModel menu
  required property LevelModel level
  property bool shown: true
  property bool fits: false
  visible: shown
  columnSpacing: Metrics.columnGap
  rowSpacing: 0

  Repeater {
    model: root.shown ? root.menu.hints.length : 0

    MenuRow {
      required property int index
      item: root.menu.hints[index] ?? ({})
      menu: root.menu
      level: root.level
      Layout.fillWidth: true
      Layout.preferredWidth: root.fits ? -1 : 1
      chars: root.menu.keyChars(root.menu.hints)
    }
  }
}
