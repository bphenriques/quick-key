pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import "trigger.js" as Trigger

// The calls a compositor binding makes, over a socket of the shell's own (docs/src/getting-started.md): a line each, `<target> <call> [argument]`, answered as the call returns, without the start-up `qs ipc` costs.
Scope {
  id: root

  // By target, each call by name, given the rest of the line.
  required property var targets
  // One per Wayland display, as foot's server does, so a nested session's shell never answers the outer one.
  readonly property string path: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/quick-key-" + (Quickshell.env("WAYLAND_DISPLAY") || "wayland-0") + ".sock"

  // Kept over a reload, which hands the socket on; a new process checks first.
  PersistentProperties {
    id: owned
    reloadableId: "socketTrigger"
    property bool listening: false
  }

  // Something at the path: a live instance on this display keeps it, a socket a crash left is taken over.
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
          // Closed from here, after the answer: the client reads to its end, and no peer-closed error is logged.
          client.connected = false;
        }
      }
    }
  }
}
