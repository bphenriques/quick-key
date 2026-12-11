pragma Singleton

import QtQuick
import Quickshell

// The keyboard's surfaces, a stack of owners whose top shows.
Singleton {
  property var owners: []
  readonly property var top: owners[owners.length - 1] ?? null

  // Over the others, or back on top, closing what covered it.
  function open(owner) {
    const at = owners.indexOf(owner);
    owners = at < 0 ? owners.concat([owner]) : owners.slice(0, at + 1);
  }

  function back() {
    owners = owners.slice(0, -1);
  }

  function close() {
    owners = [];
  }
}
