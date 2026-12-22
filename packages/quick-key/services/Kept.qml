pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Choices kept by key while you are logged in (keep awake, a draft, a list's order), over a reload or a restart (a deploy).
// A binding reads one through a KeptValue, which wakes only when its own key changes.
Singleton {
  signal changed(string key)

  function value(key) {
    return internal.values[key];
  }

  function set(key, value) {
    if (internal.values[key] === value) return;
    internal.values[key] = value;
    changed(key);
    if (write.running) internal.dirty = true;
    else internal.save();
  }

  // Written at once, then at most twice a second: a choice survives a restart, and typing costs a write per half second.
  Timer {
    id: write
    interval: 500
    onTriggered: if (internal.dirty) internal.save()
  }

  // So a value is never set over one still loading.
  Component.onCompleted: {
    try {
      const values = JSON.parse(file.text() || "{}");
      if (!values || typeof values !== "object" || Array.isArray(values)) throw new Error("not an object");
      internal.values = values;
    } catch (error) {
      console.warn("kept:", file.path + ":", error.message + ", so nothing kept is restored");
      internal.values = {};
    }
  }

  // A new session starts the runtime dir empty; by shell, so a preview or a test never writes the running one's.
  FileView {
    id: file
    path: `${Quickshell.env("XDG_RUNTIME_DIR")}/quick-key/${Quickshell.shellId}.json`
    blockLoading: true
    printErrors: false
  }

  QtObject {
    id: internal
    property var values: ({})
    property bool dirty: false

    function save() {
      dirty = false;
      file.setText(JSON.stringify(values));
      write.start();
    }
  }
}
