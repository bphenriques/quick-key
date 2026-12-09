pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "resources.js" as Lib

// The load and the memory in use, from /proc, which has no events: read at start and on refresh(), as the menu opens.
Singleton {
  readonly property var load: internal.load
  // In KiB; total 0 before it is read.
  readonly property var memory: internal.memory

  function refresh() {
    loadavg.reload();
    meminfo.reload();
  }

  QtObject {
    id: internal
    property var load: ({})
    property var memory: ({ used: 0, total: 0 })
  }

  FileView {
    id: loadavg
    path: "/proc/loadavg"
    printErrors: false
    onLoaded: internal.load = Lib.load(text())
  }

  FileView {
    id: meminfo
    path: "/proc/meminfo"
    printErrors: false
    onLoaded: internal.memory = Lib.memory(text())
  }
}
