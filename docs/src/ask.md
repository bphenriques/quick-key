# Ask

A panel to ask an agent something without leaving what you are doing.

![Ask: the question as a bubble on the right, the answer on the left, the prompt under them and the keys on the bar](images/ask.png)

The panel opens where the menu does, in the same frame, and opening either closes the other. Its prompt sits under the conversation and names who it asks, until a turn says what `RET` does next. Its keys sit in the bar beside the top level's statuses.

## The agent

`ask` is the agent: a command speaking [ACP](https://agentclientprotocol.com) on its stdio.

```nix
# An agent on another machine, its stdio over SSH; a sync after any tool that writes the agenda.
plugins.ask = { ask = "ssh host hermes-acp"; cwd = "/srv/agent"; toolMatch = "^mcp__agenda__(?!list_)"; toolRun = "calendar-sync"; };

# Claude, through Zed's ACP adapter (untested); `open` resumes its session in a terminal.
plugins.ask = { title = "Claude"; ask = "claude-agent-acp"; open = "foot claude --resume"; };
```

The agent starts with the first turn and stays for the next, so a turn skips its start and its session's loading. After `idle` minutes without a turn it stops, and the next turn starts it again.

An agent sees an ACP client as a code editor unless told otherwise, so an assistant may reach for a terminal and files. Give its ACP sessions the tools and brief it has elsewhere (with Hermes, `platform_toolsets.acp` and `agent.coding_context`).

| Tested with | Version |
|---|---|
| ACP | protocol v1 |
| Hermes Agent (`hermes-acp`) | 0.22.7 |

Other ACP agents (Claude through `claude-agent-acp`, Codex through `codex-acp`, Gemini CLI, OpenCode, Goose) speak the same protocol and are untested here.

## A turn

- A turn resumes the session (`session/resume`, else `session/load`), or starts one and says so when the old one is gone.
- The answer streams in as Markdown, ACP's text format and the one text the shell renders rich. The conversation renders it, fetching nothing and running no HTML: an image shows as its alt text. The menu's island shows it plain.
- Approvals are the agent's permission requests, shown one at a time.
- Stopping cancels the turn. An agent still answering two seconds later is stopped, and the next turn waits for it.
- A failure ends the turn in alert, saying why ("Sign in to … first", the agent's own error). The agent's stderr goes to the journal.

## Keys

- `RET` sends. `C-S-RET` sends and hides the panel, the answer arriving as a notification. `S-RET` breaks the line.
- `ESC` clears the prompt, then steps back: to the menu that opened the panel, else hiding it, as a click beside it does. The conversation is kept.
- `C-c` stops the run, cancelling what it waits to be allowed, and keeps what it had answered so far. Leaving never stops it.
- `C-y` allows an approval once and `C-n` denies it, the run going on. Neither answers for good: an agent offering only that hears the request cancelled. Each stays in the conversation as a dim line.
- `C-l` starts a new conversation, `C-o` moves it to a terminal, and `C-r`, before the first turn, lists past conversations.
- `C-t`, with two agents or more, opens another in this one's place ([Several agents](#several-agents)).
- `C-C` (Shift with `C-c`, as terminals copy) copies the last answer, as a click on its copy glyph does; the glyph shows a check until the next key or turn.
- `C-v` attaches the clipboard's image to the next turn, `C-V` drops the last one, and `C-i` opens the newest turn's first image ([Images](#images)). While one is attached the bar shows the pair as `C-v/V image`. Text pastes as ever.
- `PgUp` and `PgDn` scroll the conversation.
- `C-?` lists the rest in the conversation's place: `?` with Ctrl, since the prompt has the keys. Any key closes the list.

The prompt keeps the keys throughout, and the bar shows only those that act now. The plugin's `legend` setting names keys of the `C-?` list to show in the bar too (`[ "Page_Up" "Page_Down" ]`).

## Images

`C-v` attaches the clipboard's image when the clipboard holds no text, and again adds another, up to 8 a turn ("8 images at most"). The prompt names them on its right with their size together (`Image 1.2 MB · Qwen`, `3 images 2.9 MB · Qwen`), `Image...` while the image command reads one (`RET` sends nothing meanwhile), `Image failed` if it fails, and `No image in the clipboard` if there is none. That column keeps its widest while there is a draft, so the draft never re-wraps. The turn sends them after its text, in the order attached, or alone. `C-V` drops the last, `ESC` drops all with the draft, and a failed turn puts them back with its prompt.

- The key shows while the agent may take images: before it starts, then only if it says it does (ACP's `promptCapabilities.image`). For one that does not, `C-v` says so ("Qwen takes no images"), and a turn carrying an image attached before it started fails with the same words, its prompt put back without the images. A model that cannot read images fails the turn with the agent's own error.
- The `image` command writes the clipboard's image to a folder by its hash, with a thumbnail. The default, `sh` running the plugin's `image.sh`, takes a PNG, JPEG or WebP from `wl-paste` and shrinks it with ImageMagick to `imageSize` pixels a side (1568, the size Claude scales a larger image down to), upright and stripped of its metadata, a photo's location included. The module puts both tools on the shell's `PATH`, and `xdg-open` too, once a plugin is Ask.
- A sent image shows as a thumbnail under its question, four lines tall. A click on one opens it with the `view` command, given its file (`xdg-open` by default), as `C-i` does the newest turn's first, shown on the bar while the conversation has images.
- An image the agent sends, in its answer or in a tool's result (omp's `generate_image`), is written the same way, as it was made. It shows as a thumbnail under the answer's text, in the order it came, once however often it is sent. The turn ends once its images are written; `C-c` ends it sooner, keeping the answer, its images showing once written. Its file is kept, swept and opened as a sent image's, and `C-i` opens a turn's question's image before its answer's.
- The conversation keeps only an image's file name: the files sit in `$XDG_RUNTIME_DIR/quick-key/<shell>/<plugin>/`, gone with the session, and the image's data is dropped once its turn ends. Files no exchange or attached image names are swept as the shell starts, on `C-l`, and once another conversation loads, unless `C-v` is reading an image.
- A resumed conversation shows the images the agent replays with it, each written by the `image` command and its data then dropped; one already there costs nothing. One replayed without its data (omp keeps its own in a blob store, whatever `--session-dir` says) or of a type other than PNG, JPEG or WebP shows as a dim line, `Image (not kept)`.

## Answers while the panel is hidden

An answer that comes while the panel is hidden arrives as a notification, unless the menu shows it above the input that sent it. A pinned level taking the cursor, or a panel covering the menu, hides that input, so the answer is notified then. It is read once the input shows it again, within the visit that sent it.

In the `notify` command, `{image}` is the file of the answer's first image, empty when it has none. With notify-send, `--hint=string:image-path:{image}` shows that image in the notification.

```nix
plugins.ask.notify = ''notify-send --app-name="$1" --action=default=Open --hint=string:x-dunst-stack-tag:{name} --hint=string:image-path:{image} --'';
```

## From an input

A level's `input` may hand Ask its text (see [Input](menu.md#input)).

- A question from an input starts a new conversation, as a quick-entry window does. The one it leaves stays in the agent's own list.
- The input takes `C-r` too, and `C-l` while it shows an answer. The next question then starts afresh, on an island back to one line, without closing the menu.
- `menu.input` takes `C-t` too, with two agents or more, asking the next from then on, the unsent text kept ([Several agents](#several-agents)). A level's input keeps the agent it names, whose tools that level needs.
- To ask from a key, bind `menu press Tab`: the menu opens with its input focused.

Ask's status shows its glyph only while it has something to report: a run, an unread answer, an approval waiting on you.

## History

History is the agent's own list of conversations (ACP's `session/list`, in `cwd`), in its order, each with its last activity. It is filtered in the menu, as a shell's reverse search is.

- `RET` resumes one, its history replayed (`session/load`).
- Its own menu (`M-RET`) has `o`, which opens it in a terminal.
- An agent that cannot load them dims them, and one that cannot list them says so.

## Several agents

Two agents are two plugins with `type = "ask"`, each with its own `title`, icons, `cwd` (an absolute path), conversation and history. Each answers whether its panel shows or not, and an input names the one it asks in `plugin`.

```nix
plugins.ask = { title = "Claude"; ask = "claude-agent-acp"; cwd = "/home/me"; shortcut = "Mod+A"; };
plugins.codex = {
  type = "ask"; title = "Codex"; ask = "codex-acp"; cwd = "/home/me/src"; shortcut = "Mod+X";
  icon = "<glyph>"; promptIcon = "<glyph>";
};
menu.bar.right = [ { key = "x"; desc = "Codex"; status = "codex"; } ];
```

Each is opened by name, or from another's panel with `C-t`. The prompt names the agent it asks on its right, whatever it holds, with room for the longest title, so `C-t` moves no text. A compositor key bound to `qs -c quick-key ipc call codex activate` opens it from anywhere, over the other's panel, which `ESC` goes back to. The bar entry opens it from the menu, on `C-x`, and from the other's panel on a click on its glyph, shown while it has something to report. The panel's keys are its own, so `C-x` there does nothing.

`C-t` in a panel opens the next agent in this one's place, in the order of `plugins` (by name, as Nix writes them), past the last to the first, the unsent prompt carried into its own. The bar names the one it opens (`C-t Codex`). With one agent, `C-t` does nothing.

`C-t` in `menu.input` steps the same way, the input's keys naming the next and, last, the one it asks. The choice holds over closing the menu and a reload, as unsent text does, until the next `C-t`; with that agent gone from `plugins`, the input asks its `plugin` again. `{title}` in its `desc` names the one it asks (`Ask {title}...`).

Each tags its notifications with its name, so under dunst one agent's never replaces the other's. Codex's panel is the layer `quick-key-codex` ([Surfaces](compositor.md#surfaces)).

Next: [Compositor](compositor.md) and [niri](niri.md), what the shell asks of the compositor and what to add to it.
