pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs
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
  // A plugin's draft row with the caret (LevelModel.editing): a prompt in place of its label.
  readonly property bool editing: !!row.item.draft && !row.item.busy

  function release() {
    widest = 0;
  }

  onImplicitWidthChanged: widest = Math.max(widest, implicitWidth)
  onHeldKeyChanged: release()
  onLevelChanged: release()
  onHeldLevelChanged: release()
  onCompactChanged: release()

  enabled: row.item.enabled !== false
  // As tall as any row: the prompt is a little taller than a label.
  verticalPadding: editing ? (Metrics.row - Metrics.prompt) / 2 : Metrics.itemPaddingY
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
    visible: !row.editing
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

  // Its plugin's draft, typed as the input is: RET sends and stays, C-S-RET sends and closes, ESC clears, then leaves the row.
  Loader {
    active: row.editing
    visible: active
    focus: active
    Layout.fillWidth: true

    sourceComponent: Prompt {
      id: prompt
      // Given back by its plugin (a failed add), selected, so RET retries it and typing replaces it.
      readonly property string given: row.item.desc ?? ""
      onGivenChanged: if (given !== text) set(given, true)
      Component.onCompleted: set(given, row.item.selected)
      onTextChanged: row.item.edit(text)
      slot: Config.theme.iconSize
      centred: true
      placeholder: row.item.detail ?? ""
      keys: text !== "" ? [{ key: "Escape", what: Words.clear, clickable: true }] : []
      onPicked: stepBack()
      onBack: row.item.edit(null)
      // A row has no input to go to.
      onKeyPressed: event => event.accepted = ["Tab", "Backtab"].includes(MenuKeys.name(event))
      onSent: background => {
        const sent = text;
        clear();
        if (row.item.submit(sent) === false) set(sent);
        else if (background) row.menu.hide();
      }
    }
  }

  // Its glyphs as typed (a leading ! for high), where a task's sit.
  Repeater {
    model: row.editing ? Array.from(row.item.glyphs ?? []).length : 0

    Icon {
      required property int index
      size: Metrics.line
      tone: "dim"
      glyph: row.item.glyphs[index] ?? ""
    }
  }

  // Its list's, as a task's sits, so the glyphs stand in their column.
  Swatch {
    visible: row.editing && (row.item.swatch ?? "") !== ""
    size: Metrics.cell
    fill: row.item.swatch || "transparent"
  }
}
