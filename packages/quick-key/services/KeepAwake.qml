pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Whether the screen is kept awake (widgets/KeepAwakeInhibitor holds Wayland's idle inhibitor while it is); on until switched off, a reload or restart included (Kept).
Singleton {
  id: root

  readonly property bool enabled: kept.value ?? false

  KeptValue {
    id: kept
    key: "keepAwake"
  }

  function toggle() {
    Kept.set("keepAwake", !enabled);
  }

  // On whatever it was, for a script that cannot know (an idle warning's "Keep awake").
  function enable() {
    Kept.set("keepAwake", true);
  }

  // Whether the screen is kept awake.
  IpcHandler {
    target: "keepAwake"

    // Switches keeping awake on or off.
    function toggle(): void {
      root.toggle();
    }

    // Switches it on, whatever it was.
    function enable(): void {
      root.enable();
    }
  }
}
