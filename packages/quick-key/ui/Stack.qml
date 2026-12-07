pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.services
import "places.js" as Places

// A surface the keyboard opens (the menu, a plugin panel): its islands, listed top to bottom, stacked up from the screen's edge and centred; a click elsewhere dismisses it.
Scope {
  id: root

  property bool shown: false
  property string namespace
  property real width
  // The island the keys go to, by name.
  property string focus
  property list<Island> islands
  // The width every island takes: `width`, no wider than the screen leaves within its margins.
  readonly property real room: home ? Math.min(width, home.area.width - 2 * home.edgeMargin) : width
  // The height the islands stack within.
  readonly property real screenHeight: home?.area.height ?? 0
  // The screen holding the islands: the compositor's focused output as it opens, so they never move while open.
  readonly property var screen: Quickshell.screens.find(each => each.name === internal.output) ?? Quickshell.screens[0] ?? null
  readonly property var home: Array.from(windows.instances).find(window => window.modelData === screen) ?? null

  signal dismissed
  // The keys the focused island leaves, to accept or not.
  signal keyPressed(var event)
  signal keyReleased(var event)

  onShownChanged: if (shown) internal.output = Compositor.focusedOutput

  QtObject {
    id: internal
    property string output: ""
  }

  Region {
    id: nothing
  }

  // A window per screen, kept, so opening only resizes and raises one: closed, a pixel taking no input, on the overlay layer still, since a window covering it holds back the frame an open waits on; open, the whole screen, where a click beside the islands dismisses it.
  Variants {
    id: windows
    model: Quickshell.screens

    OverlayWindow {
      id: overlay
      required property var modelData
      readonly property bool open: root.shown
      readonly property bool holds: modelData === root.screen
      // Its size when last open, which the islands keep while closed, so a reopen lays nothing out again.
      property size area: Qt.size(modelData.width, modelData.height)
      onWidthChanged: if (open && width > 1) area = Qt.size(width, height)
      onHeightChanged: if (open && height > 1) area = Qt.size(width, height)

      screen: modelData
      anchors.top: true
      anchors.bottom: true
      anchors.left: true
      anchors.right: true
      // Closed, a pixel in the corner: the anchors never change, as a change with the size races the render thread's commit.
      margins.top: open ? 0 : area.height - 1
      margins.left: open ? 0 : area.width - 1
      WlrLayershell.namespace: "quick-key-" + root.namespace
      WlrLayershell.keyboardFocus: open && holds ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
      // Unset, the whole window takes input.
      mask: open ? null : nothing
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

  // The islands, in the window of the screen holding them, moved with them when another does, and in none while closed, so a change in them draws no frame; keys the focused island leaves reach the owner.
  FocusScope {
    id: frame
    parent: root.shown ? root.home?.contentItem ?? null : null
    width: root.home?.area.width ?? 0
    height: root.home?.area.height ?? 0
    visible: root.shown
    focus: true
    Keys.onPressed: event => root.keyPressed(event)
    Keys.onReleased: event => root.keyReleased(event)

    // Read again once every island is made: a binding that read one before it was made does not know it came. In the islands' order, by name, however far the Repeater has moved them.
    property int made: 0
    readonly property var surfaces: {
      void made;
      const items = Array.from({ length: islands.count }, (_, i) => islands.itemAt(i));
      return Array.from(root.islands).map(given => items.find(island => island?.modelData.name === given.name) ?? null);
    }
    readonly property var shown: Places.shown(surfaces.map(island => island?.modelData.empty ?? true))
    readonly property var places: Places.of(surfaces.map(island => island?.natural ?? 0), shown,
      surfaces.findIndex(island => island?.modelData.cut ?? false), height, root.home?.edgeMargin ?? 0, Config.theme.spacing / 2)

    Repeater {
      id: islands
      // By name, so an island kept across layouts keeps its content and what it holds.
      model: ScriptModel {
        values: Array.from(root.islands)
        objectProp: "name"
      }
      onItemAdded: frame.made++

      Item {
        id: island
        required property Island modelData
        readonly property real side: Config.theme.padding + modelData.inset
        readonly property real own: content.implicitHeight + 2 * modelData.padding
        readonly property real fit: Math.max(modelData.minimumHeight, own)
        readonly property real natural: Math.max(fit, held)
        // The tallest it has been while its holdKey stays, once laid out, so a height it has only for a moment is not kept.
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
        readonly property Region blur: Region {
          item: island.visible && !island.modelData.split ? island : null
          radius: Config.theme.radius
          regions: parts.regions
        }
        visible: frame.shown[frame.surfaces.indexOf(island)] ?? false
        // Centred, on whole pixels, so a layer inside (a faded conversation) is not resampled.
        x: Math.round((frame.width - width) / 2)
        y: Math.round(place.y)
        width: modelData.width < 0 ? root.room : Math.min(modelData.width, frame.width - 2 * (root.home?.edgeMargin ?? 0))
        height: place.height
        clip: own > height

        Surface {
          anchors.fill: parent
          visible: !island.modelData.split
          tone: island.modelData.tone
        }

        // Split, a surface behind each part, by the island it sits on, so it follows the island too.
        Repeater {
          id: parts
          property int made: 0
          readonly property var regions: {
            void made;
            return Array.from({ length: count }, (_, i) => itemAt(i)?.region);
          }
          onItemAdded: made++
          model: island.modelData.split ? content.item?.parts ?? [] : []

          Surface {
            id: part
            required property Item modelData
            readonly property Region region: PlacedRegion {
              over: part
              at: Qt.point(island.x + part.x, island.y + part.y)
            }
            visible: modelData.visible && modelData.width > 0
            // Its item's place in the content, each holder's offset up to it, read again as any moves; widened by the island's padding, so the outer parts meet its edges.
            x: {
              let x = content.x;
              for (let item = modelData; item && item !== content; item = item.parent)
                x += item.x;
              return x - island.side;
            }
            width: modelData.width + 2 * island.side
            height: island.height
            tone: island.modelData.tone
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
