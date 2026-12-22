import QtQuick
import QtTest
import "minimap.js" as Minimap

// Event sequences as niri sends them: two workspaces on eDP-1, one on DP-1.
TestCase {
  name: "minimap"

  readonly property var none: ({ columns: [], before: false, after: false })

  function window(id, workspace, column, row, width) {
    return { id, workspace_id: workspace, app_id: "foot", layout: { pos_in_scrolling_layout: column ? [column, row] : null, tile_size: [width, 500] } };
  }

  function started() {
    const tracked = { workspaces: {}, windows: {}, views: {} };
    const events = [
      { WorkspacesChanged: { workspaces: [
        { id: 1, idx: 1, output: "eDP-1", is_active: true, is_focused: true, active_window_id: 11 },
        { id: 2, idx: 2, output: "eDP-1", is_active: false, is_focused: false, active_window_id: 21 },
        { id: 3, idx: 1, output: "DP-1", is_active: true, is_focused: false, active_window_id: null }
      ] } },
      { WindowsChanged: { windows: [window(10, 1, 1, 1, 640), window(11, 1, 2, 1, 1280), window(12, 1, 2, 2, 1000), window(13, 1, null, null, 300), window(21, 2, 1, 1, 1920)] } }
    ];
    for (const event of events) verify(Minimap.handle(tracked, event, widthOf));
    return tracked;
  }

  function test_columns() {
    const tracked = started();
    // Two windows stacked in one column take the wider; a floating one is in none.
    compare(Minimap.map(tracked, "eDP-1", 1920, 5), {
      index: 1, count: 2, focused: 2,
      active: { columns: [{ width: 640, focused: false }, { width: 1280, focused: true }], before: false, after: false },
      above: { columns: [], before: false, after: false }, below: { columns: [{ width: 1920, focused: true }], before: false, after: false },
      workspaces: { count: 2, active: 0, before: false, after: false }
    });
    compare(Minimap.tooltip(Minimap.map(tracked, "eDP-1", 1920, 5)), "Workspace 1, column 2 of 2");
    compare(Minimap.map(tracked, "HDMI-1", 1920, 5), null);
  }

  function test_focus() {
    const tracked = started();
    verify(Minimap.handle(tracked, { WorkspaceActiveWindowChanged: { workspace_id: 1, active_window_id: 10 } }, widthOf));
    compare(Minimap.map(tracked, "eDP-1", 1920, 5).focused, 1);
    // A floating window focused: no column is.
    Minimap.handle(tracked, { WorkspaceActiveWindowChanged: { workspace_id: 1, active_window_id: 13 } }, widthOf);
    compare(Minimap.tooltip(Minimap.map(tracked, "eDP-1", 1920, 5)), "Workspace 1");
    verify(!Minimap.handle(tracked, { WindowFocusChanged: { id: 10 } }, widthOf));
  }

  function test_neighbours() {
    const tracked = started();
    verify(Minimap.handle(tracked, { WorkspaceActivated: { id: 2, focused: true } }, widthOf));
    const map = Minimap.map(tracked, "eDP-1", 1920, 5);
    compare([map.index, map.above.columns.length, map.active.columns.length, map.below.columns.length], [2, 2, 1, 0]);
    // Another output's workspace leaves this one's active.
    Minimap.handle(tracked, { WorkspaceActivated: { id: 3, focused: true } }, widthOf);
    compare(Minimap.map(tracked, "eDP-1", 1920, 5).index, 2);
    compare(Minimap.map(tracked, "DP-1", 1920, 5), { index: 1, count: 0, focused: 0, active: none, above: none, below: none,
      workspaces: { count: 1, active: 0, before: false, after: false } });
  }

  function test_changes() {
    const tracked = started();
    verify(Minimap.handle(tracked, { WindowOpenedOrChanged: { window: window(14, 1, 3, 1, 960) } }, widthOf));
    verify(Minimap.handle(tracked, { WindowLayoutsChanged: { changes: [[10, { pos_in_scrolling_layout: [1, 1], tile_size: [320, 500] }]] } }, widthOf));
    compare(Minimap.map(tracked, "eDP-1", 1920, 5).active.columns.map(column => column.width), [320, 1280, 960]);
    verify(Minimap.handle(tracked, { WindowClosed: { id: 10 } }, widthOf));
    // Before niri renumbers, the hole it left is skipped.
    compare(Minimap.map(tracked, "eDP-1", 1920, 5).active.columns.map(column => column.width), [1280, 960]);
  }

  function widthOf(output) {
    return 1920;
  }

  // Each event follows only the workspaces it touches; over a session's events, the views and maps match following every workspace each time.
  function test_incremental() {
    const events = [
      { WorkspacesChanged: { workspaces: [
        { id: 1, idx: 1, output: "eDP-1", is_active: true, active_window_id: 11 },
        { id: 2, idx: 2, output: "eDP-1", is_active: false, active_window_id: 21 },
        { id: 3, idx: 1, output: "DP-1", is_active: true, active_window_id: null }
      ] } },
      { WindowsChanged: { windows: [window(10, 1, 1, 1, 640), window(11, 1, 2, 1, 1280), window(13, 1, null, null, 300), window(21, 2, 1, 1, 1000), window(22, 2, 2, 1, 1600)] } },
      { WorkspaceActiveWindowChanged: { workspace_id: 1, active_window_id: 10 } },
      { WorkspaceActiveWindowChanged: { workspace_id: 1, active_window_id: 11 } },
      // The focused column widened, then a window opened beside it widens it more: each time the view moves to show it whole.
      { WindowLayoutsChanged: { changes: [[11, { pos_in_scrolling_layout: [2, 1], tile_size: [1440, 500] }], [21, { pos_in_scrolling_layout: [1, 1], tile_size: [1200, 500] }]] } },
      { WindowOpenedOrChanged: { window: window(12, 1, 2, 2, 1760) } },
      { WorkspaceActiveWindowChanged: { workspace_id: 1, active_window_id: 10 } },
      { WorkspaceActivated: { id: 2, focused: true } },
      // Moved to the other workspace, into its focused column.
      { WindowOpenedOrChanged: { window: window(12, 2, 1, 2, 1500) } },
      { WindowClosed: { id: 11 } },
      { WorkspaceActiveWindowChanged: { workspace_id: 2, active_window_id: 22 } },
      { WindowFocusChanged: { id: 22 } },
      { WindowOpenedOrChanged: { window: window(31, 3, 1, 1, 1000) } },
      { WorkspaceActiveWindowChanged: { workspace_id: 3, active_window_id: 31 } },
      { WorkspacesChanged: { workspaces: [
        { id: 2, idx: 1, output: "eDP-1", is_active: true, active_window_id: 12 },
        { id: 1, idx: 2, output: "eDP-1", is_active: false, active_window_id: 10 },
        { id: 3, idx: 1, output: "DP-1", is_active: true, active_window_id: 31 }
      ] } }
    ];
    const tracked = { workspaces: {}, windows: {}, views: {} };
    const full = { workspaces: {}, windows: {}, views: {} };
    for (const event of events) {
      compare(Minimap.handle(tracked, JSON.parse(JSON.stringify(event)), widthOf), Minimap.handle(full, JSON.parse(JSON.stringify(event)), widthOf));
      for (const workspace of Object.values(full.workspaces)) Minimap.follow(full, workspace, widthOf(workspace.output));
      compare(tracked.views, full.views);
      for (const output of ["eDP-1", "DP-1"]) compare(Minimap.map(tracked, output, 1920, 5), Minimap.map(full, output, 1920, 5));
    }
  }

  // Six columns 800 wide on a 1920 screen, window 30 + n in column n: how many show, which is focused among them, and the markers.
  function focused(tracked, id) {
    Minimap.handle(tracked, { WorkspaceActiveWindowChanged: { workspace_id: 1, active_window_id: id } }, widthOf);
    const shown = Minimap.map(tracked, "eDP-1", 1920, 5).active;
    return [shown.columns.length, shown.columns.findIndex(column => column.focused), shown.before, shown.after];
  }

  function test_window() {
    const tracked = { workspaces: {}, windows: {}, views: {} };
    Minimap.handle(tracked, { WorkspacesChanged: { workspaces: [{ id: 1, idx: 1, output: "eDP-1", is_active: true, active_window_id: 31 }] } }, widthOf);
    Minimap.handle(tracked, { WindowsChanged: { windows: [1, 2, 3, 4, 5, 6].map(n => window(30 + n, 1, n, 1, 800)) } }, widthOf);
    // In view from 0: two whole and the third's start, then one more.
    compare(focused(tracked, 31), [4, 0, false, true]);
    // The view moves only as far as shows the focused column whole, and only when it must.
    compare(focused(tracked, 33), [4, 2, false, true]);
    compare(focused(tracked, 34), [5, 3, false, true]);
    compare(focused(tracked, 36), [4, 3, true, false]);
    compare(focused(tracked, 35), [4, 2, true, false]);
    // A column closed before it, the view keeps beside the focused one.
    Minimap.handle(tracked, { WindowClosed: { id: 31 } }, widthOf);
    compare(focused(tracked, 36), [4, 3, true, false]);
    compare(focused(tracked, 32), [4, 0, false, true]);
    // One wider than the screen starts the view.
    Minimap.handle(tracked, { WindowLayoutsChanged: { changes: [[33, { pos_in_scrolling_layout: [3, 1], tile_size: [2400, 500] }]] } }, widthOf);
    compare(focused(tracked, 33), [3, 1, false, true]);
  }

  // Nine such columns, the fifth focused from the first: the view scrolls just to show it, more lie past both ends, so both peek.
  function test_peeks() {
    const tracked = { workspaces: {}, windows: {}, views: {} };
    Minimap.handle(tracked, { WorkspacesChanged: { workspaces: [{ id: 1, idx: 1, output: "eDP-1", is_active: true, active_window_id: 31 }] } }, widthOf);
    Minimap.handle(tracked, { WindowsChanged: { windows: [1, 2, 3, 4, 5, 6, 7, 8, 9].map(n => window(30 + n, 1, n, 1, 800)) } }, widthOf);
    compare(focused(tracked, 35), [5, 3, true, true]);
  }

  // Seven workspaces, the active one at `at`, as five dots: the active dot and the markers.
  function dotted(at) {
    const dots = Minimap.dots(7, at, 5);
    return [dots.count, dots.active, dots.before, dots.after];
  }

  function test_dots() {
    compare(dotted(0), [5, 0, false, true]);
    compare(dotted(3), [5, 2, true, true]);
    compare(dotted(6), [5, 4, true, false]);
    compare(Minimap.dots(2, 1, 5), { count: 2, active: 1, before: false, after: false });
  }

  // A map 140 wide at scale 1: peeks 6 wide, columns 4 apart, a screen-wide column 40 wide, so 120 of room for columns.
  function laid(strips) {
    return Minimap.layout({ strips, screen: 1920, width: 140, unit: 40, peek: 6, gap: 4, ratio: 1 });
  }

  function test_layout() {
    // Its width and peeks hold whatever it shows.
    for (const strips of [{ active: [] }, { active: [960] }, { active: [640, 1280, 960], below: [1920] }, { active: [1920, 1920, 1920, 1920] }]) {
      const frame = laid(strips);
      compare([frame.width, frame.peeks], [140, [0, 134]]);
      for (const strip of Object.values(frame.strips)) for (const place of strip) verify(place.x >= 10 && place.x + place.width <= 130);
    }
    // Narrower than the room: proportional, left-aligned.
    compare(laid({ active: [960, 1920] }).strips, { active: [{ x: 10, width: 20 }, { x: 34, width: 40 }] });
    // Wider: every strip scaled alike so the widest fits, 120 less its gaps.
    compare(laid({ active: [1920, 1920, 1920, 1920], below: [1920] }).strips, { active: [10, 41, 72, 103].map(x => ({ x, width: 27 })), below: [{ x: 10, width: 27 }] });
  }

  // A screen-wide column's place, scaled as the frame's columns are.
  function test_ghost() {
    compare(laid({ above: [960], active: [] }).ghost, { x: 10, width: 40 });
    compare(laid({ above: [1920, 1920, 1920, 1920], active: [] }).ghost, { x: 10, width: 27 });
  }

  // At scale 1.75, 10.3 logical pixels round to the 18th physical one.
  function test_snap() {
    fuzzyCompare(Minimap.snap(10.3, 1.75) * 1.75, 18, 1e-9);
    fuzzyCompare(Minimap.snap(0.4, 1.75) * 1.75, 1, 1e-9);
    compare(Minimap.snap(10.3, 1), 10);
    compare(Minimap.snap(10.5, 2), 10.5);
  }
}
