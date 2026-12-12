import QtQuick
import QtQuick.Layouts
import qs
import qs.services
import qs.ui
import qs.builtins
import "fit.js" as Fit

// Given both icon and status, the icon shows, the status lending tone, spinner, tip and its value as Fit.keepsValue says.
ListItem {
  id: root

  required property MenuModel menu
  property var item: ({})
  // Where the cursor may stand on it; a panel's strip of statuses is not.
  property bool menuBar: false
  readonly property var plugin: item.entry ? null : Plugins.get(item.status)
  // A plugin that draws its status itself (Plugin.barView), its status kept for the tip.
  readonly property var drawn: item.status && Plugins.get(item.status)?.barView ? Plugins.get(item.status) : null
  readonly property bool runs: menu.runs(item)
  readonly property bool clicks: runs && item.enabled !== false
  // Its values' whole widths, and what a crowded bar leaves each (StatusLine).
  readonly property var values: status.visible ? status.values : []
  property real keeps: 0

  // Its text gives way before its neighbours.
  Layout.fillWidth: true
  Layout.maximumWidth: implicitWidth
  visible: Statuses.shown(item)
  // A spacer is its padding alone.
  horizontalPadding: item.spacer ? item.spacer / 2 : Metrics.itemPaddingX
  // A status that only shows still takes a middle click where it names a toggle.
  enabled: item.enabled !== false && (runs || !!menu.toggleOf(item))
  dimsWhenDisabled: runs
  current: menuBar && menu.bar.isCurrent(item.uid)
  cut: !!item.status && status.cut
  // A plugin's tooltip, else names an icon alone or a glyph-only status, and shows a cut value whole.
  tip: status.tooltip ? status.tooltip
    : status.glyphOnly ? status.named
    : cut ? status.whole
    : item.status && item.icon ? item.desc ?? ""
    : item.status ? (status.text === "" && status.detail === "" ? plugin?.title ?? item.desc ?? "" : "")
    : !item.named && (!!item.image || !!item.icon) ? item.desc : ""
  onActivated: if (clicks) menuBar ? menu.clickBar(root.item) : menu.activate(root.item, root.item.key, menu.body)
  onSecondaryActivated: menu.openMenu(root.item)
  onMiddleActivated: menu.middleClick(root.item, menu.body)
  onScrolled: up => menu.act(root.item, up, menu.body)

  Loader {
    active: root.drawn !== null
    visible: active
    source: active ? Qt.resolvedUrl(root.drawn.folder + root.drawn.barView) : ""
    onLoaded: item.plugin = root.drawn
  }

  MenuStatus {
    id: status
    visible: !!root.item.status && !root.drawn
    item: root.item
    quiet: true
    inBar: true
    keeps: root.keeps
    // Kept while it warns or counts what is hidden (Fit.keepsValue), so colour is not all that says so.
    glyphOnly: (!!root.item.icon && !shape.brief || iconAlone) && !Fit.keepsValue(barTone, root.item.hides)
    busy: glyphOnly && statusBusy
  }

  Icon {
    visible: !root.item.status && (!!root.item.image || !!root.item.icon)
    source: root.item.image ?? ""
    glyph: root.item.icon ?? ""
    tone: root.item.active ? "primary" : root.item.image ? "normal" : "dim"
    recolour: root.item.image ? Config.theme.appIcons : "colour"
    square: false
    // An image fills its square, where a glyph does not.
    size: root.item.image ? Metrics.line : Config.theme.iconSize
  }

  // An app's name (its menu's bar), an app without an icon, or how many more there are.
  Label {
    visible: !root.item.status && !root.item.spacer && (root.item.named || !root.item.image && !root.item.icon)
    tone: "dim"
    text: root.item.desc ?? ""
  }
}
