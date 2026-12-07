pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// widgets/KeepAwakeInhibitor holds the inhibitor; on until switched off, over a reload or restart (Kept).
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

  // For a script that cannot know what it was (an idle warning's "Keep awake").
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
