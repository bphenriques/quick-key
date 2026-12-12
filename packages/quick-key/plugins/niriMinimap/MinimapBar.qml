pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.services
import qs.ui
import "minimap.js" as Lib

// A line tall: a dot a workspace, then as niri stacks them the workspace above, the active one with its focused column lit, the one below.
Row {
  id: view

  property var plugin: null
  readonly property var map: plugin?.map ?? null
  // The window's own ratio: Screen.devicePixelRatio rounds a fractional scale up (2 at 1.75).
  readonly property real ratio: QsWindow.window?.devicePixelRatio ?? 1
  // Sizes in whole physical pixels, so each dot and outline draws alike wherever it lands.
  readonly property real line: snap(Metrics.line)
  readonly property real strip: Math.max(1 / ratio, snap(Metrics.line / 8))
  readonly property real outline: snap(Config.theme.borderWidth)
  readonly property real gap: snap(2 * Config.theme.borderWidth)
  readonly property var screen: Quickshell.screens.find(screen => screen.name === Compositor.focusedOutput) ?? Quickshell.screens[0] ?? null
  // A column as wide as the screen is two lines wide, shrunk so no workspace passes six.
  readonly property real scale: {
    const widest = Math.max(1, ...["above", "active", "below"].map(name => (map?.[name].columns ?? []).reduce((sum, column) => sum + column.width, 0)));
    return Math.min(2 * Metrics.line / (screen?.width ?? widest), 6 * Metrics.line / widest);
  }

  function snap(size) {
    return Lib.snap(size, ratio);
  }

  // Its place in the window; reading each ancestor's keeps the binding on where the bar lays it out.
  function place(axis) {
    let sum = 0;
    for (let item = view; item; item = item.parent) sum += item[axis];
    return sum;
  }

  spacing: 2 * strip
  // Shifted onto a whole physical pixel, so its dots and outlines draw crisp wherever the bar puts it.
  transform: Translate {
    x: view.snap(view.place("x")) - view.place("x")
    y: view.snap(view.place("y")) - view.place("y")
  }

  // Its room held while hidden, so the columns hold still as focus moves.
  component More: Item {
    property bool shown: false

    width: view.strip
    height: parent.height

    Rectangle {
      visible: parent.shown
      y: view.snap((parent.height - height) / 2)
      width: view.strip
      height: view.strip
      radius: view.strip / 2
      color: Tone.color("dim")
    }
  }

  component Workspace: Row {
    id: workspace

    property string name
    readonly property var strip: view.map?.[name] ?? { columns: [], before: false, after: false }
    readonly property bool active: name === "active"

    spacing: view.gap

    More {
      shown: workspace.strip.before
    }

    Repeater {
      model: workspace.strip.columns.length

      Rectangle {
        required property int index
        readonly property var column: workspace.strip.columns[index] ?? ({})

        width: Math.max(view.gap, view.snap((column.width ?? 0) * view.scale))
        height: workspace.height
        radius: Config.theme.borderWidth
        color: !workspace.active ? Tone.wash("normal", 2) : column.focused ? Tone.color("primary") : "transparent"
        border.width: workspace.active ? view.outline : 0
        border.color: Tone.color(column.focused ? "primary" : "dim")
      }
    }

    More {
      shown: workspace.strip.after
    }
  }

  // The active one longer and lit; an end dot fainter while more lie past it. Its width held, so the map holds still.
  Item {
    id: dots

    readonly property var shown: view.map?.workspaces ?? { count: 0, active: 0, before: false, after: false }

    width: 2 * view.strip
    height: view.line

    Column {
      y: view.snap((parent.height - height) / 2)
      spacing: Math.max(0, view.snap(view.line / (view.plugin?.limit ?? 5) - view.strip))

      Repeater {
        model: dots.shown.count

        Rectangle {
          required property int index
          readonly property bool active: index === dots.shown.active
          readonly property bool end: index === 0 && dots.shown.before || index === dots.shown.count - 1 && dots.shown.after

          width: active ? 2 * view.strip : view.strip
          height: view.strip
          radius: view.strip / 2
          color: active ? Tone.color("primary") : end ? Tone.wash("normal", 2) : Tone.color("dim")
        }
      }
    }
  }

  Column {
    spacing: view.strip

    Workspace {
      name: "above"
      height: view.strip
    }

    Workspace {
      name: "active"
      height: view.line - 4 * view.strip
    }

    Workspace {
      name: "below"
      height: view.strip
    }
  }
}
