import QtQuick
import QtQuick.Layouts
import qs
import qs.services
import qs.ui
import qs.builtins

// A bar item: an entry as its status or its icon (given both, the icon, the status lending its tone, spinner, tip and its value while it warns), a listed item (a tray app) as its image, or a status or plugin by name.
ListItem {
  id: root

  required property MenuModel menu
  property var item: ({})
  // On the menu's bar, where the cursor may stand on it; a panel's strip of statuses is not.
  property bool menuBar: false
  readonly property var plugin: item.entry ? null : Plugins.get(item.status)
  readonly property bool runs: menu.runs(item)
  readonly property bool clicks: runs && item.enabled !== false

  // Shrinks, never grows: its text gives way before its neighbours.
  Layout.fillWidth: true
  Layout.maximumWidth: implicitWidth
  visible: Statuses.shown(item)
  // A status that only shows still takes a middle click where it names a toggle.
  enabled: item.enabled !== false && (runs || !!menu.toggleOf(item))
  dimsWhenDisabled: runs
  current: menuBar && menu.bar.isCurrent(item.uid)
  onActivated: if (clicks) menuBar ? menu.clickBar(root.item) : menu.activate(root.item, root.item.key, menu.body)
  onSecondaryActivated: menu.openMenu(root.item)
  onMiddleActivated: menu.middleClick(root.item, menu.body)
  onScrolled: up => menu.act(root.item, up, menu.body)

  MenuStatus {
    id: status
    visible: !!root.item.status
    item: root.item
    quiet: true
    // Its value beside it while its tone warns, so colour is not all that says so.
    glyphOnly: !!root.item.icon && !shape.brief && barTone !== "warning" && barTone !== "alert"
    busy: glyphOnly && statusBusy
  }

  Icon {
    visible: !root.item.status && (!!root.item.image || !!root.item.icon)
    source: root.item.image ?? ""
    glyph: root.item.icon ?? ""
    tone: root.item.active ? "primary" : root.item.image ? "normal" : "dim"
    recolour: root.item.image ? Config.theme.appIcons : "colour"
    square: false
    // An image (a tray app's) as tall as the text: it fills its square, where a glyph does not.
    size: root.item.image ? Metrics.line : Config.theme.iconSize
  }

  // An app's name beside its icon (its menu's bar), an app without an icon, or how many more there are.
  Label {
    visible: !root.item.status && (root.item.named || !root.item.image && !root.item.icon)
    tone: "dim"
    text: root.item.desc ?? ""
  }

  // An icon alone is named on hover, a status showing only its glyph too (a plugin by its title), a value cut to fit whole; the row would lay it out, so it sits on the item itself.
  Tip {
    parent: root
    hovered: root.hovered
    text: status.glyphOnly ? [root.item.desc ?? "", status.value.text, status.value.detail].filter(part => part).join(", ")
      : root.item.status && status.cut ? [status.text, status.detail].filter(part => part).join(", ")
      : root.item.status && root.item.icon ? root.item.desc ?? ""
      : root.item.status ? (status.text === "" && status.detail === "" ? root.plugin?.title ?? root.item.desc ?? "" : "")
      : !root.item.named && (!!root.item.image || !!root.item.icon) ? root.item.desc : ""
  }
}
