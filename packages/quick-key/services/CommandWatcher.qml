import QtQuick
import Quickshell.Io

// Read by line; restarts back off up to a minute, so a missing tool cannot spin.
CommandProcess {
  id: root

  property string shell

  signal read(string line)

  function start() {
    if (!shell || running) return;
    runLine(shell);
  }

  Component.onCompleted: start()

  // A new command replaces the running one once it exits.
  onShellChanged: {
    delay = quickest;
    if (running) running = false; else start();
  }

  // Doubling on each exit; a line read starts it over.
  readonly property int quickest: 2000
  readonly property int slowest: 60000
  property int delay: quickest

  onExited: {
    if (!shell) return;
    restart.interval = delay;
    restart.restart();
    delay = Math.min(delay * 2, slowest);
  }

  stdout: SplitParser {
    onRead: line => {
      root.delay = root.quickest;
      root.read(line);
    }
  }

  property Timer restart: Timer {
    onTriggered: root.start()
  }
}
