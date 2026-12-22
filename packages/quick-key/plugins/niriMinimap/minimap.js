// niri's events folded into what the minimap draws: an output's active workspace's columns and its neighbours'.

// Into `tracked` ({ workspaces, windows, views }, each by id), given an output's width by its name; whether it was an event the map follows.
function handle(tracked, event, widthOf) {
  // The workspaces whose columns or focus it changed, every one when it carries full state.
  let touched;
  if (event.WorkspacesChanged) {
    tracked.workspaces = byId(event.WorkspacesChanged.workspaces);
    touched = Object.keys(tracked.workspaces);
  } else if (event.WorkspaceActivated) {
    const activated = tracked.workspaces[event.WorkspaceActivated.id];
    for (const workspace of Object.values(tracked.workspaces)) if (workspace.output === activated?.output) workspace.is_active = workspace.id === activated.id;
    touched = [];
  } else if (event.WorkspaceActiveWindowChanged) {
    const workspace = tracked.workspaces[event.WorkspaceActiveWindowChanged.workspace_id];
    if (workspace) workspace.active_window_id = event.WorkspaceActiveWindowChanged.active_window_id;
    touched = [workspace?.id];
  } else if (event.WindowsChanged) {
    tracked.windows = byId(event.WindowsChanged.windows);
    touched = Object.keys(tracked.workspaces);
  } else if (event.WindowOpenedOrChanged) {
    const window = event.WindowOpenedOrChanged.window;
    touched = [tracked.windows[window.id]?.workspace_id, window.workspace_id];
    tracked.windows[window.id] = window;
  } else if (event.WindowClosed) {
    touched = [tracked.windows[event.WindowClosed.id]?.workspace_id];
    delete tracked.windows[event.WindowClosed.id];
  } else if (event.WindowLayoutsChanged) {
    const changes = event.WindowLayoutsChanged.changes.filter(([id]) => tracked.windows[id]);
    touched = changes.map(([id, layout]) => Object.assign(tracked.windows[id], { layout }).workspace_id);
  } else {
    return false;
  }
  // Following a workspace again with nothing changed keeps its view, so the rest need not be.
  for (const id of new Set(touched)) if (tracked.workspaces[id]) follow(tracked, tracked.workspaces[id], widthOf(tracked.workspaces[id].output));
  return true;
}

// niri reports no tiled window's place in its view, so the view is followed as niri scrolls by default (gaps taken as none):
// just far enough to show the focused column whole, else left-aligned to one wider than it; kept beside the focused window's column.
function follow(tracked, workspace, width) {
  const columns = columnsOf(tracked.windows, workspace);
  const column = columns.find(column => column.focused);
  if (!column || !width) return;
  const was = viewOf(tracked, workspace, columns) ?? column.x;
  const left = column.width >= width ? column.x
    : was <= column.x && column.x + column.width <= was + width ? was
    : Math.abs(was - column.x) <= Math.abs(was + width - column.x - column.width) ? column.x : column.x + column.width - width;
  tracked.views[workspace.id] = { window: workspace.active_window_id, offset: left - column.x };
}

// The view's left edge, from the column it was kept beside; null before it was ever followed.
function viewOf(tracked, workspace, columns) {
  const view = tracked.views[workspace?.id];
  const column = columns.find(column => column.ids.includes(view?.window));
  return column ? column.x + view.offset : null;
}

function byId(list) {
  const items = {};
  for (const item of list) items[item.id] = item;
  return items;
}

