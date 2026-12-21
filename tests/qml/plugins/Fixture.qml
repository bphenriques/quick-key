import QtQuick
import Quickshell
import qs
import qs.services
import qs.ui
import qs.widgets.menu
import "ui/places.js" as Places

// The plugin suites' menu, body and helpers; qs.ui is imported for the shipped plugins.
ShellRoot {
  id: root

  property alias menu: menu
  property alias bodyView: bodyView

  // As the Stack places open choices on a screen `screen` wide: x past the centred island they act on, -1 stacking right above it.
  function besideX(screen) {
    const anchor = menu.actedOn ? menu.modelOf(menu.actedOn).width : 0;
    return anchor ? Places.beside(Math.round((screen - anchor) / 2) + anchor, menu.choices.width, screen, Config.theme.edgeMargin, Config.theme.islandGap) : -1;
  }

  function tasks(...args) {
    Quickshell.execDetached(["sh", Quickshell.env("XDG_CONFIG_HOME") + "/quick-key/tasks.sh", ...args]);
  }

  // Its `set` is `true`, so a write is the level asked for.
  MenuModel {
    id: menu
  }

  // The body as the menu draws it, so a case reads its height.
  FloatingWindow {
    implicitWidth: 600
    implicitHeight: 400

    MenuBody {
      id: bodyView
      width: 600
      menu: menu
      level: menu.body
    }
  }
}
