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
  // Given a title and a text, tells of an answer while the panel is hidden, replacing the last tagged {name} (the plugin's, quoted); printing `default` shows it.
  property string notify: "notify-send --app-name=\"$1\" --action=default=Open --hint=string:x-dunst-stack-tag:{name} --"
  // Given imageSize and a folder, writes the clipboard's image (PNG, JPEG or WebP) there, shrunk to fit that square, as <sha256>.<ext> and a <sha256>.t.jpg
  // thumbnail, printing `sha256 mime bytes width height`, then the base64 on a line; nothing, exiting 0, with none. Given `-` and its type, the image is the base64
  // on stdin, kept as is, and only the line is printed. Given `sweep` and hashes, it deletes the folder's files those do not name. It ends in `:` for the arguments.
  property string image: "mkdir -p \"$2\" && cd \"$2\" || exit 1; if [ \"$3\" = sweep ]; then shift 3; for f in *; do [ -e \"$f\" ] || continue; case \" $* \" in *\" ${f%%.*} \"*) ;; *) rm -f -- \"$f\" ;; esac; done; exit; fi; f=$(mktemp ./.XXXXXX) || exit 1; trap 'rm -f \"$f\"' EXIT; if [ \"$3\" ]; then t=$(echo \"$4\" | grep -xE 'image/(png|jpeg|webp)') || exit 1; base64 -d; else t=$(wl-paste --list-types | grep -m1 -xE 'image/(png|jpeg|webp)') || exit 0; wl-paste --type \"$t\" | magick \"${t#image/}:-\" -auto-orient -strip -resize \"$1x$1>\" \"${t#image/}:-\"; fi > \"$f\" && [ -s \"$f\" ] || exit 1; m=${t#image/}; s=$(sha256sum < \"$f\") && s=${s%% *} && i=$(magick identify -format '%w %h' \"$m:$f[0]\") || exit 1; mv -f \"$f\" \"$s.$m\"; [ -e \"$s.t.jpg\" ] || magick \"$m:$s.$m[0]\" -thumbnail '256x256>' \"$s.t.jpg\"; echo \"$s $t $(wc -c < \"$s.$m\") $i\"; [ \"$3\" ] || base64 -w0 \"$s.$m\"; :"
  // Pixels the longest side of an image is shrunk to before it is sent; models scale larger ones down anyway (Claude to 1568).
  property int imageSize: 1568
  readonly property var ranges: ({ imageSize: [256, 4096] })
  // Given the session, opens it in a terminal.
  property string open
  // Given a sent image's file, opens it.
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
