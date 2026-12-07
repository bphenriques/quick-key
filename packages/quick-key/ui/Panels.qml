pragma Singleton

import QtQuick
import Quickshell

// The keyboard's surfaces, a stack of owners (the menu, a plugin) whose top shows; also the top level's right slot, the menu's, for a plugin panel's bar.
Singleton {
  property var owners: []
  readonly property var top: owners[owners.length - 1] ?? null
  property Component statuses: null

  // Shows `owner` on top: over the others, or back on top, closing what covered it.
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

  // Takes `owner` out of the stack wherever it is, as when it opens again on top.
  function remove(owner) {
    owners = owners.filter(each => each !== owner);
  }
}
