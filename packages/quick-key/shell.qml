import QtQuick
import Quickshell
import qs
import qs.services
import qs.ui
import qs.widgets
import qs.widgets.menu

ShellRoot {
  // Singletons are made on first use, so these start here: Config before any surface needs it, Tray before apps register,
  // Power with UPower's answer before the menu first opens, Calendar to remind with the menu closed, the plugins,
  // and CornerPills before a reload tears a plugin's pill down, which would otherwise make it in no generation.
  Component.onCompleted: {
    Config.theme;
    Tray.items;
    Power.present;
    Calendar.enabled;
    Validation.problems;
    Plugins.get;
    CornerPills.order;
  }

  Menu {}

  Osd {}

  KeepAwakeInhibitor {}
}
