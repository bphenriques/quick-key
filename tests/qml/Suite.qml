import QtQuick
import Quickshell

// Runs `cases` in order and prints a TAP line for each: `start` once, then `until` at once and every 50 ms after, up to its `timeout`.
// That is five seconds after a `start`, else the suite's `wait`: `until` runs on every check, so a case waits on what it started once.
Scope {
  id: root

  required property var cases
  // None, unless the suite's cases step what they wait on behind guards.
  property int wait: 0
  property int waited: 0
  property int index: -1
  // False holds the first case until what the suite sets up has loaded.
  property bool ready: true
  onReadyChanged: if (ready && index < 0) Qt.callLater(next)

  // Whether every named check holds; if not, logs the names of those that fail, then `seen`.
  function holds(checks, ...seen) {
    const failed = Object.keys(checks).filter(name => !checks[name]);
    if (failed.length > 0) console.info("# " + failed.concat(seen).join(" | "));
    return failed.length === 0;
  }

  // What `fn` returns, run with the menu's entries set to `entries`, which are set back after.
  function withEntries(entries, fn) {
    const kept = Config.menu.entries;
    Config.menu.entries = entries;
    try {
      return fn();
    } finally {
      Config.menu.entries = kept;
    }
  }

  function next() {
    index++;
    if (index === cases.length) {
      console.info("# done " + cases.length);
      Qt.quit();
      return;
    }
    waited = 0;
    if (cases[index].start) cases[index].start();
    check();
  }

  function check() {
    const passed = cases[index].until();
    if (!passed && waited < (cases[index].timeout ?? (cases[index].start ? 5000 : wait))) {
      poll.start();
      return;
    }
    poll.stop();
    console.info((passed ? "ok " : "not ok ") + (index + 1) + " - " + cases[index].name);
    // Past what the shell left for later, so none of it lands in the next case.
    Qt.callLater(next);
  }

  Component.onCompleted: if (ready) Qt.callLater(next)

  Timer {
    id: poll
    interval: 50
    repeat: true
    onTriggered: {
      root.waited += interval;
      root.check();
    }
  }
}
