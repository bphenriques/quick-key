pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.ui
import "minimap.js" as Lib

// A line tall: a dot a workspace, then as niri stacks them the workspace above, the active one with its focused column lit, the one below.
Row {
  id: view

  property var plugin: null
  readonly property var map: plugin?.map ?? null
  readonly property real ratio: Metrics.ratio(QsWindow.window)
  // Sizes in whole physical pixels, so each dot and outline draws alike wherever it lands.
  readonly property real line: snap(Metrics.line)
  // A neighbour workspace's height and a dot's: an eighth of a line, at least a physical pixel.
  readonly property real strip: Math.max(1 / ratio, snap(Metrics.line / 8))
  readonly property real outline: snap(Config.theme.borderWidth)
  readonly property real gap: snap(2 * Config.theme.borderWidth)
  // A column's end fading out, three strips long.
  readonly property real peek: 3 * strip
  readonly property color faint: Tone.wash("normal", 2)
  // One width whatever it shows, so its peeks hold still: six lines of columns, a screen-wide one two, and a peek each side.
  readonly property var frame: Lib.layout({
    strips: { above: widths("above"), active: widths("active"), below: widths("below") },
    screen: plugin?.screen ?? 0,
    width: snap(6 * Metrics.line) + 2 * (peek + gap),
    unit: 2 * Metrics.line,
    peek,
    gap,
    ratio
  })

  function widths(name) {
    return (map?.[name].columns ?? []).map(column => column.width);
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

  // The next column's inner end fading out, where more lie past those drawn. Its room held while hidden, so the columns hold still.
  component Peek: Item {
    id: peek

    property bool shown: false
    property bool outlined: false
    property bool mirrored: false
    readonly property color tone: outlined ? Tone.color("dim") : view.faint

    width: view.peek
    height: parent.height
    // Drawn as the right one, its inner end on the left.
    transform: Scale {
      xScale: peek.mirrored ? -1 : 1
      origin.x: peek.width / 2
    }

    // An outline's inner end as a column's.
    Item {
      visible: peek.shown && peek.outlined
      width: view.outline
      height: parent.height
      clip: true

      // Wider than its clip, so only its rounded end shows.
      Rectangle {
        width: 4 * parent.width
        height: parent.height
        radius: Config.theme.borderWidth
        color: "transparent"
        border.width: view.outline
        border.color: peek.tone
      }
    }

    // A neighbour's whole end, or an outline's top and bottom edges. Square, as a rounded gradient costs the renderer some 9 MB.
    Repeater {
      model: !peek.shown ? 0 : peek.outlined ? 2 : 1

      Rectangle {
        required property int index

        x: peek.outlined ? view.outline : 0
        y: index * (peek.height - height)
        width: peek.width - x
        height: peek.outlined ? view.outline : peek.height

        gradient: Gradient {
          orientation: Gradient.Horizontal

          GradientStop {
            position: 0
            color: peek.tone
          }

          GradientStop {
            position: 1
            color: Qt.rgba(peek.tone.r, peek.tone.g, peek.tone.b, 0)
          }
        }
      }
    }
  }

  component Workspace: Item {
    id: workspace

    property string name
    readonly property var strip: view.map?.[name] ?? { columns: [], before: false, after: false }
    readonly property var places: view.frame.strips[name] ?? []
    readonly property bool active: name === "active"

    width: view.frame.width

    Peek {
      x: view.frame.peeks[0]
      shown: workspace.strip.before
      outlined: workspace.active
      mirrored: true
    }

    Repeater {
      model: workspace.strip.columns.length

      Rectangle {
        required property int index
        readonly property var column: workspace.strip.columns[index] ?? ({})
        readonly property var place: workspace.places[index] ?? ({})

        x: place.x ?? 0
        width: place.width ?? 0
        height: workspace.height
        radius: Config.theme.borderWidth
        color: !workspace.active ? view.faint : column.focused ? Tone.color("primary") : "transparent"
        border.width: workspace.active ? view.outline : 0
        border.color: Tone.color(column.focused ? "primary" : "dim")
      }
    }

    // Room for a window: a screen-wide column's outline, dashed and faint so it never reads as one.
    Item {
      id: ghost

      readonly property var place: view.frame.ghost

      visible: workspace.active && workspace.strip.columns.length === 0
      x: place.x
      width: place.width
      height: workspace.height

      // Its edges top, bottom, left, right, each dashes a strip long, a strip apart, centred so both ends match.
      Repeater {
        model: 4

        Item {
          id: edge

          required property int index
          readonly property bool vertical: index >= 2
          readonly property real length: vertical ? ghost.height : ghost.width
          readonly property int count: Math.max(1, Math.floor((length + view.strip) / (2 * view.strip)))

          x: index === 3 ? ghost.width - view.outline : 0
          y: index === 1 ? ghost.height - view.outline : 0
          width: vertical ? view.outline : ghost.width
          height: vertical ? ghost.height : view.outline

          Repeater {
            model: ghost.visible ? edge.count : 0

            Rectangle {
              required property int index
              readonly property real at: view.snap((edge.length - (2 * edge.count - 1) * view.strip) / 2) + 2 * index * view.strip

              x: edge.vertical ? 0 : at
              y: edge.vertical ? at : 0
              width: edge.vertical ? view.outline : view.strip
              height: edge.vertical ? view.strip : view.outline
              color: view.faint
            }
          }
        }
      }
    }

    Peek {
      x: view.frame.peeks[1]
      shown: workspace.strip.after
      outlined: workspace.active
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
      spacing: view.plugin ? Math.max(0, view.snap(view.line / view.plugin.limit - view.strip)) : 0

      Repeater {
        model: dots.shown.count

        Rectangle {
          required property int index
          readonly property bool active: index === dots.shown.active
          readonly property bool end: index === 0 && dots.shown.before || index === dots.shown.count - 1 && dots.shown.after

          width: active ? 2 * view.strip : view.strip
          height: view.strip
          radius: view.strip / 2
          color: active ? Tone.color("primary") : end ? view.faint : Tone.color("dim")
        }
      }
    }
  }

  Column {
    id: workspaces

    spacing: view.strip

    Workspace {
      name: "above"
      height: view.strip
    }

    Workspace {
      name: "active"
      height: view.line - 2 * (view.strip + workspaces.spacing)
    }

    Workspace {
      name: "below"
      height: view.strip
    }
  }
}
