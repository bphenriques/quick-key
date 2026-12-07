import QtQuick
import Quickshell.Io
import "ui/colours.js" as Colours

// A theme's colours, read again as the file changes, so one you edit or a tool rewrites (matugen, pywal) shows at once, and a colour it drops falls back.
FileView {
  id: root

  // Each colour by name, as #rgb, #rrggbb or #rrggbbaa (colours.js); set only here, as it loads.
  property var palette: ({})
  property bool missing: false

  watchChanges: true
  printErrors: false
  onFileChanged: reload()
  onLoadFailed: {
    missing = true;
    palette = {};
  }
  onLoaded: {
    missing = false;
    let read = {};
    try {
      read = JSON.parse(root.text());
    } catch (error) {
      // Caught mid-write, most likely: the last good colours stay until the file reads whole.
      return console.warn("theme", root.path, "is no JSON:", error);
    }
    const colours = {};
    for (const [name, value] of Object.entries(read && typeof read === "object" ? read : {})) {
      if (Colours.valid(value)) colours[name] = value;
      else console.warn("theme", root.path + ":", name, "is no colour (#rgb, #rrggbb or #rrggbbaa):", JSON.stringify(value));
    }
    palette = colours;
  }
}
