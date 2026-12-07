pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Wayland

// The backend without a compositor of its own: Wayland's screens, each on, no layouts, the active window's output as the focused one.
Singleton {
  id: root

  signal outputsMoved

  readonly property var layouts: []
  readonly property int layoutIndex: 0
  readonly property string focusedOutput: ToplevelManager.activeToplevel?.screens[0]?.name ?? ""

  function outputs(then) {
    const names = Quickshell.screens.map(screen => screen.name);
    then(names, names);
  }

  function switchLayout() {
  }

  Connections {
    target: Quickshell

    function onScreensChanged() {
      root.outputsMoved();
    }
  }
}
