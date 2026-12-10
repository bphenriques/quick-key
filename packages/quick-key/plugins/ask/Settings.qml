import qs
import qs.ui

// Ask's agent and commands, each command given its arguments as $1, $2... (docs/src/ask.md).
PluginSettings {
  // Its icon in a bar, so a turn waiting on you shows there too.
  icon: Glyphs.conversation
  // Required: the agent, a command speaking ACP on its stdio, kept running between turns.
  property string ask
  // Where its sessions work, on the agent's machine; unset, $HOME.
  property string cwd
  // Minutes without a turn before the agent is stopped; the next turn starts it again.
  property int idle: 10
  // A tool name pattern (a regular expression): `toolRun` runs once a turn that used a matching tool ends.
  property string toolMatch
  property string toolRun
  // toolMatch compiled once; null when unset or not a pattern, which problems() names.
  readonly property var toolPattern: {
    try {
      return toolMatch ? new RegExp(toolMatch) : null;
    } catch (error) {
      return null;
    }
  }
  // Given a title and a text, tells of an answer while the panel is hidden, replacing the last tagged {name} (the plugin's); printing `default` shows it.
  // {image} is the answer's first image's file, empty without one; both are quoted for the shell.
  property string notify: "notify-send --app-name=\"$1\" --action=default=Open --hint=string:x-dunst-stack-tag:{name} --"
  // Its default, image.sh beside this file, says what each job prints (docs/src/ask.md); a command of your own ends in `:` for the arguments.
  // Given imageSize and a folder, keeps the clipboard's image there by hash; given `-` and a type too, stdin's base64; given `sweep` and hashes, deletes the rest.
  property string image: "sh '" + decodeURIComponent(Qt.resolvedUrl("image.sh").toString().replace(/^file:\/\//, "")) + "'"
  // Pixels the longest side of an image is shrunk to before it is sent; models scale larger ones down anyway (Claude to 1568).
  property int imageSize: 1568
  readonly property var ranges: ({ imageSize: [256, 4096] })
  // Given the session, opens it in a terminal.
  property string open
  // Given an image's file, opens it.
  property string view: "xdg-open"
  // The prompt's icon, its own (the agent's face) over the one every input shares (glyphs.prompt).
  property string promptIcon
  // What the empty prompt says, {title} for the title.
  property string placeholder: "Ask {title}..."
  // The conversation's height, in lines, declared so the panel holds still.
  property int lines: 14
  // Keys its panel lists on `?` to show in its bar too, after the bar's own: ["Page_Up", "Page_Down"].
  property var legend: []

  function problems() {
    return (ask ? [] : ["needs ask, the command it asks"]).concat(toolMatch && !toolPattern ? ["sets toolMatch to what is not a regular expression"] : []);
  }
}
