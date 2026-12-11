pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.services
import qs.ui
import qs.ui.conversation
import "exchanges.js" as Exchanges

// Kept running between turns (docs/src/plugins.md).
Plugin {
  id: root

  words: ({
    resuming: "Resuming" + Words.ellipsis,
    listing: "Listing conversations" + Words.ellipsis,
    none: "No conversations yet",
    noAnswer: "No answer",
    openTerminal: "Terminal" + Words.ellipsis,
    approval: (allowed, what) => (allowed ? "Allowed: " : "Denied: ") + what,
    notOnce: what => "Cancelled, not offered once: " + what,
    allow: "allow",
    deny: "deny",
    allowQuestion: what => "Allow " + what + "?",
    // An agent that could not carry on the conversation, starting a new one.
    restarted: "Started a new conversation",
    stop: "stop",
    image: "image",
    viewImage: "view",
    // The images the next turn carries: while the image command reads one, once read, then as a step of that turn.
    reading: "Image" + Words.ellipsis,
    attached: (count, size) => Words.images(count) + " " + size,
    atMost: count => count + " images at most",
    noImage: "No image in the clipboard",
    imageFailed: "Image failed",
    // Replayed by the agent without its data.
    notKept: count => Words.images(count) + " (not kept)",
    newChat: "new",
    terminal: "terminal" + Words.ellipsis,
    helpBreak: "Break the line",
    helpScrollUp: "Scroll up",
    helpScrollDown: "Scroll down",
    helpImage: "Attach the clipboard's image",
    helpDrop: "Drop the last image"
  })
  // `what`, `shows` and `legend` (else `key`) for the legend, leaving out a `hidden` one; it runs only while it shows, `run` false leaving it to the prompt.
  keys: [
    { key: "Ctrl+y", what: words.allow, shows: () => approval !== "", run: () => answerApproval(true) },
    { key: "Ctrl+n", what: words.deny, shows: () => approval !== "", run: () => answerApproval(false) },
    { key: "Ctrl+c", what: words.stop, shows: () => busy, run: () => stop() },
    // Shift with C-c, as terminals copy.
    { key: "Ctrl+C", what: Words.copy, shows: () => !busy && !!exchanges[exchanges.length - 1]?.reply, run: () => copy() },
    // Offered while the agent may take one; once it has said it takes none, off the legend, C-v says so (attach).
    // With an image attached it names C-V too (C-v/V), which drops the last.
    { key: "Ctrl+v", what: words.image, legend: images.length ? ["Ctrl+v", "Ctrl+V"] : "Ctrl+v", shows: () => true, hidden: agent.started && !agent.canImage, run: () => attach() },
    { key: "Ctrl+V", shows: () => images.length > 0, hidden: true, run: () => dropLast() },
    // The newest turn's first image, while the conversation has any.
    { key: "Ctrl+i", what: words.viewImage, shows: () => exchanges.some(exchange => Exchanges.shownOf(exchange).length), run: () => view(exchanges.map(exchange => Exchanges.shownOf(exchange).length > 0).lastIndexOf(true), 0) },
    { key: "Ctrl+l", what: words.newChat, shows: () => exchanges.length > 0, input: true, run: () => renew() },
    { key: "Ctrl+o", what: words.terminal, shows: () => canMove, run: () => moveToTerminal(), when: settings.open !== "" },
    // Only while the conversation is empty, as the menu's input offers it only while its text is.
    { key: "Ctrl+r", what: Words.history, shows: () => recalls && exchanges.length === 0, run: () => recall() },
    // It names the agent it steps to.
    { key: "Ctrl+t", what: nextAgent?.title ?? "", shows: () => true, run: () => switchAgent(), when: agents.length > 1 },
    // `?` with Ctrl, as the prompt has the keys throughout.
    { key: "Ctrl+?", what: Words.help, shows: () => true, hidden: !Config.menu.keysHint, run: () => helping = true }
  ].filter(entry => entry.when !== false)
  // Listed in the conversation's place while `helping`; any key closes them.
  readonly property var help: [
    { key: "Shift+Return", desc: words.helpBreak },
    { key: "Page_Up", desc: words.helpScrollUp },
    { key: "Page_Down", desc: words.helpScrollDown },
    { key: "Ctrl+Shift+Return", desc: Words.helpSendLeave },
    { key: "Ctrl+v", desc: words.helpImage },
    { key: "Ctrl+V", desc: words.helpDrop },
    { key: "Escape", desc: draft || attached !== "" ? Words.helpClear : Words.helpBack }
  ]
  // Its bar's keys: those that show now, then those of `help` its `legend` setting names.
  readonly property var barKeys: keys.filter(entry => entry.shows() && !entry.hidden).map(entry => ({ key: entry.legend ?? entry.key, what: entry.what, clickable: true }))
    .concat(MenuKeys.pick(help, settings.legend))
  property bool helping: false
  // The exchange just copied, its glyph a check until the next key or turn.
  property int copied: -1

  // As exchanges.js shapes them, the last streaming while busy; `input` when a level input sent it.
  property var exchanges: []
  property alias session: agent.session
  property string draft: ""
  // What the next turn from the panel carries, in attach order: each as the image command prints it, its data for the agent alone.
  property var images: []
  readonly property int maxImages: 8
  // Where the image command writes them by hash, while you are logged in; by shell, as Kept is.
  readonly property string store: `${Quickshell.env("XDG_RUNTIME_DIR")}/quick-key/${Quickshell.shellId}/${name}/`
  // Why C-v attached none.
  property string imageNote: ""
  // While the image command runs, which takes a second as it shrinks one.
  property bool reading: false
  // The images of the turn under way, put back with its prompt should it fail; their data dropped as it ends.
  property var sending: []
  // What the prompt says of them on its right.
  readonly property string attached: reading ? words.reading : imageNote || (images.length ? words.attached(images.length, Exchanges.sizeOf(images)) : "")
  readonly property bool shown: Panels.top === root
  onShownChanged: helping = false
  property bool unread: false
  // "working" on a turn, "resuming" a conversation it replays, else "idle", as the agent's end sets it.
  property string stage: "idle"
  // So the next send continues that conversation.
  property bool visited: false
  property string approval: ""
  property string activity: ""
  // A tool `toolMatch` matches ran this turn.
  property bool touched: false
  // Applied at most every 50 ms, so a fast stream redraws a few times a second.
  property string streamed: ""
  property var conversations: []
  property bool listing: false
  property string failure: ""
  // Built in place and shown once whole, its images written too: `writing` of them still under way, a load's or turn's end waiting in `closing`.
  property var recalled: []
  property int writing: 0
  property var closing: null
  // Seconds the run has taken, ticking only while it runs and shows.
  property int sentAt: 0
  property int now: 0
  readonly property int waited: Math.max(0, now - sentAt)
  readonly property bool canMove: !busy && exchanges.length > 0 && settings.open !== ""
  // The ask plugins by name in the config's order, this one among them, so C-t steps through them in that order.
  readonly property var agents: Object.keys(Config.plugins).filter(each => Plugins.get(each)?.folder === folder)
  readonly property var nextAgent: Plugins.get(agents[(agents.indexOf(name) + 1) % agents.length]) ?? null
  // Characters of the widest of their titles, which its prompt keeps room for, so stepping between them never moves the text.
  readonly property int titleChars: Math.max(0, ...agents.map(each => (Plugins.get(each)?.title ?? "").length))

  phase: stage !== "idle" ? (approval ? "blocked" : "working") : unread ? (exchanges[exchanges.length - 1]?.error ? "error" : "done") : "idle"
  icon: phase !== "idle" ? settings.icon : ""
  error: failure
  views: ["AskPanel.qml"]
  // Assumed until the agent has said, at its start, that it keeps no list.
  recalls: settings.ask !== "" && !busy && (!agent.started || agent.canList)
  items: conversations.map(conversation => ({
    id: conversation.sessionId,
    desc: conversation.title || conversation.sessionId,
    icon: Glyphs.conversation,
    detail: conversation.updatedAt ? Clock.recent(new Date(conversation.updatedAt)) : "",
    active: conversation.sessionId === session,
    enabled: agent.canLoad,
    verb: "resume",
    actions: settings.open ? [{ key: "o", desc: words.openTerminal, closes: true }] : []
  }))
  empty: listing ? words.listing : words.none

  function recall() {
    if (!recalls) return false;
    listing = true;
    failure = "";
    agent.list((sessions, why) => {
      listing = false;
      conversations = sessions ?? [];
      failure = why;
    });
    Picker.pick(name);
    return true;
  }

  function run(id, key) {
    if (key === "o") exec(settings.open, id);
  }

  // In this panel's place, the unsent prompt carried into the next agent's.
  function switchAgent() {
    if (draft) {
      nextAgent.draft = draft;
      draft = "";
    }
    Panels.remove(root);
    nextAgent.show();
  }

  // The open one just shows; another loads, its history replayed (Acp.load).
  function select(id) {
    if (busy) return;
    if (id !== session || exchanges.length === 0) {
      reset();
      recalled = [];
      stage = "resuming";
      agent.load(id);
    }
    show();
  }

  function resumed(outcome) {
    stage = "idle";
    failure = outcome.error ?? "";
    if (!outcome.loaded) session = "";
    exchanges = !outcome.loaded ? [] : recalled.map(entry => Exchanges.recovered(entry, Markup.hasTable, words.notKept));
    recalled = [];
    sweep();
  }

  function replay(role, content) {
    if (content.type === "text") return Exchanges.replayed(recalled, role, content.text);
    write(content, Exchanges.pictured(recalled, role));
  }

  // An image the agent made, in its place in the answer, drawn once written.
  function made(content) {
    const image = { agent: true };
    setLast({ images: (exchanges[exchanges.length - 1].images ?? []).concat([image]) });
    write(content, image, () => {
      if (exchanges[exchanges.length - 1]?.images?.includes(image)) setLast({});
    });
  }

  // An image's data is written by hash into `image` as it comes (one already there costs nothing), then dropped.
  function write(content, image, then) {
    if (!Exchanges.replayable(content)) return;
    writing++;
    call(settings.image, [settings.imageSize, store, "-", content.mimeType], (code, output) => {
      const written = code === 0 ? Exchanges.imageOf(output) : null;
      if (written) Object.assign(image, Exchanges.stored(written));
      if (then) then();
      if (--writing === 0 && closing) close(closing);
    }, content.data);
  }

  function activate() {
    if (shown) Panels.close();
    else show();
  }

  function show() {
    Panels.open(root);
    unread = false;
  }

  // For what the answer over an input cannot fit (Plugin.expand).
  function expand() {
    show();
    return true;
  }

  // Above the input while the menu shows it, else as a notification; one conversation per visit.
  function submit(text, after, context) {
    if (busy || !settings.ask) return false;
    if (!visited) reset();
    if (!send(text, after, true, context)) return false;
    visited = watched;
    return true;
  }

  function seen(exchange) {
    return !!exchange?.input && watched;
  }

  // Neither its panel nor its input shows it (another input or a panel shows instead, the menu is closed): told and marked unread.
  function missed(exchange) {
    return !shown && (!seen(exchange) || !displayed);
  }

  // Its images as the kit draws them: each thumbnail's file and the image's pixels.
  function describe(exchange) {
    const described = Exchanges.described(exchange, exchange === exchanges[exchanges.length - 1] && stage === "working", approval, activity, words.allowQuestion);
    const drawn = images => images.map(image => ({ path: store + Exchanges.thumbnailOf(image), width: image.w, height: image.h }));
    return Object.assign(described, { images: drawn(described.images), replyImages: drawn(described.replyImages) });
  }

  // For the menu while it shows it (Plugin.turn).
  function report() {
    const last = exchanges[exchanges.length - 1];
    if (seen(last)) turn = describe(last);
  }

  // `after` runs once the turn is answered.
  function send(prompt, after = "", input = false, context = "") {
    prompt = prompt.trim();
    // Attached in the panel, so an input's question never carries it; an image alone is a question.
    // Nothing goes while one is read, which would be left behind.
    const carried = input ? [] : images;
    if (!prompt && !carried.length || busy || reading || !settings.ask) return false;
    sending = carried;
    exchanges = Exchanges.sent(exchanges, prompt, after, input || watched, carried);
    if (carried.length) dropImages();
    stage = "working";
    approval = "";
    imageNote = "";
    copied = -1;
    activity = "";
    touched = false;
    streamed = "";
    sentAt = now = Math.floor(Date.now() / 1000);
    report();
    agent.turn((prompt ? [{ type: "text", text: prompt }] : []).concat(context ? [{ type: "text", text: Exchanges.marked(context) }] : [], carried.map(image => ({ type: "image", mimeType: image.mime, data: image.data }))));
    return true;
  }

  // Only an image: text in the clipboard pastes as ever. The command runs apart, so a large one never holds the panel.
  function attach() {
    if (Quickshell.clipboardText !== "") return false;
    if (agent.started && !agent.canImage) {
      imageNote = agent.noImages;
      return true;
    }
    if (reading) return true;
    if (images.length >= maxImages) {
      imageNote = words.atMost(maxImages);
      return true;
    }
    reading = true;
    call(settings.image, [settings.imageSize, store], (code, output) => {
      // Dropped while it ran.
      if (!reading) return;
      reading = false;
      const image = code === 0 ? Exchanges.imageOf(output) : null;
      // The command prints nothing and exits 0 only when the clipboard holds no image.
      if (!image?.data) {
        imageNote = code === 0 && output.trim() === "" ? words.noImage : words.imageFailed;
        return;
      }
      images = images.concat([image]);
      imageNote = "";
    });
    return true;
  }

  // A new conversation, the files of the images it leaves deleted.
  function renew() {
    reset();
    sweep();
  }

  // Deletes the image files no exchange kept or image attached names; never while one is read, its file written before anything names it.
  function sweep() {
    if (reading) return;
    call(settings.image, [settings.imageSize, store, "sweep"].concat(Exchanges.named(exchanges, images.concat(sending))));
  }

  // An image of the exchange at `at`, by its place there, the question's then the answer's.
  function view(at, index) {
    const image = Exchanges.shownOf(exchanges[at] ?? {})[index];
    if (image) exec(settings.view, store + Exchanges.fileOf(image));
  }

  function dropLast() {
    images = images.slice(0, -1);
    imageNote = "";
  }

  function dropImages() {
    images = [];
    imageNote = "";
    reading = false;
  }

  // Once its images are written, but a stopped turn, or one stopped while it waits (`atOnce`), at once.
  function close(outcome, atOnce = false) {
    if (writing && !atOnce && !(outcome.stopped && stage === "working")) {
      closing = outcome;
      return;
    }
    closing = null;
    if (stage === "resuming") return resumed(outcome);
    flush();
    finish(Exchanges.closed(exchanges[exchanges.length - 1], outcome, words.noAnswer, Markup.hasTable));
  }

  // Replaced, not edited, so what draws it hears.
  function setLast(fields) {
    const last = Object.assign({}, exchanges[exchanges.length - 1], fields);
    exchanges = exchanges.slice(0, -1).concat([last]);
    return last;
  }

  function flush() {
    if (!streamed) return;
    setLast({ reply: exchanges[exchanges.length - 1].reply + streamed });
    streamed = "";
    report();
  }

  function finish(answer) {
    const last = setLast(answer);
    stage = "idle";
    approval = "";
    report();
    const drawn = Exchanges.shownOf(last).find(image => image.agent);
    if (missed(last)) notify(last.error || Markup.plain(last.reply), drawn ? store + Exchanges.fileOf(drawn) : "");
    if (last.reply && !last.stopped) exec(last.after);
    if (touched) exec(settings.toolRun);
    if (missed(last)) unread = true;
    // Its images go back with it, unless the agent said it takes none, which would fail it again.
    if (last.error && !last.stopped && !seen(last) && draft === "") {
      draft = last.prompt;
      if (!images.length && !reading && agent.canImage) images = sending;
    }
    sending = [];
  }

  function notify(text, image = "") {
    if (!settings.notify) return;
    notifier.running = false;
    // Quoted, as a plugin's name may hold anything the shell reads.
    const quoted = word => "'" + word.replace(/'/g, "'\\''") + "'";
    notifier.command = commandLine(settings.notify.replace(/\{(name|image)\}/g, (match, key) => quoted(key === "name" ? name : image)), title, text.split("\n")[0]);
    notifier.running = true;
  }

  // An agent offering neither for the answer is told it was cancelled; the next request it holds shows next.
  function answerApproval(allowed) {
    if (!approval) return;
    const what = approval;
    approval = "";
    const once = agent.answer(allowed);
    setLast({ steps: (exchanges[exchanges.length - 1].steps ?? []).concat([once ? words.approval(allowed, what) : words.notOnce(what)]) });
  }

  function copy(at = exchanges.length - 1) {
    Quickshell.clipboardText = exchanges[at].reply;
    copied = at;
  }

  // The agent stays for the next turn (Acp.cancel); one it has ended, waiting on its images, ends as it came, those drawn once written.
  function stop() {
    if (closing) close(closing, true);
    else if (busy) agent.cancel();
  }

  // The unsent prompt stays, but not a failed one put back for a retry.
  function reset() {
    stop();
    const last = exchanges[exchanges.length - 1];
    if (last?.error && draft === last.prompt) draft = "";
    exchanges = [];
    session = "";
    unread = false;
    imageNote = "";
    copied = -1;
    turn = null;
  }

  // Only between turns, so the terminal takes a settled conversation.
  function moveToTerminal() {
    if (!canMove) return;
    exec(settings.open, session);
    reset();
    Panels.close();
  }

  // Kept as it changes, so it outlasts a reload.
  function keepDraft(text) {
    draft = text;
  }

  // True when the key was the panel's; the rest are the prompt's, which has the keys throughout.
  function act(key) {
    copied = -1;
    // A modifier alone has no name.
    if (helping && key) {
      helping = false;
      return true;
    }
    // Tab would type a tab.
    if (key === "Tab" || key === "Backtab") return true;
    // Escape drops the images with the draft, stepping back only once both are gone.
    if (key === "Escape" && attached !== "") {
      dropImages();
      return !draft;
    }
    const entry = keys.find(entry => entry.key === key && entry.shows());
    return !!entry && entry.run() !== false;
  }

  // The agent loads the conversation again on its next turn.
  readonly property var kept: ({ exchanges: exchanges, session: session, draft: draft })
  // Saved once taken, so a conversation being made never overwrites the one it takes; and once a turn settles, not per piece.
  property bool taken: false
  onKeptChanged: save()
  onStageChanged: save()
  // And as a turn opens its session, so a restart mid-answer resumes it.
  onSessionChanged: if (taken) Kept.set(name, kept)

  function save() {
    if (taken && stage === "idle") Kept.set(name, kept);
  }

  Component.onCompleted: take()

  function take() {
    const kept = Kept.value(name);
    if (kept) {
      exchanges = Exchanges.restored(kept.exchanges);
      session = kept.session;
      draft = kept.draft;
    }
    taken = true;
    sweep();
  }

  onVisitEnded: {
    visited = false;
    turn = null;
  }
  // An answer missed while another input or panel showed is read once its input shows it.
  onDisplayedChanged: if (displayed && visited && seen(exchanges[exchanges.length - 1])) unread = false

  Timer {
    interval: 1000
    repeat: true
    running: root.busy && root.shown
    onTriggered: root.now = Math.floor(Date.now() / 1000)
  }

  Acp {
    id: agent
    command: root.commandLine(root.settings.ask)
    name: root.title
    cwd: root.settings.cwd || Quickshell.env("HOME")
    idle: root.settings.idle
    onText: chunk => {
      root.streamed += chunk;
      if (!flushing.running) flushing.start();
    }
    onTool: title => {
      root.activity = Exchanges.activityOf(title);
      if (root.settings.toolPattern && root.settings.toolPattern.test(title)) root.touched = true;
      root.report();
    }
    onRestarted: {
      root.activity = root.words.restarted;
      root.report();
    }
    onPermission: title => {
      root.approval = title;
      const last = root.exchanges[root.exchanges.length - 1];
      root.report();
      if (root.missed(last)) root.notify(root.words.allowQuestion(title));
    }
    onImage: content => root.made(content)
    onHistory: (role, content) => root.replay(role, content)
    onEnded: outcome => root.close(outcome)
  }

  Timer {
    id: flushing
    interval: 50
    onTriggered: root.flush()
  }

  Process {
    id: notifier

    stdout: SplitParser {
      onRead: line => {
        if (line.trim() === "default") root.show();
      }
    }
  }
}
