pragma Singleton

import QtQuick
import Quickshell
import qs

// Short labels from Config.keyboardLayout.labels.
Singleton {
  readonly property var names: Compositor.layouts
  readonly property int index: Compositor.layoutIndex
  readonly property string name: names[index] ?? ""
  readonly property string label: names.length ? Config.keyboardLayout.labels[index] ?? name.slice(0, 2).toUpperCase() : ""

  function set(layout) {
    if (names.includes(layout)) Compositor.switchLayout(names.indexOf(layout));
  }
}
