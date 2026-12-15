pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.services
import "places.js" as Places
import "stack.js" as StackLib

// A surface the keyboard opens (the menu, a plugin panel): islands stacked up from the screen's edge; a click elsewhere dismisses it.
Scope {
  id: root

  property bool shown: false
  property string namespace
  property real width
  // The island the keys go to, by name.
  property string focus
  property list<Island> islands
  // A click past its islands reaches the windows beneath instead of dismissing it.
  property bool passesClicks: false
  readonly property real room: home ? Math.min(width, home.area.width - 2 * home.edgeMargin) : width
  readonly property real screenHeight: home?.area.height ?? 0
  // The compositor's focused output as it opens, so the islands never move while open.
  readonly property var screen: Quickshell.screens.find(each => each.name === internal.output) ?? Quickshell.screens[0] ?? null
  readonly property var home: Array.from(windows.instances).find(window => window.modelData === screen) ?? null

  signal dismissed
  // The keys the focused island leaves, to accept or not.
  signal keyPressed(var event)
  signal keyReleased(var event)

  readonly property string focusedOutput: Compositor.focusedOutput

  onShownChanged: if (shown) internal.output = focusedOutput
  // Focus moved to another output while shown: the keys go there, so it is dismissed.
  onFocusedOutputChanged: if (StackLib.leaves(shown, focusedOutput, screen?.name)) dismissed()

  QtObject {
    id: internal
    property string output: ""
  }

  Region {
    id: nothing
  }

  // A window per screen, kept, so an open only resizes and raises one. Closed, a pixel taking no input, still on the overlay layer,
  // since a window covering it would hold back the frame an open waits on.
  Variants {
    id: windows
    model: Quickshell.screens

    OverlayWindow {
      id: overlay
      required property var modelData
      readonly property bool open: root.shown
      readonly property bool holds: modelData === root.screen
      // Kept while closed, so a reopen lays nothing out again.
      property size area: Qt.size(modelData.width, modelData.height)
      onWidthChanged: if (open && width > 1) area = Qt.size(width, height)
      onHeightChanged: if (open && height > 1) area = Qt.size(width, height)

      screen: modelData
      anchors.top: true
      anchors.bottom: true
      anchors.left: true
      anchors.right: true
      // A pixel in the corner, the anchors fixed: a change with the size races the render thread's commit.
      margins.top: open ? 0 : area.height - 1
      margins.left: open ? 0 : area.width - 1
      WlrLayershell.namespace: "quick-key-" + root.namespace
      WlrLayershell.keyboardFocus: open && holds ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
      // Unset, the whole window takes input; passing clicks, only its islands do.
      mask: !open ? nothing : !root.passesClicks ? null : holds ? blur : nothing
      BackgroundEffect.blurRegion: open && holds ? blur : nothing

      Region {
        id: blur
        regions: frame.surfaces.map(island => island?.blur ?? null)
      }

      MouseArea {
        anchors.fill: parent
        onClicked: root.dismissed()
      }
    }
  }

  // In their screen's window, and in none while closed, so a change draws no frame; keys left reach the owner.
  FocusScope {
    id: frame
    parent: root.shown ? root.home?.contentItem ?? null : null
    width: root.home?.area.width ?? 0
    height: root.home?.area.height ?? 0
    visible: root.shown
    focus: true
    Keys.onPressed: event => root.keyPressed(event)
    Keys.onReleased: event => root.keyReleased(event)

    // Bumped once every island is made: a binding that read one before does not know it came. By name, wherever the Repeater moved them.
    property int made: 0
    readonly property var surfaces: {
      void made;
      const items = Array.from({ length: islands.count }, (_, i) => islands.itemAt(i));
      return Array.from(root.islands).map(given => items.find(island => island?.modelData.name === given.name) ?? null);
    }
    readonly property real gap: Places.snap(Config.theme.islandGap, QsWindow.window?.devicePixelRatio ?? 1)
    readonly property var shown: Places.shown(surfaces.map(island => island?.modelData.empty ?? true))
    // One hanging beside another takes no room in the stack.
    readonly property var places: Places.of(surfaces.map(island => island?.natural ?? 0), shown.map((each, i) => each && !(surfaces[i]?.hangs ?? false)),
      surfaces.findIndex(island => island?.modelData.cut ?? false), height, root.home?.edgeMargin ?? 0, frame.gap)

    Repeater {
      id: islands
      // By name, so an island kept across layouts keeps its content.
      model: ScriptModel {
        values: Array.from(root.islands)
        objectProp: "name"
      }
      onItemAdded: frame.made++

      Item {
        id: island
        required property Island modelData
        readonly property real side: Config.theme.padding + modelData.inset
        // The window's ratio: Screen.devicePixelRatio rounds a fractional scale up (2 at 1.75).
        readonly property real ratio: QsWindow.window?.devicePixelRatio ?? 1
        readonly property real own: content.implicitHeight + 2 * modelData.padding
        readonly property real fit: Math.max(modelData.minimumHeight, own)
        readonly property real natural: Math.max(fit, held)
        // Once laid out, so a height it has only for a moment is not kept.
        property real held: 0
        readonly property var holdKey: modelData.holdKey
        onHoldKeyChanged: {
          held = 0;
          hold.restart();
        }
        onFitChanged: if (modelData.holdKey) hold.restart()
        Component.onCompleted: if (modelData.holdKey) hold.restart()

        Timer {
          id: hold
          interval: 100
          onTriggered: island.held = island.modelData.holdKey ? Math.max(island.held, island.fit) : 0
        }
        readonly property var place: frame.places[frame.surfaces.indexOf(island)] ?? ({ y: 0, height: 0 })
        readonly property Item anchor: modelData.beside ? frame.surfaces.find(each => each?.modelData.name === modelData.beside) ?? null : null
        readonly property real besideX: anchor ? Places.beside(anchor.x + anchor.width, width, frame.width, root.home?.edgeMargin ?? 0, frame.gap) : -1
        readonly property bool hangs: besideX >= 0
        readonly property Region blur: Region {
          item: island.visible && !island.modelData.split ? island : null
          radius: Config.theme.radius
          regions: parts.regions
        }
        visible: frame.shown[frame.surfaces.indexOf(island)] ?? false
        // Its edges on whole device pixels, so its outline draws sharp and a layer inside is not resampled.
        x: Places.snap(hangs ? besideX : (frame.width - width) / 2, ratio)
        y: Places.snap(hangs ? anchor.y : place.y, ratio)
        width: Places.snap(modelData.fits ? Math.min(Math.ceil(content.implicitWidth) + 2 * side, root.room) : modelData.width < 0 ? root.room : Math.min(modelData.width, frame.width - 2 * (root.home?.edgeMargin ?? 0)), ratio)
        // Hanging, it runs down past its anchor as far as the screen's margin.
        height: Places.snap(hangs ? Math.min(natural, frame.height - (root.home?.edgeMargin ?? 0) - y) : place.height, ratio)
        clip: own > height

        Surface {
          anchors.fill: parent
          visible: !island.modelData.split
          tone: island.modelData.tone
          raised: island.modelData.raised
        }

        // By the island it sits on, so it follows the island.
        Repeater {
          id: parts
          property int made: 0
          readonly property var regions: {
            void made;
            return Array.from({ length: count }, (_, i) => itemAt(i)?.region);
          }
          onItemAdded: made++
          // By item, so a bar laid out again keeps its parts' surfaces rather than making them anew.
          model: ScriptModel {
            values: island.modelData.split ? Array.from(content.item?.parts ?? []) : []
          }

          Surface {
            id: part
            required property Item modelData
            readonly property Region region: PlacedRegion {
              over: part
              at: Qt.point(island.x + part.x, island.y + part.y)
            }
            // A span goes before the list naming it does.
            visible: !!modelData?.visible && modelData.width > 0
            // Read again as any holder moves; widened by the island's padding, so the outer parts meet its edges.
            readonly property real from: {
              let x = content.x;
              for (let item = modelData; item && item !== content; item = item.parent)
                x += item.x;
              return x - island.side;
            }
            // Its edges on whole device pixels, as the island's.
            x: Places.snap(island.x + from, island.ratio) - island.x
            width: Places.snap(island.x + from + (modelData?.width ?? 0) + 2 * island.side, island.ratio) - island.x - x
            height: island.height
            tone: island.modelData.tone
            raised: island.modelData.raised
          }
        }

        MouseArea {
          anchors.fill: parent
          acceptedButtons: Qt.LeftButton | Qt.RightButton
          onClicked: mouse => mouse.button === Qt.RightButton ? island.modelData.secondaryClicked() : island.modelData.clicked()
        }

        Loader {
          id: content
          anchors.verticalCenter: parent.verticalCenter
          // Held or kept taller than it is, against the screen's edge, or at its top.
          anchors.verticalCenterOffset: Places.offset(island.height, island.own, island.modelData.fromTop)
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.leftMargin: island.side
          anchors.rightMargin: island.side
          focus: island.modelData.name === root.focus
          sourceComponent: island.modelData.content
        }
      }
    }
  }
}
