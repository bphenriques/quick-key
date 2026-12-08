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
  // Sides as wide when a centre needs centring and both fit; crowded, each side keeps what it needs, so the text that can give most gives.
  readonly property bool centred: centreSlot.visible && 2 * Math.max(leftSlot.wanted, rightSlot.wanted) + centreSlot.wanted + 2 * spacing <= room
  readonly property real sideMinimum: Math.max(leftSlot.contentMinimum, rightSlot.contentMinimum)
  // With less than every label needs, the actions show their glyphs alone, wherever the cursor is.
  readonly property var slotWidths: [leftSlot, centreSlot, rightSlot].filter(slot => slot.visible).map(slot => slot.wanted)
  // By index, as the copies never drawn lay each out with every detail it may show; a Repeater is a child too.
  readonly property var heldWidths: Array.from(labelled.children).reduce((all, held) => held.widest === undefined ? all : Object.assign(all, { [held.index]: held.widest }), [])
  // Folded, as wide as each draws a value kept beside its glyph (Fit.keepsValue).
  readonly property var foldedWidths: Array.from(labelled.children).reduce((all, held) => held.folded === undefined ? all : Object.assign(all, { [held.index]: held.folded }), [])
  readonly property var legendWidths: Array.from(legends.children).filter(legend => legend.keys !== undefined).map(legend => legend.implicitWidth)
  readonly property bool crowded: Fit.glyphsAlone({ room, actions: heldWidths, gap: actions.spacing, legends: legendWidths, slots: slotWidths, slotGap: spacing })
  // Folded once on a visit, folded until its level, room or opening changes, so its list shrinking or growing never folds or unfolds them.
  property bool folded: false
  readonly property bool compact: folded || crowded
  readonly property var visit: [menu.focused.level, room]
  onCrowdedChanged: if (crowded) folded = true
  // Later, as the new level's widths lay out after it arrives.
  onVisitChanged: Qt.callLater(refold)

  function refold() {
    folded = crowded;
  }

  Connections {
    target: bar.menu
    function onOpened() {
      Qt.callLater(bar.refold);
    }
  }
  // Every text shortened: past it the bar overflows, which only a wider menu or fewer items mends, so the log says so.
  // The widest legend the cursor may add counts, as a legend never shortens.
  readonly property real needed: [leftSlot, centreSlot, rightSlot].reduce((sum, slot) => sum + (slot.visible ? slot.Layout.minimumWidth + spacing : 0), actions.visible ? legendRoom : -spacing)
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

  // Short values last: the slots' values share the room past the actions (the widest legend at least, as `needed` counts), the gaps and their items' rest.
  readonly property var values: [leftSlot, centreSlot, rightSlot].reduce((all, slot) => slot.visible ? all.concat(slot.values) : all, [])
  readonly property real keeps: Fit.waterline(values, values.reduce((sum, width) => sum + width, room - slotWidths.reduce((sum, width) => sum + width + spacing, 0)
    - (actions.visible ? Math.max(actions.implicitWidth, legendRoom) : -spacing)))

  // With `menu.splitBar`, each island draws its part apart.
  readonly property var parts: [actions, leftSlot.content, centreSlot.content, rightSlot.content]

  signal picked(var key)

  // Wider apart by the padding each island adds on either side.
  spacing: Config.theme.spacing + (Config.menu.splitBar ? 2 * Config.theme.padding : 0)

  // As their rows draw them, keeping icon, state and value; filtering, the filter's keys alone.
  RowLayout {
    id: actions
    visible: bar.menu.bar.actions.length > 0 || bar.menu.bar.legend.length > 0
    // Past glyphs alone, its rows' text gives way, as the slots' does.
    Layout.fillWidth: true
    Layout.maximumWidth: implicitWidth
    // So a bar of keys alone is as tall as the top level's.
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
        holds: true
        readonly property real kept: compact ? Math.max(heldWidth, bar.foldedWidths[index] ?? 0) : bar.heldWidths[index] ?? heldWidth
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
      id: legend
      visible: bar.menu.bar.legend.length > 0
      keys: bar.menu.bar.legend
      onPicked: key => bar.picked(key)
    }
  }

  // Never drawn, so whether they fit never depends on how they are drawn: each action once per detail it may show (Fit.details), labelled and folded.
  Item {
    id: labelled
    visible: false

    Repeater {
      model: bar.menu.bar.actions.length

      Item {
        id: held
        required property int index
        readonly property var action: bar.menu.bar.actions[index] ?? ({})
        readonly property var item: action.item ?? ({})
        readonly property var choosing: action.model?.actionOf(item.entry ?? {}) ?? null
        readonly property var details: Fit.details(item.detail ?? "", choosing?.choices ? choosing.choices() : [], choosing?.multiple ? Words.shownOf : null)
        readonly property real widest: Array.from(children).reduce((wide, row) => row.compact === false ? Math.max(wide, row.heldWidth) : wide, 0)
        readonly property real folded: Array.from(children).reduce((wide, row) => row.compact === true ? Math.max(wide, row.heldWidth) : wide, 0)

        Repeater {
          model: 2 * held.details.length

          MenuRow {
            required property int index
            readonly property int which: index % held.details.length
            item: which === 0 ? held.item : Object.assign({}, held.item, { detail: held.details[which] })
            menu: bar.menu
            level: held.action.model ?? bar.menu.body
            hugs: true
            compact: index >= held.details.length
            holds: true
            chars: MenuKeys.label(item.key ?? "", item.paired ?? false).length
          }
        }
      }
    }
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
    menu: bar.menu
    menuBar: true
    keeps: bar.keeps
    centred: bar.centred
    sideMinimum: bar.centred ? bar.sideMinimum : contentMinimum
    items: bar.menu.bar.slots.left
  }

  BarSlot {
    id: centreSlot
    menu: bar.menu
    menuBar: true
    keeps: bar.keeps
    alignment: Qt.AlignHCenter
    items: bar.menu.bar.slots.center
  }

  BarSlot {
    id: rightSlot
    menu: bar.menu
    menuBar: true
    keeps: bar.keeps
    centred: bar.centred
    sideMinimum: bar.centred ? bar.sideMinimum : contentMinimum
    alignment: Qt.AlignRight
    items: bar.menu.bar.slots.right
  }
}
