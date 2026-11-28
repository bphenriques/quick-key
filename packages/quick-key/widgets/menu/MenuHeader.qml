pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs
import qs.ui

// The bar of the island with the cursor: its actions and legend, then its level's slots like waybar's modules-left, -center and -right; as in waybar, nothing grows the menu.
RowLayout {
  id: header

  required property MenuModel menu
  // The width it is given (the Stack's room past its padding): deciding from its laid-out width, which follows what it decides, loops.
  required property real room
  // Both sides as wide when there is a centre to keep centred and room for both at that width; crowded, each side keeps what it needs, so the shortage falls on the text that can give most.
  readonly property bool centred: centreSlot.visible && 2 * Math.max(leftSlot.wanted, rightSlot.wanted) + centreSlot.wanted + 2 * spacing <= room
  readonly property real sideMinimum: Math.max(leftSlot.contentMinimum, rightSlot.contentMinimum)
  // What the slots and the legend at its widest leave the actions: with less than every label needs, all show their glyphs alone, wherever the cursor is.
  readonly property real slotsWidth: [leftSlot, centreSlot, rightSlot].reduce((sum, slot) => sum + (slot.visible ? slot.wanted + spacing : 0), 0)
  readonly property real actionsRoom: room - slotsWidth - (menu.bar.widestLegend.length > 0 ? widestLegend.implicitWidth + actions.spacing : 0)
  readonly property real labelledWidth: Array.from(labelled.children).reduce((sum, row) => sum + row.implicitWidth, Math.max(0, menu.bar.actions.length - 1) * actions.spacing)
  readonly property bool compact: labelledWidth > actionsRoom
  // What the bar needs at least, every text shortened, a spacing between each two items: past its width it overflows, which only a wider menu or fewer items mends, so the log says so.
  readonly property real needed: [leftSlot, centreSlot, rightSlot].reduce((sum, slot) => sum + (slot.visible ? slot.Layout.minimumWidth + spacing : 0), actions.visible ? 0 : -spacing)
  readonly property bool overflows: width > 0 && needed > width + 1
  onOverflowsChanged: if (overflows) settle.restart()

  // Told once laid out: until the compositor sizes a new window, its islands take the window's placeholder width.
  Timer {
    id: settle
    interval: 100
    onTriggered: if (header.overflows) console.warn("menu: the bar needs " + Math.ceil(header.needed) + " px, more than its " + Math.floor(header.width)
      + ": widen menu.width or the level's width, or list fewer items")
  }

  // What each surface holds with `menu.splitBar`: the actions, then each slot's items, which its island draws apart.
  readonly property var parts: [actions, leftSlot.content, centreSlot.content, rightSlot.content]

  signal picked(var key)

  // As islands, wider apart by the padding each island adds on either side.
  spacing: Config.theme.spacing + (Config.menu.splitBar ? 2 * Config.theme.padding : 0)

  // As their rows draw them, so an action keeps its icon, state and value on the bar; filtering, the filter's keys alone.
  RowLayout {
    id: actions
    visible: header.menu.bar.actions.length > 0 || header.menu.bar.legend.length > 0
    // Shrinks, never grows: past their glyphs alone, its rows' text gives way, as the slots' does.
    Layout.fillWidth: true
    Layout.maximumWidth: implicitWidth
    // A row tall, as the slots' items are, so a bar of keys alone is as tall as the top level's.
    Layout.minimumHeight: Metrics.row
    spacing: Config.theme.padding

    Repeater {
      model: header.menu.bar.actions.length

      MenuRow {
        required property int index
        item: header.menu.bar.actions[index]?.item ?? ({})
        menu: header.menu
        level: header.menu.bar.actions[index]?.model ?? header.menu.body
        hugs: true
        compact: header.compact
        Layout.fillWidth: true
        Layout.maximumWidth: implicitWidth
        chars: MenuKeys.label(item.key ?? "", item.paired ?? false).length
      }
    }

    KeyLegend {
      id: legend
      visible: header.menu.bar.legend.length > 0
      keys: header.menu.bar.legend
      onPicked: key => header.picked(key)
    }
  }

  // The actions with every label, never drawn, so whether they fit never depends on how they are drawn.
  Item {
    id: labelled
    visible: false

    Repeater {
      model: header.menu.bar.actions.length

      MenuRow {
        required property int index
        item: header.menu.bar.actions[index]?.item ?? ({})
        menu: header.menu
        level: header.menu.bar.actions[index]?.model ?? header.menu.body
        hugs: true
        chars: MenuKeys.label(item.key ?? "", item.paired ?? false).length
      }
    }
  }

  // The legend at its widest, never drawn: an Item hides it, as a hidden layout never sizes itself.
  Item {
    visible: false

    KeyLegend {
      id: widestLegend
      keys: header.menu.bar.widestLegend
    }
  }

  HeaderSlot {
    id: leftSlot
    menu: header.menu
    menuBar: true
    centred: header.centred
    sideMinimum: header.centred ? header.sideMinimum : contentMinimum
    items: header.menu.bar.slots.left
  }

  HeaderSlot {
    id: centreSlot
    menu: header.menu
    menuBar: true
    alignment: Qt.AlignHCenter
    items: header.menu.bar.slots.center
  }

  HeaderSlot {
    id: rightSlot
    menu: header.menu
    menuBar: true
    centred: header.centred
    sideMinimum: header.centred ? header.sideMinimum : contentMinimum
    alignment: Qt.AlignRight
    items: header.menu.bar.slots.right
  }
}
