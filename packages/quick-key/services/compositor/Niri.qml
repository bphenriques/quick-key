pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "niri.js" as Lib

// niri behind Compositor: layouts from its event stream, which replays on connect, outputs on request; `received` for plugins.
Singleton {
  id: root

  readonly property var layouts: internal.layouts
  readonly property int layoutIndex: internal.layoutIndex
  // The output of the focused workspace, by connector name.
  readonly property string focusedOutput: Lib.focusedOutput(internal.outputs, internal.focused)

  // Every event as niri sends it, for plugins that follow more of niri than the shell does.
  signal received(var event)
  signal outputsMoved

  QtObject {
    id: internal

    property var layouts: []
    property int layoutIndex: 0
    // Each workspace's output by its id, and the focused one's id.
    property var outputs: ({})
    // The outputs holding workspaces, joined, to tell when one turns on or off.
    property string on: ""
    property var focused: null

    function handle(event) {
      const change = Lib.handle({ on: on, focused: focused }, event);
      for (const field in change) internal[field] = change[field];
      // A screen turned on or off moves the workspaces: what reads the outputs (Compositor) reads them again.
      if ("on" in change) root.outputsMoved();
      root.received(event);
    }
  }

  // One request on its own connection, as `niri msg` does: the event stream's connection carries only events.
  function request(message, callback) {
    requestComponent.createObject(root, { message: JSON.stringify(message), callback: callback ?? null });
  }

  function switchLayout() {
    request({ Action: { SwitchLayout: { layout: "Next" } } });
  }

  function outputs(onRead) {
    request("Outputs", reply => {
      const read = Lib.outputs(reply);
      onRead(read.connected, read.enabled);
    });
  }

  Component {
    id: requestComponent

    Socket {
      id: socket
      property string message
      property var callback
      // One that never connects or answers is dropped, rather than kept for good.
      property Timer expiry: Timer {
        interval: 5000
        running: true
        onTriggered: {
          console.warn("niri: no answer to", socket.message);
          socket.destroy();
        }
      }

      path: Quickshell.env("NIRI_SOCKET")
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
          const reply = JSON.parse(line);
          if (!reply.Ok) console.warn("niri: refused", socket.message + ":", JSON.stringify(reply.Err ?? reply));
          else if (socket.callback) socket.callback(reply.Ok);
          socket.connected = false;
        }
      }
    }
  }

  Socket {
    path: Quickshell.env("NIRI_SOCKET")
    connected: true
    onConnectedChanged: if (connected) write('"EventStream"\n')

    parser: SplitParser {
      onRead: line => internal.handle(JSON.parse(line))
    }
  }
}
