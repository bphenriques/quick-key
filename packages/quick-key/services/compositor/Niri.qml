pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "niri.js" as Lib

// Layouts from its event stream, which replays on connect, outputs on request; `received` for plugins.
Singleton {
  id: root

  readonly property var layouts: internal.layouts
  readonly property int layoutIndex: internal.layoutIndex
  // By connector name.
  readonly property string focusedOutput: Lib.focusedOutput(internal.outputs, internal.focused)

  // For plugins that follow more of niri than the shell does.
  signal received(var event)
  signal outputsMoved

  QtObject {
    id: internal

    property var layouts: []
    property int layoutIndex: 0
    // Each workspace's output by its id, and the focused one's id.
    property var outputs: ({})
    // Joined, to tell when one turns on or off.
    property string on: ""
    property var focused: null
    // Set by niri; Compositor picks niri by it.
    readonly property string socketPath: Quickshell.env("NIRI_SOCKET")

    function handle(event) {
      const change = Lib.handle({ on: on, focused: focused }, event);
      for (const field in change) internal[field] = change[field];
      // A screen turned on or off moves the workspaces, so Compositor reads the outputs again.
      if ("on" in change) root.outputsMoved();
      root.received(event);
    }
  }

  // On its own connection, as `niri msg` does: the event stream's carries only events.
  function request(message, callback) {
    requestComponent.createObject(root, { message: JSON.stringify(message), callback: callback ?? null });
  }

  function switchLayout(index) {
    request({ Action: { SwitchLayout: { layout: { Index: index } } } });
  }

  function outputs(then) {
    request("Outputs", reply => {
      const read = Lib.outputs(reply);
      then(read.connected, read.enabled);
    });
  }

  Component {
    id: requestComponent

    Socket {
      id: socket
      property string message
      property var callback
      // One that never connects or answers is dropped.
      property Timer expiry: Timer {
        interval: 5000
        running: true
        onTriggered: {
          console.warn("niri: no answer to", socket.message);
          socket.destroy();
        }
      }

      path: internal.socketPath
      connected: true
      onConnectedChanged: {
        if (connected) {
          write(message + "\n");
          flush();
        } else {
          destroy();
        }
      }

      parser: SplitParser {
        onRead: line => {
          let reply;
          try {
            reply = JSON.parse(line);
          } catch (error) {
            console.warn("niri: the answer to", socket.message, "is no JSON:", error);
            socket.connected = false;
            return;
          }
          if (!reply.Ok) console.warn("niri: refused", socket.message + ":", JSON.stringify(reply.Err ?? reply));
          else if (socket.callback) socket.callback(reply.Ok);
          socket.connected = false;
        }
      }
    }
  }

  Socket {
    id: events
    property bool warned: false

    path: internal.socketPath
    connected: true
    onConnectedChanged: if (connected) write('"EventStream"\n')

    parser: SplitParser {
      onRead: line => {
        let event;
        try {
          event = JSON.parse(line);
        } catch (error) {
          if (!events.warned) console.warn("niri: an event is no JSON, skipped:", error);
          events.warned = true;
          return;
        }
        internal.handle(event);
      }
    }
  }
}
