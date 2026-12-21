pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import "trigger.js" as Trigger

// A compositor binding's calls over the shell's own socket (docs/src/getting-started.md), without the start-up `qs ipc` costs.
Scope {
  id: root

  // Each call by name, given the rest of the line.
  required property var targets
  // One per Wayland display, as foot's server does, so a nested session's shell never answers the outer one.
  readonly property string runtimeDir: Quickshell.env("XDG_RUNTIME_DIR") || ""
  readonly property string path: runtimeDir ? runtimeDir + "/quick-key-" + (Quickshell.env("WAYLAND_DISPLAY") || "wayland-0") + ".sock" : ""

  Component.onCompleted: if (!runtimeDir) console.warn("socket: XDG_RUNTIME_DIR is unset, so there is no socket; only qs ipc answers");

  // Kept over a reload, which hands the socket on; a new process checks first.
  PersistentProperties {
    id: owned
    reloadableId: "socketTrigger"
    property bool listening: false
  }

  // A live instance on this display keeps the path; a socket a crash left is taken over.
  FileView {
    path: owned.listening ? "" : root.path
    printErrors: false
    onLoaded: probe.connected = true
    onLoadFailed: error => {
      if (error === FileViewError.FileNotFound) owned.listening = true;
      else probe.connected = true;
    }
  }

  Socket {
    id: probe
    path: root.path
    onConnectedChanged: if (connected) {
      console.warn("socket:", root.path, "has a quick-key listening already; this one answers only qs ipc");
      connected = false;
    }
    onError: owned.listening = true
  }

  SocketServer {
    active: owned.listening
    path: root.path
    handler: Socket {
      id: client
      parser: SplitParser {
        onRead: line => {
          client.write(Trigger.answer(line, root.targets) + "\n");
          // After the answer: the client reads to its end, and no peer-closed error is logged.
          client.connected = false;
        }
      }
    }
  }
}
