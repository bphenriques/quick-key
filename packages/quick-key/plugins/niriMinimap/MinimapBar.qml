pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.services
import qs.ui

// A line tall, as niri stacks them: the workspace above, the active one with its focused column lit, the one below.
Column {
  id: view

  property var plugin: null
  readonly property var map: plugin?.map ?? null
  readonly property real strip: Math.round(Metrics.line / 8)
  readonly property real gap: 2 * Config.theme.borderWidth
  readonly property var screen: Quickshell.screens.find(screen => screen.name === Compositor.focusedOutput) ?? Quickshell.screens[0] ?? null
  // A column as wide as the screen is two lines wide, shrunk so no workspace passes six.
  readonly property real scale: {
    const widest = Math.max(1, ...["above", "active", "below"].map(name => (map?.[name].columns ?? []).reduce((sum, column) => sum + column.width, 0)));
    return Math.min(2 * Metrics.line / (screen?.width ?? widest), 6 * Metrics.line / widest);
  }

  spacing: strip

  // Its room held while hidden, so the columns hold still as focus moves.
  component More: Item {
    property bool shown: false

    width: view.strip
    height: parent.height

    Rectangle {
      visible: parent.shown
      anchors.centerIn: parent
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

        width: Math.max(view.gap, Math.round((column.width ?? 0) * view.scale))
        height: workspace.height
        radius: Config.theme.borderWidth
        color: !workspace.active ? Tone.color("dim") : column.focused ? Tone.color("primary") : "transparent"
        border.width: workspace.active ? Config.theme.borderWidth : 0
        border.color: Tone.color(column.focused ? "primary" : "dim")
      }
    }

    More {
      shown: workspace.strip.after
    }
  }

  Workspace {
    name: "above"
    height: view.strip
  }

  Workspace {
    name: "active"
    height: Metrics.line - 4 * view.strip
  }

  Workspace {
    name: "below"
    height: view.strip
  }
}
