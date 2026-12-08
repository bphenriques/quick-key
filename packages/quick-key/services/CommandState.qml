import QtQuick
import Quickshell
import Quickshell.Io

// From its one source: watch, read or file (docs/src/plugins.md#sources); a plain line is its `value`.
Scope {
  id: root

  property string watch
  property string read
  // A relative one is under $XDG_RUNTIME_DIR.
  property string file
  // The last good one: icon, text, detail, active, tone and items, each optional.
  property var state: ({})

  QtObject {
    id: internal
    property string line: ""
  }

  function refresh() {
    reader.refresh();
  }

  // Before it returns, so a command that just wrote the file is seen without waiting for the change's own read.
  function reread() {
    if (!root.file) return;
    fileView.reload();
    fileView.waitForJob();
  }

  // A line the same as the last changes nothing: watchers repeat themselves, and a new state rebuilds what lists it.
  function apply(line) {
    if (line === internal.line) return;
    internal.line = line;
    if (!line) {
      state = {};
      return;
    }
    if (!line.startsWith("{")) {
      state = { value: line };
      return;
    }
    try {
      const value = JSON.parse(line);
      if (value !== null && typeof value === "object" && !Array.isArray(value)) state = value;
      else console.warn("not a JSON object, ignored:", line);
    } catch (error) {
      console.warn("not JSON, ignored:", line);
    }
  }

  // Work under way (working, blocked) goes with it, as Rex has it; a result (done, error) stays to be seen.
  function ended() {
    internal.line = "";
    if (state.phase !== "done" && state.phase !== "error") state = {};
  }

  function lastLine(text) {
    return text.trim().split("\n").pop().trim();
  }

  // A command that dies leaves nothing stale on screen, but a result to see.
  CommandWatcher {
    shell: root.watch
    onRead: line => root.apply(line.trim())
    onRunningChanged: if (!running && root.watch) root.ended()
  }

  CommandReader {
    id: reader
    shell: root.read
    onRead: text => root.apply(root.lastLine(text))
  }

  FileView {
    id: fileView
    path: !root.file ? "" : root.file.startsWith("/") ? root.file : Quickshell.env("XDG_RUNTIME_DIR") + "/" + root.file
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: root.apply(root.lastLine(text()))
    onLoadFailed: root.apply("")
  }
}
