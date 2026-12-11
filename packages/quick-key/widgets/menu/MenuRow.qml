pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.ui
import "fit.js" as Fit

ListItem {
  id: row

  required property MenuModel menu
  // A click gives it the keys and acts on it.
  required property LevelModel level
  property var item: ({})
  property int chars: 1
  // Against the right edge (the last column of a level): nothing to pack.
  property bool hugs: false
  // Its key and glyph alone, label and value as its tip; without a glyph, its label stays, and its value as Fit.keepsValue says.
  property bool compact: false
  // A bar's action: its widest yet for its key on its level, so a value that changes width (running...) never moves what follows.
  property bool holds: false
  property real widest: 0
  // Its key reaches nothing now (LevelModel.yielded): dimmed, it takes no click.
  property bool yielded: false
  // A bar's action: its values' whole widths and what a crowded bar leaves each, its label held (StatusLine).
  property bool inBar: false
  readonly property var values: status.visible ? status.values : []
  property alias keeps: status.keeps
  // A glyph to fold to (Fit.glyphsAlone).
  readonly property bool folds: status.glyph !== "" || status.image !== ""
  readonly property real heldWidth: holds ? Math.max(implicitWidth, widest) : implicitWidth
  readonly property string heldKey: row.item.key ?? ""
  readonly property var heldLevel: row.level?.level ?? null

  function release() {
    widest = 0;
  }

  onImplicitWidthChanged: widest = Math.max(widest, implicitWidth)
  onHeldKeyChanged: release()
  onLevelChanged: release()
  onHeldLevelChanged: release()
  onCompactChanged: release()

  enabled: row.item.enabled !== false
  dim: row.yielded
  current: !!row.item.current
  cut: status.cut
  tip: status.tooltip || (!status.labelShown ? status.named : status.cut ? status.whole : "")
  onHoveredChanged: if (hovered) menu.hover(row.item, row.level)
  onActivated: menu.click(row.item, row.level)
  onSecondaryActivated: menu.secondaryClick(row.item, row.level)
  onMiddleActivated: menu.middleClick(row.item, row.level)
  onScrolled: up => menu.act(row.item, up, row.level)

  KeyHint {
    key: row.item.key ?? ""
    paired: row.item.paired ?? false
    dim: row.dim
    chars: MenuKeys.gutter(row.chars)
  }

  MenuStatus {
    id: status
    Layout.fillWidth: true
    item: row.item
    labelShown: !row.compact || !row.folds
    glyphOnly: !labelShown && !Fit.keepsValue(ownValueTone, row.item.hides)
    packed: inLevel && !row.hugs
    inBar: row.inBar
    holdsLabel: row.inBar
    // As a bar item's glyph does; a label shown says it in its value.
    busy: (row.item.busy ?? false) || glyphOnly && statusBusy
  }
}
