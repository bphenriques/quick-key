pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs
import qs.builtins
import qs.services
import qs.ui
import "osd.js" as Lib

// At the screen's right edge, so it never reads as a notification.
Scope {
  id: root

  // Kept while the window closes.
  property string kind: ""
  // Fixed as a showing starts, so it never moves while shown.
  property string output: ""

  function show(newKind) {
    if (root.covered) return;
    if (!transient.shown) output = Lib.output(Statuses.of(newKind).output, Quickshell.screens.map(screen => screen.name), Compositor.focusedOutput);
    kind = newKind;
    transient.show();
  }

  Transient {
    id: transient
  }

  // A menu or panel shows the value itself: no pop-up then, and one showing goes.
  readonly property bool covered: Panels.top !== null
  onCoveredChanged: if (covered) transient.hide()

  Fade {
    id: fade
    shown: transient.shown
  }

  // A service starts only for what is listed.
  Instantiator {
    model: Config.popups.show

    delegate: Scope {
      required property string modelData

      readonly property var status: Statuses.of(modelData)
      // A toggle's glyph never moves, so its text says the change.
      readonly property string signature: JSON.stringify(status.change ?? [status.glyph, status.fields, status.meter, status.muted, status.popup, status.active, status.tone])

      // Its first value is state, the next ones changes.
      readonly property bool ready: status.ready
      property bool settled: false
      onReadyChanged: if (ready) Qt.callLater(() => settled = true)
      Component.onCompleted: if (ready) Qt.callLater(() => settled = true)
      onSignatureChanged: if (settled) root.show(modelData)
    }
  }

  LazyLoader {
    active: fade.loaded

    OverlayWindow {
      id: window

      // So its size is known before the surface maps; left to the compositor, Qt would guess another.
      screen: Quickshell.screens.find(each => each.name === root.output) ?? Quickshell.screens[0]
      readonly property var status: Statuses.of(root.kind)
      readonly property bool metered: status.meter >= 0
      // Never a dim fallback: a status without a tone of its own reads normal.
      readonly property string tone: status.muted ? "dim" : status.tone || (status.active ? "primary" : "normal")

      // No longer than half its screen.
      readonly property real length: Math.min(Metrics.osdLength, screen.height / 2 || Metrics.osdLength)
      anchors.right: true
      margins.right: window.edgeMargin
      WlrLayershell.namespace: "quick-key-osd"
      // Blurred like the menu; only once faded in, as a compositor blurs at full strength at once (niri, from the wallpaper).
      BackgroundEffect.blurRegion: fade.value === 1 ? blur : null
      readonly property Region blur: Region {
        item: window.shape
        radius: window.shape.radius
      }

      readonly property Item shape: metered ? bar : pill
      implicitWidth: shape.implicitWidth
      implicitHeight: shape.implicitHeight

      // The level above the icon.
      Surface {
        id: bar
        opacity: fade.value
        width: implicitWidth
        height: implicitHeight
        visible: window.metered
        implicitWidth: Metrics.osdIconSize + 2 * Config.theme.padding
        implicitHeight: levelColumn.implicitHeight + 2 * Config.theme.padding

        // A pill adjusts nothing.
        WheelSteps {
          anchors.fill: parent
          hoverEnabled: true
          onContainsMouseChanged: transient.held = containsMouse
          onStepped: up => {
            if (window.status.adjust) Actions.builtin[window.status.adjust].run(up);
          }
        }

        Grid {
          id: levelColumn
          anchors.centerIn: parent
          spacing: Config.theme.padding
          columns: 1
          horizontalItemAlignment: Grid.AlignHCenter

          Meter {
            orientation: Qt.Vertical
            height: window.length
            tone: window.status.muted ? "dim" : "primary"
            value: window.metered ? window.status.meter : 0
          }

          Icon {
            size: Metrics.osdIconSize
            tone: window.tone
            glyph: window.status.glyph
          }
        }
      }

      // A state without a level: the icon and what it is now.
      Pill {
        id: pill
        opacity: fade.value
        width: implicitWidth
        height: implicitHeight
        visible: !window.metered
        padding: Config.theme.padding
        // Not the capsule: the two shapes swap as the kind changes, so they must agree.
        radius: Config.theme.radius

        Icon {
          tone: window.tone
          glyph: window.status.glyph
        }

        Label {
          // Where the glyph alone says little, so the pill holds still as the value changes.
          Layout.preferredWidth: (window.status.popupWidth || window.status.popup.length) * Metrics.cell
          tone: window.tone
          text: window.status.popup
        }
      }
    }
  }
}
