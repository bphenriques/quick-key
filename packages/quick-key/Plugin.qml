import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import qs.ui
import "services/stateline.js" as Line

// See docs/src/plugins.md.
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
  // So its first value is state, not a change; at once without a source.
  readonly property bool ready: !settings.watch && !settings.read && !settings.file || Object.keys(source.state).length > 0

  property string icon: state.icon ?? settings.icon
  property string text: state.text ?? ""
  property string detail: state.detail ?? ""
  property bool active: state.active ?? false
  // Its status's hover text, in place of the one a bar or a row gives it.
  property string tooltip: state.tooltip ?? ""
  // From the line's `class`; unset, its phase's, else lit by active.
  property string tone: Line.tone(state)
  property string phase: Phase.of(state.phase)
  property string error: state.error ?? ""
  property string empty: state.empty ?? ""
  property var glyphs: state.glyphs ?? []
  property var fields: state.fields ?? ({})
  property var fieldTones: state.fieldTones ?? ({})
  // 0 to 1 from the line's `percentage` (0 to 100), drawn as a meter; below 0, none.
  property real meter: typeof state.percentage === "number" && isFinite(state.percentage) ? Math.min(Math.max(state.percentage, 0), 100) / 100 : -1
  property string shortcut: settings.shortcut
  // From startVisit (InputModel) to endVisit.
  readonly property bool watched: internal.watched
  // Its input is the one the menu shows on screen (InputModel.settle): not another island's, nor one under a panel.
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
  // Its fields in docs/src/plugins.md; null before the first.
  property var turn: null
  readonly property bool busy: phase === "working" || phase === "blocked"

  property var items: state.items ?? []
  onItemsChanged: warnRenamed()
  property var actions: ({})
  property var words: ({})

  // A source read on demand is read again once the command ends, so the change shows at once.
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

  // Each { key, what, shows, run }; with `input`, also offered by an input giving it text, while it shows a turn and the bar leaves it free.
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

  // `name`, or `name id` for an action with choices; "" once run, else why not.
  function callAction(call) {
    const [name, id = ""] = call.trim().split(/\s+/);
    const action = actions[name];
    if (action?.choices) {
      const ids = Array.from(action.choices()).map(choice => choice.id);
      if (!ids.includes(id)) return (id ? "no such choice: " + id : name + " needs a choice") + "; one of " + ids.join(", ");
      if (action.available([])) action.choose(id);
    } else if (id) {
      return name + " takes no choice";
    } else if (action?.run && action.available([])) {
      action.run(false, [], null);
    }
    return "";
  }

  // The line's own fields win over the look; static items light by `value` (else `alt`) and dim unless in `enabled`.
  function compose(line) {
    const value = Line.value(line);
    const fixed = Array.from(settings.items);
    const item = fixed.find(item => item.id === value);
    const look = value === undefined ? {} : settings.show[value] ?? (item ? { icon: item.icon ?? "", text: item.desc ?? item.id } : { text: value });
    const enabled = line.enabled ? Array.from(line.enabled) : null;
    const items = fixed.length ? fixed.map(item => Object.assign({}, item, { active: item.id === value, enabled: !enabled || enabled.includes(item.id) })) : line.items;
    return Object.assign({}, look, line, value !== undefined ? { value } : {}, items ? { items } : {});
  }

  // So the shell parses none.
  function commandLine(shell, ...args) {
    return Commands.line(shell, ...args);
  }

  function exec(shell, ...args) {
    Commands.run(shell, ...args);
  }

  // Unset, it fails as sh finding no command would (127). Given `input`, the command reads it on stdin.
  function call(shell, args, then, input) {
    if (!shell) {
      if (then) then(127, "");
      return;
    }
    job.createObject(root, { then: then ?? null, input: input ?? "" }).exec(commandLine(shell, ...args));
  }

  Component {
    id: job

    CommandProcess {
      id: process
      property var then
      // Dropped once written, which closes stdin, so the command sees its end.
      property string input
      stdinEnabled: input !== ""
      onStarted: {
        if (!input) return;
        write(input);
        input = "";
      }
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
    onStateChanged: root.warnRenamed()
  }

  // The check cannot see a state line or items, so one still sending tone is told once; whether it warned. Dropped at the next release that is not a beta.
  function warnRenamed() {
    if (internal.warned || !Line.renamed(source.state, items)) return false;
    internal.warned = true;
    console.warn("plugin", name + ": tone is now class, alert now critical");
    return true;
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

    // Runs one of its actions by name, as an entry naming it does; one with choices takes the id after it (`sort priority`). What was refused, if any.
    function action(call: string): string {
      return root.callAction(call);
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
