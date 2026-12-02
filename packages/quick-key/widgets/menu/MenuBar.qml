pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs
import qs.ui

// The bar of the island with the cursor: its actions and legend, then its level's slots like waybar's modules-left, -center and -right; as in waybar, nothing grows the menu.
RowLayout {
  id: bar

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
    onTriggered: if (bar.overflows) console.warn("menu: the bar needs " + Math.ceil(bar.needed) + " px, more than its " + Math.floor(bar.width)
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
    visible: bar.menu.bar.actions.length > 0 || bar.menu.bar.legend.length > 0
    // Shrinks, never grows: past their glyphs alone, its rows' text gives way, as the slots' does.
    Layout.fillWidth: true
    Layout.maximumWidth: implicitWidth
    // A row tall, as the slots' items are, so a bar of keys alone is as tall as the top level's.
    Layout.minimumHeight: Metrics.row
    spacing: Config.theme.padding

    Repeater {
      model: bar.menu.bar.actions.length

      MenuRow {
        required property int index
        item: bar.menu.bar.actions[index]?.item ?? ({})
        menu: bar.menu
        level: bar.menu.bar.actions[index]?.model ?? bar.menu.body
        hugs: true
        compact: bar.compact
        Layout.fillWidth: true
        Layout.maximumWidth: implicitWidth
        chars: MenuKeys.label(item.key ?? "", item.paired ?? false).length
      }
    }

    KeyLegend {
      id: legend
      visible: bar.menu.bar.legend.length > 0
      keys: bar.menu.bar.legend
      onPicked: key => bar.picked(key)
    }
  }

  // The actions with every label, never drawn, so whether they fit never depends on how they are drawn.
  Item {
    id: labelled
    visible: false

    Repeater {
      model: bar.menu.bar.actions.length

      MenuRow {
        required property int index
        item: bar.menu.bar.actions[index]?.item ?? ({})
        menu: bar.menu
        level: bar.menu.bar.actions[index]?.model ?? bar.menu.body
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
      keys: bar.menu.bar.widestLegend
    }
  }

  BarSlot {
    id: leftSlot
    menu: bar.menu
    menuBar: true
    centred: bar.centred
    sideMinimum: bar.centred ? bar.sideMinimum : contentMinimum
    items: bar.menu.bar.slots.left
  }

  BarSlot {
    id: centreSlot
    menu: bar.menu
    menuBar: true
    alignment: Qt.AlignHCenter
    items: bar.menu.bar.slots.center
  }

  BarSlot {
    id: rightSlot
    menu: bar.menu
    menuBar: true
    centred: bar.centred
    sideMinimum: bar.centred ? bar.sideMinimum : contentMinimum
    alignment: Qt.AlignRight
    items: bar.menu.bar.slots.right
  }
}
