pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs
import qs.ui
import "fit.js" as Fit

// Actions and legend, then slots like waybar's modules-left, -center and -right; as in waybar, nothing grows the menu.
RowLayout {
  id: bar

  required property MenuModel menu
  // The Stack's room past its padding: deciding from its laid-out width, which follows what it decides, loops.
  required property real room
  // The centre holds the middle: each side, the actions on the left's, shortens and folds within its half; pushed once a side's least outgrows it, for the visit.
  readonly property real half: (room - centreSlot.wanted) / 2 - spacing
  readonly property real leftWanted: (actions.visible ? actionsWanted + spacing : 0) + leftSlot.wanted
  readonly property bool halvesFit: Math.max(leftSlot.contentMinimum + (actions.visible ? legendRoom + headRoom + spacing : 0), rightSlot.contentMinimum) <= half
  // Pushed by hand: a side's least follows what its half leaves its text, so a binding would loop.
  readonly property bool centred: centreSlot.visible && !menu.focused.barOnly && !pushed
  property bool pushed: false
  onHalvesFitChanged: if (!halvesFit) pushed = true
  readonly property var slotWidths: [leftSlot, centreSlot, rightSlot].filter(slot => slot.visible).map(slot => slot.wanted)
  readonly property alias labelledWidths: measured.labelled
  readonly property var legendWidths: Array.from(legends.children).filter(legend => legend.keys !== undefined).map(legend => legend.implicitWidth)
  // With less than every label needs, the actions show their glyphs alone, wherever the cursor is.
  readonly property bool crowded: Fit.glyphsAlone({ room: centred ? half : room, head: headRoom, actions: labelledWidths, glyphs: measured.glyphs, gap: actions.spacing, legends: legendWidths,
    slots: centred ? [leftSlot.wanted] : slotWidths, slotGap: spacing })
  // What it takes whole, as its level folds it; a level of a bar alone is as wide (BarModel.fit).
  readonly property real wanted: Fit.wants({ head: headRoom, actions: menu.focused.fold === "icons" ? measured.folded : labelledWidths, gap: actions.spacing, legends: legendWidths, slots: slotWidths, slotGap: spacing })
  // The name of a level of a bar alone, which never folds or shortens; from its parts, each rounded up as a layout does, which waits for its next layout.
  readonly property real headRoom: !menu.bar.head ? 0 : 2 * Metrics.itemPaddingX + actions.spacing + Math.ceil(headName.implicitWidth)
    + (headIcon.glyph !== "" ? Math.ceil(headIcon.implicitWidth) + Config.theme.spacing : 0) + (valueHeld > 0 ? valueHeld + Config.theme.spacing : 0)
  // Its value as wide as its widest on the level, so the next wallpaper's name never moves what follows or the bar's width.
  readonly property real valueHeld: Math.ceil(Math.max(headValue.text !== "" ? headValue.implicitWidth : 0, valueWidest))
  property real valueWidest: 0
  readonly property var headLevel: menu.bar.head ? menu.focused.level : null
  onHeadLevelChanged: valueWidest = 0
  // As each width it reads settles, each held for the visit, so the level arrives at its width and keeps it.
  readonly property var fitting: menu.focused.barOnly ? { level: menu.focused.level, wanted } : null
  onFittingChanged: if (fitting) menu.bar.fit(fitting.level, fitting.wanted)
  // Folded once on a visit, folded until its level, room or opening changes, so its list shrinking or growing never folds or unfolds them.
  readonly property bool compact: menu.bar.folded || crowded
  readonly property var visit: [menu.focused.level, room]
  onCrowdedChanged: if (crowded) menu.bar.crowd(true)
  // Later, as the new level's widths lay out after it arrives.
  onVisitChanged: Qt.callLater(refold)

  function refold() {
    menu.bar.crowd(crowded);
    pushed = !halvesFit;
  }

  Connections {
    target: bar.menu
    function onOpened() {
      Qt.callLater(bar.refold);
    }
  }
  // Once a frame has drawn its level, its widths laid out: from then on a bar alone only grows (BarModel.fit).
  Connections {
    target: bar.Window.window
    enabled: bar.fitting !== null && bar.menu.bar.settled !== bar.fitting.level
    function onFrameSwapped() {
      bar.menu.bar.settle(bar.fitting.level);
    }
  }
  // Every text shortened: past it the bar overflows, which only a wider menu or fewer items mends, so the log says so.
  // The widest legend the cursor may add counts, as a legend never shortens.
  readonly property real needed: [leftSlot, centreSlot, rightSlot].reduce((sum, slot) => sum + (slot.visible ? slot.Layout.minimumWidth + spacing : 0), actions.visible ? legendRoom + headRoom : -spacing)
  readonly property real legendRoom: {
    const widest = Math.max(0, ...legendWidths);
    return widest > 0 && menu.bar.actions.length > 0 ? widest + actions.spacing : widest;
  }
  readonly property bool overflows: width > 0 && needed > width + 1
  onOverflowsChanged: if (overflows) settle.restart()

  // Until the compositor sizes a new window, its islands take the window's placeholder width.
  Timer {
    id: settle
    interval: 100
    onTriggered: if (bar.overflows) console.warn("menu: the bar needs " + Math.ceil(bar.needed) + " px, more than its " + Math.floor(bar.width)
      + ": widen menu.width or the level's width, or list fewer items")
  }

  // Short values last: the actions' and slots' values share the room past their own widths, the widest legend whether it shows or not, the gaps and the rest.
  readonly property var values: [leftSlot, centreSlot, rightSlot].reduce((all, slot) => slot.visible ? all.concat(slot.values) : all, actionValues)
  // The rows' alone: the legend's visibility follows `keeps`, so reading it would loop.
  readonly property var actionValues: Array.from(actions.children).reduce((all, row) => row.values && row.visible ? all.concat(row.values) : all, [])
  readonly property real keeps: keepsIn(values, slotWidths.reduce((sum, width) => sum + width + spacing, 0) + (actions.visible ? actionsWanted : -spacing), room)
  readonly property real actionsWanted: Fit.wants({ head: headRoom, actions: compact ? measured.folded : labelledWidths, gap: actions.spacing, legends: legendWidths })
  // Centred, each half's values share its own room.
  readonly property real leftKeeps: centred ? keepsIn(actionValues.concat(leftSlot.values), leftWanted, half) : keeps
  readonly property real rightKeeps: centred ? keepsIn(rightSlot.values, rightSlot.wanted, half) : keeps

  function keepsIn(values, wanted, room) {
    return Fit.waterline(values, values.reduce((sum, width) => sum + width, room - wanted));
  }

  // With `menu.splitBar`, each island draws its part apart: the actions, then each slot's runs.
  readonly property var parts: [actions].concat(leftSlot.pills, centreSlot.pills, rightSlot.pills)
  // Its actions and slots' items, for the tests.
  readonly property var rows: [actions, leftSlot.content, centreSlot.content, rightSlot.content]

  signal picked(var key)

  // Pills stand an island gap apart, as the islands do; their padding reaches into the gap.
  spacing: menu.bar.split ? Config.theme.islandGap + 2 * Config.theme.padding : Config.theme.spacing

  // As their rows draw them, keeping icon, state and value, after the name of a level of a bar alone; filtering, the filter's keys alone.
  RowLayout {
    id: actions
    visible: bar.menu.bar.actions.length > 0 || bar.menu.bar.legend.length > 0 || bar.menu.bar.head !== null
    // Past glyphs alone, its rows' text gives way, as the slots' does.
    Layout.fillWidth: true
    Layout.maximumWidth: implicitWidth
    // So a bar of keys alone is as tall as the top level's.
    Layout.minimumHeight: Metrics.row
    spacing: Config.theme.padding

    RowLayout {
      id: head
      readonly property var shows: bar.menu.bar.head ?? ({})
      visible: bar.menu.bar.head !== null
      Layout.leftMargin: Metrics.itemPaddingX
      Layout.rightMargin: Metrics.itemPaddingX
      spacing: Config.theme.spacing

      Icon {
        id: headIcon
        glyph: head.shows.icon ?? ""
        tone: "primary"
        square: false
        size: Config.theme.iconSize
      }

      Label {
        id: headName
        text: head.shows.desc ?? ""
        strong: true
      }

      Label {
        id: headValue
        visible: bar.valueHeld > 0
        Layout.minimumWidth: bar.valueHeld
        onImplicitWidthChanged: if (text !== "") bar.valueWidest = Math.max(bar.valueWidest, implicitWidth)
        tone: "dim"
        text: head.shows.value ?? ""
      }
    }

    Repeater {
      model: bar.menu.bar.actions.length

      MenuRow {
        required property int index
        item: bar.menu.bar.actions[index]?.item ?? ({})
        menu: bar.menu
        level: bar.menu.bar.actions[index]?.model ?? bar.menu.body
        yielded: level.yielded(item)
        hugs: true
        compact: bar.compact
        keeps: bar.leftKeeps
        inBar: true
        // Folded, as wide as it draws a value kept beside its glyph (Fit.keepsValue).
        readonly property real kept: (compact ? measured.folded : bar.labelledWidths)[index] ?? own
        readonly property real own: Math.ceil(implicitWidth)
        Layout.fillWidth: true
        Layout.preferredWidth: own
        Layout.maximumWidth: own
        // Its value right after its label, what it holds past that empty after it, joining the gap to the next.
        readonly property real slack: Math.max(0, kept - own)
        Layout.rightMargin: slack
        chars: MenuKeys.label(item.key ?? "", item.paired ?? false).length
      }
    }

    KeyLegend {
      // Its text cut, a bar holds the widest legend's room, so the cursor coming and going cuts nothing more or less.
      readonly property real held: bar.leftKeeps < Number.POSITIVE_INFINITY ? Math.max(0, ...bar.legendWidths) : 0
      visible: bar.menu.bar.legend.length > 0 || held > 0
      Layout.minimumWidth: held
      keys: bar.menu.bar.legend
      onPicked: key => bar.picked(key)
    }
  }

  ActionWidths {
    id: measured
    menu: bar.menu
    actions: bar.menu.bar.actions
  }

  // Never drawn, each legend the cursor may show: an Item hides them, as a hidden layout never sizes itself.
  Item {
    id: legends
    visible: false

    Repeater {
      model: bar.menu.bar.legends.length

      KeyLegend {
        required property int index
        keys: bar.menu.bar.legends[index] ?? []
      }
    }
  }

  BarSlot {
    id: leftSlot
    // Empty, a side takes no room or gap unless it keeps a centre centred.
    visible: items.length > 0 || centreSlot.visible
    menu: bar.menu
    menuBar: true
    gap: bar.spacing
    keeps: bar.leftKeeps
    items: bar.menu.bar.slots.left
  }

  BarSlot {
    id: centreSlot
    menu: bar.menu
    menuBar: true
    gap: bar.spacing
    keeps: bar.centred ? Number.POSITIVE_INFINITY : bar.keeps
    Layout.minimumWidth: bar.centred ? wanted : contentMinimum
    alignment: Qt.AlignHCenter
    items: bar.menu.bar.slots.center
  }

  BarSlot {
    id: rightSlot
    visible: items.length > 0 || centreSlot.visible
    menu: bar.menu
    menuBar: true
    gap: bar.spacing
    keeps: bar.rightKeeps
    // Centred, as wide as its half, so the left side takes the other.
    Layout.minimumWidth: bar.centred ? bar.half : contentMinimum
    Layout.preferredWidth: bar.centred ? bar.half : wanted
    Layout.maximumWidth: bar.centred ? bar.half : Number.POSITIVE_INFINITY
    alignment: Qt.AlignRight
    items: bar.menu.bar.slots.right
  }
}