// The output's active workspace: its idx, how many columns and which is focused (from 1, else 0), its strip and its neighbours' (strip),
// then its workspaces' dots (dots).
function map(tracked, output, width, limit) {
  const workspaces = Object.values(tracked.workspaces).filter(workspace => workspace.output === output).sort((a, b) => a.idx - b.idx);
  const at = workspaces.findIndex(workspace => workspace.is_active);
  if (at < 0) return null;
  const columns = columnsOf(tracked.windows, workspaces[at]);
  const shown = workspace => {
    const columns = columnsOf(tracked.windows, workspace);
    return strip(columns, viewOf(tracked, workspace, columns) ?? 0, width);
  };
  return {
    index: workspaces[at].idx,
    count: columns.length,
    focused: columns.findIndex(column => column.focused) + 1,
    active: shown(workspaces[at]),
    above: shown(workspaces[at - 1]),
    below: shown(workspaces[at + 1]),
    workspaces: dots(workspaces.length, at, limit)
  };
}

// As wide as its widest window, focused while it holds its workspace's active one; a floating window is in none.
function columnsOf(windows, workspace) {
  const columns = [];
  for (const window of Object.values(windows)) {
    const position = window.layout?.pos_in_scrolling_layout;
    if (!position || window.workspace_id !== workspace?.id) continue;
    const was = columns[position[0] - 1];
    columns[position[0] - 1] = {
      width: Math.max(Math.round(window.layout.tile_size[0]), was?.width ?? 0),
      focused: window.id === workspace.active_window_id || !!was?.focused,
      ids: [...was?.ids ?? [], window.id]
    };
  }
  // Holes appear for a moment while windows move between columns. Each starts where the one before it ends (x).
  let x = 0;
  return Array.from(columns).filter(column => column).map(column => Object.assign(column, { x: (x += column.width) - column.width }));
}

// The columns in a view from `left` as wide as `width`, and one each side, as niri's strip has no end; whether more lie before or after.
function strip(columns, left, width) {
  const seen = columns.map((column, index) => column.x < left + width && column.x + column.width > left ? index : -1).filter(index => index >= 0);
  const start = Math.max(0, (seen[0] ?? 0) - 1);
  const end = Math.min(columns.length, (seen[seen.length - 1] ?? -1) + 2);
  return { columns: columns.slice(start, end).map(column => ({ width: column.width, focused: column.focused })), before: start > 0, after: end < columns.length };
}

// At most `limit` of `count` workspaces around the active one (at, from 0): how many, which is active among them, and whether more lie above or below.
function dots(count, at, limit) {
  const shown = around(count, at, limit);
  return { count: Math.min(count, limit), active: at - shown.start, before: shown.before, after: shown.after };
}

// Where `limit` of `length` items start, `at` centred where it can be, and whether any lie before or after them.
function around(length, at, limit) {
  const start = Math.max(0, Math.min(at - Math.floor(limit / 2), length - limit));
  return { start, before: start > 0, after: start + limit < length };
}

// Where the strips' columns (by name, each its columns' widths on a screen `screen` wide) draw in a map `width` wide: a peek `peek` wide at each
// edge, then, `gap` apart, the columns left-aligned, a screen-wide one `unit` wide, all scaled alike to fit; in whole physical pixels at `ratio`.
// The ghost is where a screen-wide column would draw: room for a window.
function layout({ strips, screen, width, unit, peek, gap, ratio }) {
  const start = peek + gap;
  const end = width - start;
  const fit = Math.min(...Object.values(strips).map(widths => (end - start - gap * (widths.length - 1)) / Math.max(1, widths.reduce((sum, w) => sum + w, 0))));
  const scale = Math.min(unit / Math.max(1, screen), fit);
  const place = widths => {
    let x = start;
    return widths.map(w => {
      const at = Math.min(x, end);
      const size = Math.min(Math.max(gap, snap(w * scale, ratio)), end - at);
      x = at + size + gap;
      return { x: at, width: size };
    });
  };
  const placed = {};
  for (const name in strips) placed[name] = place(strips[name]);
  return { width, peeks: [0, width - peek], strips: placed, ghost: place([screen])[0] };
}

// A size or place to whole physical pixels, at the window's ratio of physical to logical.
function snap(size, ratio) {
  return Math.round(size * ratio) / ratio;
}

function tooltip(map) {
  return "Workspace " + map.index + (map.focused ? ", column " + map.focused + " of " + map.count : "");
}
