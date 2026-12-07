import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import qs.ui

// The root of every plugin (see docs/src/plugins.md).
Scope {
  id: root

  // Set by the shell, as is `folder`.
  property string name
  readonly property string title: settings.title || name
  required property PluginSettings settings
  property string folder
  property list<string> views: []

  // The source's last line with `show` (else the matching static item) applied; {} without one.
  readonly property var state: compose(source.state)
  // Its source has reported, so its first value is state, not a change; at once without a source.
  readonly property bool ready: !settings.watch && !settings.read && !settings.file || Object.keys(source.state).length > 0

  property string icon: state.icon ?? settings.icon
  property string text: state.text ?? ""
  property string detail: state.detail ?? ""
  property bool active: state.active ?? false
  // Unset, its phase's, else lit by active.
  property string tone: state.tone ?? ""
  property string phase: Phase.of(state.phase)
  property string error: state.error ?? ""
  property string empty: state.empty ?? ""
  property var glyphs: state.glyphs ?? []
  property var fields: state.fields ?? ({})
  property var fieldTones: state.fieldTones ?? ({})
  property string shortcut: settings.shortcut
  // From startVisit (InputModel) to endVisit.
  readonly property bool watched: internal.watched
  // While watched, its input is the one the menu shows on screen (InputModel.settle): not another island's, nor one under a panel.
  readonly property bool displayed: internal.displayed
  signal visitEnded

  function startVisit() {
    internal.watched = true;
  }

  function display(shown) {
    internal.displayed = shown;
  }

  function endVisit() {
    internal.watched = false;
    internal.displayed = false;
    visitEnded();
  }
  // As the menu draws it (Exchange), its fields in docs/src/plugins.md; null before the first.
  property var turn: null
  readonly property bool busy: phase === "working" || phase === "blocked"

  property var items: state.items ?? []
  property var actions: ({})
  property var words: ({})

  // A source read on demand is read again once the click's command ends, so the change shows at once.
  function activate() {
    if (settings.read) call(settings.activate, [], () => refresh());
    else exec(settings.activate);
  }

  function press(path) {
    return false;
  }

  function select(id) {}

  function run(id, key) {}

  function submit(text, after, context) {
    console.warn(name + ": takes no text, so the input keeps it");
    return false;
  }

  // Keys of its own surfaces, each { key, what, shows, run }; one with `input` is also offered by an input giving it text, while it shows a turn and the bar leaves the key free.
  property var keys: []

  property bool recalls: false

  function recall() {
    return false;
  }

  function expand() {
    return false;
  }

  function refresh() {
    source.refresh();
  }

  // The line's own fields win over the look; static items light by `value` and dim unless in `enabled`.
  function compose(line) {
    const value = line.value == null ? undefined : String(line.value);
    const fixed = Array.from(settings.items);
    const item = fixed.find(item => item.id === value);
    const look = value === undefined ? {} : settings.show[value] ?? (item ? { icon: item.icon ?? "", text: item.desc ?? item.id } : { text: value });
    const enabled = line.enabled ? Array.from(line.enabled) : null;
    const items = fixed.length ? fixed.map(item => Object.assign({}, item, { active: item.id === value, enabled: !enabled || enabled.includes(item.id) })) : line.items;
    return Object.assign({}, look, line, items ? { items } : {});
  }

  // Arguments as $1, $2... so the shell parses none.
  function commandLine(shell, ...args) {
    return Commands.line(shell, ...args);
  }

  function exec(shell, ...args) {
    Commands.run(shell, ...args);
  }

  // Unset, it fails as sh finding no command would (127).
  function call(shell, args, then) {
    if (!shell) {
      if (then) then(127, "");
      return;
    }
    job.createObject(root, { then: then ?? null }).exec(commandLine(shell, ...args));
  }

  Component {
    id: job

    CommandProcess {
      id: process
      property var then
      stdout: StdioCollector {
        id: output
      }
      onExited: code => {
        if (process.then) process.then(code, output.text);
        process.destroy();
      }
    }
  }

  Component.onCompleted: {
    for (const file of views) {
      const component = Qt.createComponent(folder + file);
      if (!component.createObject(root, { plugin: root })) console.warn("plugin", name + ":", file, "not created:", component.errorString());
    }
  }

  CommandState {
    id: source
    watch: root.settings.watch
    read: root.settings.read
    file: root.settings.file
    // The check cannot see a state line, so one naming a field by its old name is told once what to write instead.
    onStateChanged: {
      const old = root.renamed(state);
      if (internal.warned || !old.length) return;
      internal.warned = true;
      console.warn("plugin", root.name + ": its state line sets", old.join(" and "));
    }
  }

  function renamed(line) {
    return (line.glyph !== undefined ? ["glyph, now icon"] : []).concat(Array.from(line.items ?? []).some(item => item?.label !== undefined) ? ["an item's label, now desc"] : []);
  }

  // Each listed plugin, by its name under `plugins`.
  IpcHandler {
    target: root.name

    // Runs its `activate` command, as clicking its status does.
    function activate(): void {
      root.activate();
    }

    // Runs its `read` command now.
    function refresh(): void {
      root.refresh();
    }

    // Runs one of its actions by name, as an entry naming it does.
    function action(name: string): void {
      const action = root.actions[name];
      if (action?.available([])) action.run(false, [], null);
    }

    // Runs a key path on its own surface, as `menu press` does on the menu.
    function press(path: string): void {
      root.press(path);
    }
  }

  QtObject {
    id: internal
    property bool watched: false
    property bool displayed: false
    property bool warned: false
  }
}
