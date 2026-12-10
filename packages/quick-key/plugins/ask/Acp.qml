pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io

// An ACP client (agentclientprotocol.com, v1) for one agent on its stdio, one turn at a time, the agent kept until `idle` minutes pass.
Item {
  id: root

  // As `sh -c` runs it; `name` is what the errors call it.
  property var command: []
  property string name
  property string cwd
  property int idle: 10
  // "" until a turn opens one.
  property string session: ""

  property bool canLoad: false
  property bool canList: false
  // ACP's promptCapabilities.image: a turn may carry an image block.
  property bool canImage: false
  // What a turn carrying an image fails with, and C-v says, when canImage is false.
  readonly property string noImages: name + " takes no images"
  // Until then, what it can do (canList, canImage) is not known.
  readonly property bool started: internal.ready

  signal text(string chunk)
  // An image the agent made, an ACP image block, in its answer or a tool's result (omp's generate_image).
  signal image(var content)
  // As the agent replays it: `role` user or agent, a piece of its text or an image, as ACP content blocks.
  signal history(string role, var content)
  signal tool(string title)
  signal restarted
  signal permission(string title)
  // `answered` (`stopped` when cancelled), else the `error` the user reads.
  signal ended(var outcome)

  QtObject {
    id: internal

    property bool ready: false
    property bool canResume: false
    readonly property int authRequired: -32000
    // The words a turn ends with, by its stop reason.
    readonly property var reasons: ({ cancelled: "Stopped", max_turn_requests: "Stopped after too many steps", refusal: "Refused to answer" })
    property var waiters: null
    property string opened: ""
    property bool replaying: false
    property int tickets: 0
    property int current: 0
    property bool done: true
    // 0 for none; while a cancelled one is unanswered, the next work waits in `queued`.
    property int prompting: 0
    property var queued: null
    property bool spoke: false
    // Answered in order, the first one shown.
    property var asking: []
    property string complaint: ""
    property int nextId: 1
    property var pending: ({})

    function stop() {
      process.running = false;
    }
  }

  // `blocks` are ACP content blocks.
  function turn(blocks) {
    const live = begin();
    settled(() => connect(() => live() && open(live, () => ask(live, blocks)), why => live() && fail(why)));
  }

  // Between turns: its history replayed through `history`, then `ended` with `loaded`.
  function load(id) {
    if (!internal.done) return;
    session = id;
    // Even when open here already, as one just cleared still is, so its history replays.
    internal.opened = "";
    const live = begin();
    settled(() => {
      internal.replaying = true;
      connect(() => live() && open(live, () => end({ loaded: true })), why => live() && fail(why));
    });
  }

  // Every page, in its order: then([{ sessionId, title, updatedAt }]), else then(null, why).
  function list(then) {
    connect(() => {
      if (!canList) return then(null, name + " keeps no list of conversations");
      const page = (cursor, sessions) => request("session/list", { cwd: cwd, cursor: cursor }, (error, result) => {
        const all = error ? null : sessions.concat(Array.from(result.sessions ?? []));
        if (all && result.nextCursor && result.nextCursor !== cursor) return page(result.nextCursor, all);
        if (internal.done) idleTimer.restart();
        then(all, error?.message ?? "");
      });
      page(undefined, []);
    }, why => then(null, why));
  }

  // The first request, once and never for good: true when the agent offered that, else it hears the request cancelled.
  function answer(allowed) {
    const asked = internal.asking.shift();
    if (!asked) return false;
    const option = asked.options.find(offered => offered.kind === (allowed ? "allow_once" : "reject_once"));
    respond(asked.id, { outcome: option ? { outcome: "selected", optionId: option.optionId } : { outcome: "cancelled" } });
    if (internal.asking.length > 0) permission(internal.asking[0].title);
    return !!option;
  }

  // The agent hears a cancel, and is stopped if it still answers two seconds later.
  function cancel() {
    if (internal.done) return;
    for (const asked of internal.asking) respond(asked.id, { outcome: { outcome: "cancelled" } });
    internal.asking = [];
    if (internal.queued) internal.queued = null;
    else if (internal.prompting) {
      notify("session/cancel", { sessionId: session });
      cancelling.restart();
    } else internal.stop();
    end({ stopped: true });
  }

  // The one under way from now: `live()`, for its callbacks, is false once another begins or it ends.
  function begin() {
    const ticket = internal.current = ++internal.tickets;
    internal.done = false;
    internal.spoke = false;
    idleTimer.stop();
    return () => ticket === internal.current && !internal.done;
  }

  function end(outcome) {
    if (internal.done) return;
    internal.done = true;
    internal.replaying = false;
    internal.asking = [];
    idleTimer.restart();
    ended(outcome);
  }

  function fail(message) {
    end({ error: message });
  }

  function refusal(error) {
    return error.code === internal.authRequired ? "Sign in to " + name + " first" : error.message;
  }

  // Once a cancelled turn has answered, so its last words land in neither.
  function settled(go) {
    if (internal.prompting) internal.queued = go;
    else go();
  }

  // Once for every caller waiting meanwhile: each hears `then()`, or `failed(why)`.
  function connect(then, failed) {
    if (internal.ready) return then();
    if (internal.waiters) return internal.waiters.push({ then, failed });
    internal.waiters = [{ then, failed }];
    if (!process.running) {
      internal.complaint = "";
      process.command = command;
      process.running = true;
    }
    request("initialize", { protocolVersion: 1, clientCapabilities: { fs: { readTextFile: false, writeTextFile: false }, terminal: false }, clientInfo: { name: "quick-key", version: "1" } }, (error, result) => {
      const queued = internal.waiters;
      internal.waiters = null;
      const problem = error ? error.message : result.protocolVersion !== 1 ? name + " speaks ACP v" + result.protocolVersion + ", quick-key v1" : "";
      if (!problem) {
        internal.ready = true;
        canLoad = !!result.agentCapabilities?.loadSession;
        internal.canResume = !!result.agentCapabilities?.sessionCapabilities?.resume;
        canList = !!result.agentCapabilities?.sessionCapabilities?.list;
        canImage = !!result.agentCapabilities?.promptCapabilities?.image;
      }
      for (const waiter of queued) problem ? waiter.failed(problem) : waiter.then();
    });
  }

  // Open here already, else resumed (loaded, for its history), else new, saying so when the old one is gone.
  function open(live, then) {
    if (session && internal.opened === session) return then();
    const use = id => {
      session = internal.opened = id;
      then();
    };
    const fresh = replaced => request("session/new", { cwd: cwd, mcpServers: [] }, (error, result) => {
      if (!live()) return;
      if (error) return fail(refusal(error));
      if (replaced) restarted();
      use(result.sessionId);
    });
    const method = internal.canResume && !internal.replaying ? "session/resume" : canLoad ? "session/load" : "";
    if (!session || !method) return fresh(!!session);
    request(method, { sessionId: session, cwd: cwd, mcpServers: [] }, error => {
      if (!live()) return;
      // Loading for its history, a new conversation would pass for the one asked for.
      if (error?.code === internal.authRequired || error && internal.replaying) return fail(refusal(error));
      if (error) return fresh(true);
      use(session);
    });
  }

  function ask(live, blocks) {
    // ACP has the client send only what the agent declared.
    if (!canImage && blocks.some(block => block.type === "image")) return fail(noImages);
    internal.prompting = internal.current;
    request("session/prompt", { sessionId: session, prompt: blocks }, (error, result) => {
      internal.prompting = 0;
      cancelling.stop();
      const queued = internal.queued;
      internal.queued = null;
      if (queued) return Qt.callLater(queued);
      if (!live()) return;
      if (error) return fail(error.message);
      const reason = result.stopReason;
      if (reason === "end_turn" || (reason === "max_tokens" && internal.spoke)) return internal.spoke ? end({ answered: true }) : fail(name + " answered with nothing");
      end({ stopped: reason === "cancelled", error: internal.reasons[reason] ?? "Stopped: " + reason });
    });
  }

  function receive(message) {
    if (message.method === "session/update") {
      const update = message.params.update;
      const role = { user_message_chunk: "user", agent_message_chunk: "agent" }[update.sessionUpdate];
      // In a message, or in a tool's result, which is the agent's.
      const tooled = ["tool_call", "tool_call_update"].includes(update.sessionUpdate) ? Array.from(update.content ?? []).map(item => item.content) : [];
      const images = (role ? [update.content] : tooled).filter(block => block?.type === "image");
      // A load replays the history, which only `load` asked for; a turn's own answer is its own.
      if (internal.replaying) {
        if (role && update.content?.type === "text") history(role, update.content);
        for (const block of images) history(role || "agent", block);
        return;
      }
      if (internal.prompting !== internal.current || internal.done) return;
      for (const block of role === "user" ? [] : images) {
        internal.spoke = true;
        image(block);
      }
      if (update.sessionUpdate === "agent_message_chunk" && update.content?.type === "text") {
        internal.spoke = true;
        text(update.content.text);
      } else if (update.sessionUpdate === "tool_call") tool(update.title ?? "");
    } else if (message.method === "session/request_permission") {
      if (internal.prompting !== internal.current || internal.done) return respond(message.id, { outcome: { outcome: "cancelled" } });
      const title = message.params.toolCall?.title || "an action";
      internal.asking.push({ id: message.id, options: message.params.options ?? [], title: title });
      if (internal.asking.length === 1) permission(title);
    } else if (message.method && message.id !== undefined) {
      // A request this client said it does not serve (files, terminals).
      write({ jsonrpc: "2.0", id: message.id, error: { code: -32601, message: "Method not found" } });
    } else {
      const reply = internal.pending[message.id];
      delete internal.pending[message.id];
      if (reply) reply(message.error ?? null, message.result ?? null);
    }
  }

  function request(method, params, reply) {
    const id = internal.nextId++;
    internal.pending[id] = reply;
    write({ jsonrpc: "2.0", id: id, method: method, params: params });
  }

  function notify(method, params) {
    write({ jsonrpc: "2.0", method: method, params: params });
  }

  function respond(id, result) {
    write({ jsonrpc: "2.0", id: id, result: result });
  }

  function write(message) {
    process.write(JSON.stringify(message) + "\n");
  }

  Timer {
    id: idleTimer
    interval: root.idle * 60000
    onTriggered: if (internal.done) internal.stop()
  }

  Timer {
    id: cancelling
    interval: 2000
    onTriggered: if (internal.prompting) internal.stop()
  }

  Process {
    id: process
    stdinEnabled: true

    stdout: SplitParser {
      onRead: line => {
        let message;
        try {
          message = JSON.parse(line);
        } catch (error) {
          return console.warn("acp: not JSON, ignored:", line);
        }
        root.receive(message);
      }
    }

    // So its own account of a failure is in the journal.
    stderr: SplitParser {
      onRead: line => {
        if (!line.trim()) return;
        console.info("acp:", line);
        internal.complaint = line.trim();
      }
    }

    // The turn ends first, so a reply that never comes (a list, a load fallback) finds it over.
    onExited: {
      const why = internal.complaint || root.name + " ended before answering";
      const unanswered = Object.values(internal.pending);
      internal.ready = false;
      internal.opened = "";
      internal.prompting = 0;
      internal.asking = [];
      internal.pending = {};
      // A turn waiting on the one a cancel stopped starts the agent again instead.
      if (!internal.queued) root.fail(why);
      for (const reply of unanswered) reply({ message: why }, null);
    }
  }
}
