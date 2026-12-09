# Ask

A panel to ask an agent something without leaving what you are doing.

![Ask: the question as a bubble on the right, the answer on the left, the prompt under them and the keys on the bar](images/ask.png)

The panel opens where the menu does, in the same frame, and opening either closes the other. Its prompt sits under the conversation and names who it asks, until a turn says what `RET` does next. Its keys sit in the bar beside the top level's statuses.

## The agent

`ask` is the agent: a command speaking [ACP](https://agentclientprotocol.com) on its stdio.

```nix
# Claude, through Zed's ACP adapter; `open` resumes its session in a terminal.
plugins.ask = { title = "Claude"; ask = "claude-agent-acp"; open = "foot claude --resume"; };

# An agent on another machine, its stdio over SSH; a sync after any tool that writes the agenda.
plugins.ask = { ask = "ssh host hermes-acp"; cwd = "/srv/agent"; toolMatch = "^mcp__agenda__(?!list_)"; toolRun = "calendar-sync"; };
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
- `C-l` starts a new conversation, `C-o` moves it to a terminal, and `C-r`, between turns, lists past conversations.
- `C-t`, with two agents or more, opens another in this one's place ([Several agents](#several-agents)).
- `C-C` (Shift with `C-c`, as terminals copy) copies the last answer.
- `PgUp` and `PgDn` scroll the conversation.
- `C-?` lists the rest in the conversation's place: `?` with Ctrl, since the prompt has the keys. Any key closes the list.

The prompt keeps the keys throughout, and the bar shows only those that act now. The plugin's `legend` setting names keys of the `C-?` list to show in the bar too (`[ "Page_Up" "Page_Down" ]`).

## Answers while the panel is hidden

An answer that comes while the panel is hidden arrives as a notification, unless the menu shows it above the input that sent it. A pinned level taking the cursor, or a panel covering the menu, hides that input, so the answer is notified then. It is read once the input shows it again, within the visit that sent it.

## From an input

A level's `input` may hand Ask its text (see [Input](menu.md#input)).

- A question from an input starts a new conversation, as a quick-entry window does. The one it leaves stays in the agent's own list.
- The input takes `C-r` too, and `C-l` while it shows an answer. The next question then starts afresh, on an island back to one line, without closing the menu.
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

Each is opened by name, or from another's panel with `C-t`. A compositor key bound to `qs -c quick-key ipc call codex activate` opens it from anywhere, over the other's panel, which `ESC` goes back to. The bar entry opens it from the menu, on `C-x`, and from the other's panel on a click on its glyph, shown while it has something to report. The panel's keys are its own, so `C-x` there does nothing.

`C-t` in a panel lists the agents on digits, the current one marked, in the order of `plugins` (by name, as Nix writes them), so `C-t 2` always opens the same one. A digit opens that agent's panel in this one's place, the unsent prompt carried into its own, and `ESC` goes back. With `cycle = true` on the panel's agent, `C-t` steps to the next instead, past the last to the first, and the bar names it (`C-t Codex`). With one agent, `C-t` does nothing.

Each tags its notifications with its name, so under dunst one agent's never replaces the other's. Codex's panel is the layer `quick-key-codex` ([Surfaces](compositor.md#surfaces)).

Next: [Compositor](compositor.md) and [niri](niri.md), what the shell asks of the compositor and what to add to it.
