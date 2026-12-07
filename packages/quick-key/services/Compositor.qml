pragma Singleton

import QtQuick
import Quickshell
import qs.services.compositor

// What the core asks of the compositor (docs/src/compositor.md), from one backend with the same few members: niri's, else Wayland's screens and no layouts.
Singleton {
  id: root

  readonly property string backend: internal.picked.name
  readonly property var impl: internal.picked.impl()

  // Each output twice, by connector name and by make, model and serial: those connected, and those on. Read at start and on refresh().
  readonly property var connected: internal.connected
  readonly property var enabled: internal.enabled
  // The outputs have been read once: before, none reads as none on.
  readonly property bool read: internal.read
  readonly property var layouts: impl.layouts
  readonly property int layoutIndex: impl.layoutIndex
  // The output keys and pop-ups go to, by connector name; "" when unknown, the first screen taking them.
  readonly property string focusedOutput: impl.focusedOutput

  function refresh() {
    impl.outputs((connected, enabled) => {
      internal.connected = connected;
      internal.enabled = enabled;
      internal.read = true;
    });
  }

  Component.onCompleted: refresh()

  function nextLayout() {
    impl.switchLayout();
  }

  // A screen turned on or off: the outputs read again, as no event says which.
  Connections {
    target: root.impl

    function onOutputsMoved() {
      root.refresh();
    }
  }

  QtObject {
    id: internal
    // The backends by the variable their compositor sets, the first set picked, else Wayland's; `impl` a function, so only the one picked is made.
    readonly property var backends: [
      { name: "niri", env: "NIRI_SOCKET", impl: () => Niri }
    ]
    readonly property var picked: backends.find(backend => Quickshell.env(backend.env)) ?? { name: "", impl: () => Wayland }
    property var connected: []
    property var enabled: []
    property bool read: false
  }
}
