import QtQuick
import Quickshell
import qs
import qs.services
import qs.services.compositor
import qs.ui
import "minimap.js" as Lib

// The focused output's workspaces, drawn on a bar by MinimapBar.qml, from niri's events alone.
Plugin {
  id: root

  // At most this many workspaces, the focused one and two each side, so it never crowds the bar.
  readonly property int limit: 5
  property var map: null
  // The width of the output the map was built for, which its columns are scaled to.
  property real screen: 0

  barView: "MinimapBar.qml"
  icon: map ? Glyphs.window : ""
  tooltip: map ? Lib.tooltip(map) : ""

  // An output's width in logical pixels, as niri lays out its columns.
  function widthOf(name) {
    return Quickshell.screens.find(screen => screen.name === name)?.width ?? 0;
  }

  // Called as the menu opens.
  function refresh() {
    screen = root.widthOf(Compositor.focusedOutput);
    const next = Lib.map(internal.tracked, Compositor.focusedOutput, screen, limit);
    if (JSON.stringify(next) !== JSON.stringify(map)) map = next;
  }

  QtObject {
    id: internal
    property var tracked: ({ workspaces: {}, windows: {}, views: {} })
  }

  // niri replays its state only on connect, so events are folded in while closed; the map is built only while a surface shows.
  Connections {
    target: Compositor.backend === "niri" ? Niri : null

    function onReceived(event) {
      if (Lib.handle(internal.tracked, event, root.widthOf) && Panels.top !== null) root.refresh();
    }
  }
}
