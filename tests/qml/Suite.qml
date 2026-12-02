import QtQuick
import Quickshell

// Runs `cases` in order and prints a TAP line for each: `start` once, then `until` at once and every 50 ms after, up to its `timeout`.
// That is five seconds after a `start`, else the suite's `wait`: `until` runs on every check, so a case waits on what it started once.
Scope {
  id: root

  required property var cases
  // How long a case without `start` waits: none, unless the suite's cases step what they wait on behind guards.
  property int wait: 0
  // Milliseconds the current case has waited.
  property int waited: 0
  property int index: -1

  function next() {
    index++;
    if (index === cases.length) {
      console.info("# done");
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
    // Past what the shell left for later (Qt.callLater), so none of it lands in the next case.
    Qt.callLater(next);
  }

  Component.onCompleted: Qt.callLater(next)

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
