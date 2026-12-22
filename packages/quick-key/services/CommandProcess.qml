import QtQuick
import Quickshell.Io

// Logs a failure with its last word on stderr, which a Process left without a parser drops.
Process {
  id: root

  property string complaint: ""

  onStarted: complaint = ""

  // A command line from the config, as every one runs (ARCHITECTURE.md, tools).
  function runLine(line) {
    exec(["sh", "-c", line]);
  }
  onExited: code => {
    if (code !== 0) console.warn("command exited " + code + (complaint ? " (" + complaint + ")" : "") + ":", String(command[2] ?? command).slice(0, 80));
  }

  stderr: SplitParser {
    onRead: line => {
      if (line.trim()) root.complaint = line.trim();
    }
  }
}
