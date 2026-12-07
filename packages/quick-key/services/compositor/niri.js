.pragma library

// What one event of niri's stream changes in the state Niri keeps, by field: layouts, layoutIndex, outputs (each workspace's
// output by id), focused (the focused workspace's id) and on (the outputs holding workspaces, joined), set only when one
// turned on or off.
function handle(state, event) {
  if (event.KeyboardLayoutsChanged) {
    const layouts = event.KeyboardLayoutsChanged.keyboard_layouts;
    return { layouts: layouts.names, layoutIndex: layouts.current_idx };
  }
  if (event.KeyboardLayoutSwitched) return { layoutIndex: event.KeyboardLayoutSwitched.idx };
  if (event.WorkspacesChanged) {
    const workspaces = event.WorkspacesChanged.workspaces;
    const outputs = {};
    for (const workspace of workspaces) outputs[workspace.id] = workspace.output;
    const change = { outputs: outputs, focused: workspaces.find(workspace => workspace.is_focused)?.id ?? state.focused };
    const on = [...new Set(workspaces.map(workspace => workspace.output))].sort().join();
    if (on !== state.on) change.on = on;
    return change;
  }
  if (event.WorkspaceActivated?.focused) return { focused: event.WorkspaceActivated.id };
  return {};
}

function focusedOutput(outputs, focused) {
  return outputs[focused] ?? "";
}

// An Outputs reply's outputs connected and those on, each by connector name and by make, model and serial; one that is off has no logical size.
function outputs(reply) {
  const all = Object.entries(reply.Outputs);
  const names = ([name, output]) => [name, `${output.make} ${output.model} ${output.serial ?? "Unknown"}`];
  return { connected: [].concat(...all.map(names)), enabled: [].concat(...all.filter(([, output]) => output.logical).map(names)) };
}
