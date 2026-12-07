import QtQuick
import QtTest
import "niri.js" as Niri

// niri's events and replies as it sends them, and what the shell keeps of each.
TestCase {
  name: "niri"

  readonly property var start: ({ on: "", focused: null })

  function workspaces(focusedId) {
    return {
      WorkspacesChanged: {
        workspaces: [
          { id: 1, idx: 1, name: null, output: "eDP-1", is_urgent: false, is_active: true, is_focused: focusedId === 1, active_window_id: 4 },
          { id: 2, idx: 2, name: null, output: "eDP-1", is_urgent: false, is_active: false, is_focused: false, active_window_id: null },
          { id: 3, idx: 1, name: "web", output: "DP-1", is_urgent: false, is_active: true, is_focused: focusedId === 3, active_window_id: 7 }
        ]
      }
    };
  }

  function test_layouts() {
    compare(Niri.handle(start, { KeyboardLayoutsChanged: { keyboard_layouts: { names: ["English (US)", "Portuguese"], current_idx: 1 } } }), { layouts: ["English (US)", "Portuguese"], layoutIndex: 1 });
    compare(Niri.handle(start, { KeyboardLayoutSwitched: { idx: 0 } }), { layoutIndex: 0 });
  }

  function test_workspaces() {
    const first = Niri.handle(start, workspaces(3));
    compare(first, { outputs: { 1: "eDP-1", 2: "eDP-1", 3: "DP-1" }, focused: 3, on: "DP-1,eDP-1" });
    compare(Niri.focusedOutput(first.outputs, first.focused), "DP-1");
    // The same outputs hold workspaces: none turned on or off.
    compare(Niri.handle({ on: "DP-1,eDP-1", focused: 3 }, workspaces(1)), { outputs: { 1: "eDP-1", 2: "eDP-1", 3: "DP-1" }, focused: 1 });
    // None focused, as while a layer holds the keyboard: the last one stays.
    compare(Niri.handle({ on: "DP-1,eDP-1", focused: 3 }, workspaces(0)).focused, 3);
    compare(Niri.handle({ on: "DP-1,eDP-1", focused: 3 }, { WorkspacesChanged: { workspaces: [{ id: 1, output: "eDP-1", is_focused: true }] } }).on, "eDP-1");
  }

  function test_focus() {
    compare(Niri.handle(start, { WorkspaceActivated: { id: 2, focused: true } }), { focused: 2 });
    compare(Niri.handle(start, { WorkspaceActivated: { id: 3, focused: false } }), {});
    compare(Niri.handle(start, { WindowFocusChanged: { id: 7 } }), {});
    compare(Niri.focusedOutput({ 1: "eDP-1" }, 2), "");
    compare(Niri.focusedOutput({}, null), "");
  }

  function test_outputs() {
    const reply = {
      Outputs: {
        "eDP-1": { name: "eDP-1", make: "BOE", model: "0x095F", serial: null, physical_size: [300, 190], current_mode: 0, vrr_supported: false, vrr_enabled: false, logical: { x: 0, y: 0, width: 1536, height: 960, scale: 1.25, transform: "Normal" } },
        "DP-1": { name: "DP-1", make: "Dell Inc.", model: "DELL U2723QE", serial: "7XK4P83", physical_size: [600, 340], current_mode: null, vrr_supported: false, vrr_enabled: false, logical: null }
      }
    };
    compare(Niri.outputs(reply), {
      connected: ["eDP-1", "BOE 0x095F Unknown", "DP-1", "Dell Inc. DELL U2723QE 7XK4P83"],
      enabled: ["eDP-1", "BOE 0x095F Unknown"]
    });
    compare(Niri.outputs({ Outputs: {} }), { connected: [], enabled: [] });
  }
}
