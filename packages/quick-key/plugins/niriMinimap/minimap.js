// niri's events folded into what the minimap draws: an output's active workspace's columns and its neighbours'.

// Into `tracked` ({ workspaces, windows }, each by id); whether it was an event the map follows.
function handle(tracked, event) {
  if (event.WorkspacesChanged) {
    tracked.workspaces = byId(event.WorkspacesChanged.workspaces);
  } else if (event.WorkspaceActivated) {
    const activated = tracked.workspaces[event.WorkspaceActivated.id];
    for (const workspace of Object.values(tracked.workspaces)) if (workspace.output === activated?.output) workspace.is_active = workspace.id === activated.id;
  } else if (event.WorkspaceActiveWindowChanged) {
    const workspace = tracked.workspaces[event.WorkspaceActiveWindowChanged.workspace_id];
    if (workspace) workspace.active_window_id = event.WorkspaceActiveWindowChanged.active_window_id;
  } else if (event.WindowsChanged) {
    tracked.windows = byId(event.WindowsChanged.windows);
  } else if (event.WindowOpenedOrChanged) {
    const window = event.WindowOpenedOrChanged.window;
    tracked.windows[window.id] = window;
  } else if (event.WindowClosed) {
    delete tracked.windows[event.WindowClosed.id];
  } else if (event.WindowLayoutsChanged) {
    for (const [id, layout] of event.WindowLayoutsChanged.changes) if (tracked.windows[id]) tracked.windows[id].layout = layout;
  } else {
    return false;
  }
  return true;
}

function byId(list) {
  const items = {};
  for (const item of list) items[item.id] = item;
  return items;
}

// The output's active workspace: its idx, how many columns and which is focused (from 1, else 0), its strip and its neighbours' (strip),
// then its workspaces' dots (dots).
function map(tracked, output, limit) {
  const workspaces = Object.values(tracked.workspaces).filter(workspace => workspace.output === output).sort((a, b) => a.idx - b.idx);
  const at = workspaces.findIndex(workspace => workspace.is_active);
  if (at < 0) return null;
  const columns = columnsOf(tracked.windows, workspaces[at]);
  return {
    index: workspaces[at].idx,
    count: columns.length,
    focused: columns.findIndex(column => column.focused) + 1,
    active: strip(columns, limit),
    above: strip(columnsOf(tracked.windows, workspaces[at - 1]), limit),
    below: strip(columnsOf(tracked.windows, workspaces[at + 1]), limit),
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
    columns[position[0] - 1] = { width: Math.max(Math.round(window.layout.tile_size[0]), was?.width ?? 0), focused: window.id === workspace.active_window_id || !!was?.focused };
  }
  // Holes appear for a moment while windows move between columns.
  return Array.from(columns).filter(column => column);
}

// At most `limit` columns around the focused one (else the first), as niri's strip has no end, and whether more lie before or after.
function strip(columns, limit) {
  const shown = around(columns.length, Math.max(columns.findIndex(column => column.focused), 0), limit);
  return { columns: columns.slice(shown.start, shown.start + limit), before: shown.before, after: shown.after };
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

function tooltip(map) {
  return "Workspace " + map.index + (map.focused ? ", column " + map.focused + " of " + map.count : "");
}
