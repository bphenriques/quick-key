import QtQuick
import QtQuick.Layouts
import qs.ui

ListItem {
  id: row

  required property MenuModel menu
  // A click gives it the keys and acts on it.
  required property LevelModel level
  property var item: ({})
  property int chars: 1
  // Against the right edge (the last column of a level): nothing to pack.
  property bool hugs: false
  // Its key and glyph alone, label and value as its tip; without a glyph, its label stays, and its value while it warns.
  property bool compact: false
  // A bar's action: its widest yet for its key on its level, so a value that changes width (running...) never moves what follows.
  property bool holds: false
  property real widest: 0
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
  current: !!row.item.current
  onActivated: menu.click(row.item, row.level)
  onSecondaryActivated: menu.secondaryClick(row.item, row.level)
  onMiddleActivated: menu.middleClick(row.item, row.level)
  onScrolled: up => menu.act(row.item, up, row.level)

  KeyHint {
    key: row.item.key ?? ""
    paired: row.item.paired ?? false
    tone: row.item.yielded ? "dim" : "primary"
    chars: MenuKeys.gutter(row.chars)
  }

  MenuStatus {
    id: status
    Layout.fillWidth: true
    item: row.item
    labelShown: !row.compact || glyph === "" && image === ""
    glyphOnly: !labelShown && ownValueTone !== "warning" && ownValueTone !== "alert"
    packed: inLevel && !row.hugs
    // As a bar item's glyph does; a label shown says it in its value.
    busy: (row.item.busy ?? false) || glyphOnly && statusBusy
  }

  Tip {
    parent: row
    hovered: row.hovered
    text: status.labelShown ? "" : [row.item.desc ?? ""].concat(row.item.status ? [status.value.text, status.value.detail] : [row.item.detail]).filter(part => part).join(", ")
  }
}
