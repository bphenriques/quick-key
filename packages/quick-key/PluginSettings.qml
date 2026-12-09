import QtQuick

// What every plugin takes in config.json's `plugins.<name>`, beside its `type`; each plugin's Settings.qml adds its own.
QtObject {
  // Its source, at most one set: a command printing a line per change, one run on opening, or a file relative to $XDG_RUNTIME_DIR (docs/src/plugins.md#sources).
  property string watch
  property string read
  property string file
  // Each source value's look, by value: any state line field (icon, text, detail, active, class, phase, a plugin's own), the line's own winning; else shown as text.
  property var show: ({})
  // Its items when they never change, each { id, desc, icon, detail }; the source's `value` names the one in use.
  property var items: []
  // Its compositor key (Mod+N), only a label: shown while Super is held; the binding is the compositor's.
  property string shortcut
  // Its name in tips, prompts and notifications; unset, its name under `plugins`.
  property string title
  // Its icon when its state names none.
  property string icon
  // What a click on it in a bar, or `<name> activate` over IPC, runs.
  property string activate

  // What else is wrong with these settings, Validation prefixing plugins.<name>; bounds go in a readonly `ranges` ({ name: [least, most] })
  // and `choices` ({ name: [values] }) instead, which Validation checks and the reference lists.
  function problems() {
    return [];
  }
}
