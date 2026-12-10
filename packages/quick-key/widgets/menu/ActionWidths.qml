pragma ComponentBehavior: Bound

import QtQuick
import qs.ui
import "fit.js" as Fit

// Never drawn, so whether they fit never depends on how they are drawn: each action once per detail it may show (Fit.details), labelled and folded.
Item {
  id: widths

  required property MenuModel menu
  // A bar's actions, each { item, model } (BarModel.actions).
  property var actions: []
  // By index, each action's widest labelled and folded; a Repeater is a child too.
  readonly property var labelled: of(false)
  readonly property var folded: of(true)
  // By index, whether each has a glyph to fold to.
  readonly property var glyphs: Array.from(children).reduce((all, held) => held.glyph === undefined ? all : Object.assign(all, { [held.index]: held.glyph }), [])

  function of(compact) {
    return Array.from(children).reduce((all, held) => held.widest === undefined ? all : Object.assign(all, { [held.index]: held.widest(compact) }), []);
  }

  visible: false

  Repeater {
    model: widths.actions.length

    Item {
      id: held
      required property int index
      readonly property var action: widths.actions[index] ?? ({})
      readonly property var item: action.item ?? ({})
      readonly property var choosing: action.model?.actionOf(item.entry ?? {}) ?? null
      readonly property var details: Fit.details(item.detail ?? "", choosing?.choices ? choosing.choices() : [], choosing?.multiple ? Words.shownOf : null)
      readonly property bool glyph: Array.from(children).some(row => row.folds === true)

      function widest(compact) {
        return Array.from(children).reduce((wide, row) => row.compact === compact ? Math.max(wide, row.heldWidth) : wide, 0);
      }

      Repeater {
        model: 2 * held.details.length

        MenuRow {
          required property int index
          readonly property int which: index % held.details.length
          item: which === 0 ? held.item : Object.assign({}, held.item, { detail: held.details[which] })
          menu: widths.menu
          level: held.action.model ?? widths.menu.body
          hugs: true
          compact: index >= held.details.length
          holds: true
          chars: MenuKeys.label(item.key ?? "", item.paired ?? false).length
        }
      }
    }
  }
}
