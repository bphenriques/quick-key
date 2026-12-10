import QtQuick
import QtTest
import "exchanges.js" as Exchanges

TestCase {
  name: "exchanges"

  function exchange(fields) {
    return Object.assign({ prompt: "q", reply: "", error: "", stopped: false, after: "", input: false }, fields);
  }

  // Asking again what failed replaces it, keeping its after unless given another; anything else is a new exchange.
  function test_sent() {
    const failed = [exchange({ prompt: "first", reply: "one" }), exchange({ prompt: "again", error: "No answer", after: "echo done" })];
    const retried = Exchanges.sent(failed, "again", "", true);
    compare(retried.length, 2);
    compare(retried[1], exchange({ prompt: "again", after: "echo done", input: true }));
    compare(Exchanges.sent(failed, "again", "echo other", false)[1].after, "echo other");
    compare(Exchanges.sent(failed, "other", "", false).map(each => each.prompt), ["first", "again", "other"]);
    compare(Exchanges.sent([], "hi", "", false), [exchange({ prompt: "hi" })]);
    const image = { hash: "a".repeat(64), mime: "image/png", bytes: 82, w: 4, h: 3, data: "iVBOR" };
    compare(Exchanges.sent([], "hi", "", false, [image]), [exchange({ prompt: "hi", images: [{ hash: "a".repeat(64), mime: "image/png", bytes: 82, w: 4, h: 3 }] })]);
    compare(Exchanges.sent([], "hi", "", false, []), [exchange({ prompt: "hi" })]);
  }

  // The command's line, then its base64 if any; a wrong hash, type or size is no image.
  function test_imageOf() {
    const hash = "0123456789abcdef".repeat(4);
    compare(Exchanges.imageOf(hash + " image/png 82 1568 784\niVBOR\n"), { hash, mime: "image/png", bytes: 82, w: 1568, h: 784, data: "iVBOR" });
    compare(Exchanges.imageOf(hash + " image/webp 16 32 9\n").data, "");
    compare(Exchanges.imageOf(hash + " image/gif 16 32 9\nR0lG"), null);
    compare(Exchanges.imageOf("abc image/png 82 1 1\niVBOR"), null);
    compare(Exchanges.imageOf(hash + " image/png 82 0 1\niVBOR"), null);
    compare(Exchanges.imageOf(""), null);
  }

  // Every exchange's and attachment's, once, the attachments' first.
  function test_named() {
    const exchanges = [exchange({ images: [{ hash: "a" }, { hash: "b" }] }), exchange({}), exchange({ images: [{ hash: "a" }] })];
    compare(Exchanges.named(exchanges, [{ hash: "c" }, { hash: "b" }]), ["c", "b", "a"]);
    compare(Exchanges.named([], []), []);
  }

  // Named by hash, as sent and its thumbnail.
  function test_fileOf() {
    const image = { hash: "a".repeat(64), mime: "image/jpeg" };
    compare(Exchanges.fileOf(image), "a".repeat(64) + ".jpeg");
    compare(Exchanges.thumbnailOf(image), "a".repeat(64) + ".t.jpg");
  }

  // Their bytes summed, said in decimal units.
  function test_sizeOf() {
    const sized = (...sizes) => Exchanges.sizeOf(sizes.map(bytes => ({ bytes })));
    compare(sized(8), "8 B");
    compare(sized(1000), "1 kB");
    compare(sized(999000), "999 kB");
    compare(sized(999500), "1.0 MB");
    compare(sized(1200000), "1.2 MB");
    compare(sized(8, 6, 998000), "998 kB");
    compare(sized(600000, 600000, 600000), "1.8 MB");
  }

  // Answered, its reply, a table marked; stopped, what streamed; else nothing, and why.
  function test_closed() {
    const streaming = exchange({ reply: "| a |\n|---|" });
    const table = text => text.includes("|---|");
    compare(Exchanges.closed(streaming, { answered: true }, "No answer", table), exchange({ reply: "| a |\n|---|", table: true }));
    compare(Exchanges.closed(exchange({}), { answered: true }, "No answer", table), exchange({ error: "No answer", table: false }));
    compare(Exchanges.closed(streaming, { stopped: true }, "No answer", table), exchange({ reply: "| a |\n|---|", error: "Stopped", stopped: true, table: false }));
    compare(Exchanges.closed(streaming, { error: "Agent gone" }, "No answer", table), exchange({ error: "Agent gone", table: false }));
    const drawn = exchange({ images: [{ hash: "a", agent: true }] });
    compare(Exchanges.closed(drawn, { answered: true }, "No answer", table).error, "");
    compare(Exchanges.closed(exchange({ images: [{ hash: "a" }, { agent: true }] }), { answered: true }, "No answer", table).error, "No answer");
  }

  // Written ones, the question's before the answer's, each of the agent's once.
  function test_shownOf() {
    const images = [{ hash: "a", agent: true }, { hash: "q" }, { agent: true }, { hash: "b", agent: true }, { hash: "a", agent: true }, { hash: "q" }];
    compare(Exchanges.shownOf(exchange({ images })).map(image => image.hash), ["q", "q", "a", "b"]);
    compare(Exchanges.shownOf(exchange({})), []);
    const described = Exchanges.described(exchange({ images }), false, "", "", () => "");
    compare([described.images.length, described.replyImages.map(image => image.hash)], [2, ["a", "b"]]);
  }

  // Blocked on an approval while working; a stopped answer keeps what came, the stop after it.
  function test_described() {
    const asking = what => "Allow " + what + "?";
    const working = Exchanges.described(exchange({ reply: "so far" }), true, "", "grep", asking);
    compare([working.phase, working.text, working.activity], ["working", "so far", "grep"]);
    const blocked = Exchanges.described(exchange({}), true, "rm", "grep", asking);
    compare([blocked.phase, blocked.kind, blocked.text, blocked.activity], ["blocked", "permission", "Allow rm?", ""]);
    const stopped = Exchanges.described(exchange({ reply: "half", error: "Stopped", stopped: true }), false, "", "", asking);
    compare([stopped.phase, stopped.text], ["idle", "half\n\nStopped"]);
    compare(Exchanges.described(exchange({ error: "Failed" }), false, "", "", asking).phase, "error");
    compare(Exchanges.described(exchange({ reply: "done", steps: ["Allowed: rm"] }), false, "", "", asking).steps, ["Allowed: rm"]);
  }

  // A turn a restart cut short reads as stopped; one answered or failed stays as it was.
  function test_restored() {
    const cut = Exchanges.restored([exchange({ reply: "one" }), exchange({ prompt: "cut" })]);
    compare(cut[1], exchange({ prompt: "cut", error: "Stopped", stopped: true }));
    const answered = [exchange({ reply: "one" })];
    verify(Exchanges.restored(answered) === answered);
    compare(Exchanges.restored([]), []);
  }

  // Chunks group into exchanges, a user's after a reply starting the next; an agent's before any user's is a reply without a prompt.
  function test_replayed() {
    const history = [];
    [["agent", "hello"], ["user", "what "], ["user", "was it?"], ["agent", "from "], ["agent", "before"], ["user", "next"]].forEach(([role, chunk]) => Exchanges.replayed(history, role, chunk));
    compare(history, [{ prompt: "", reply: "hello" }, { prompt: "what was it?", reply: "from before" }, { prompt: "next", reply: "" }]);
  }

  // An image joins the user's exchange as a text chunk would; written, it shows, else it is a step.
  function test_pictured() {
    const history = [{ prompt: "old", reply: "done" }];
    const first = Exchanges.pictured(history);
    Exchanges.replayed(history, "user", "what is it?");
    const second = Exchanges.pictured(history);
    compare(history.length, 2);
    verify(history[1].images[0] === first && history[1].images[1] === second);
    Object.assign(first, { hash: "a", mime: "image/png", bytes: 1, w: 1, h: 1 });
    const lost = count => count + " lost";
    const shown = Exchanges.recovered(history[1], () => false, lost);
    compare([shown.prompt, shown.images, shown.steps], ["what is it?", [{ hash: "a", mime: "image/png", bytes: 1, w: 1, h: 1 }], ["1 lost"]]);
    compare(Exchanges.recovered(history[0], () => false, lost), exchange({ prompt: "old", reply: "done", table: false }));
    // The agent's joins its answer, marked, after its text.
    Exchanges.replayed(history, "agent", "drawn");
    const drawn = Exchanges.pictured(history, "agent");
    compare([history.length, history[1].images.length], [2, 3]);
    verify(history[1].images[2] === drawn && drawn.agent);
    compare(Exchanges.pictured([], "agent"), { agent: true });
  }

  // An answer that is an image alone is answered, so the next question, its text or its image, starts the next exchange.
  function test_answeredByImage() {
    const history = [];
    Exchanges.replayed(history, "user", "draw one");
    Exchanges.pictured(history, "agent");
    Exchanges.replayed(history, "user", "and now text");
    Exchanges.pictured(history, "agent");
    Exchanges.pictured(history, "user");
    compare(history.map(entry => [entry.prompt, entry.images.length]), [["draw one", 1], ["and now text", 1], ["", 1]]);
  }

  // One rule for text and images: the agent's joins the last exchange, a user's after an answer starts the next.
  function test_placed() {
    const answers = [history => Exchanges.replayed(history, "agent", "r"), history => Exchanges.pictured(history, "agent")];
    const questions = [history => Exchanges.replayed(history, "user", "q"), history => Exchanges.pictured(history, "user")];
    for (const answer of answers) {
      for (const ask of questions) {
        const history = [];
        [ask, answer, answer, ask, ask].forEach(step => step(history));
        compare(history.length, 2);
      }
    }
  }

  // Its own data, not a reference to the agent's store, of a type the image command decodes.
  function test_replayable() {
    verify(Exchanges.replayable({ data: "iVBOR", mimeType: "image/png" }));
    verify(Exchanges.replayable({ data: "/9j/", mimeType: "image/jpeg" }));
    verify(!Exchanges.replayable({ data: "PHN2Zz4=", mimeType: "image/svg+xml" }));
    verify(!Exchanges.replayable({ data: "iVBOR" }));
    verify(!Exchanges.replayable({ data: "blob:7f3a", mimeType: "image/png" }));
    verify(!Exchanges.replayable({ data: "", uri: "file:///a.png" }));
    verify(!Exchanges.replayable({}));
  }

  function test_typed() {
    // As an agent joins the blocks it got, with a newline (Hermes) or nothing.
    compare(Exchanges.typed("milk\n" + Exchanges.marked("From the menu's Tasks input")), "milk");
    compare(Exchanges.typed("milk" + Exchanges.marked("Tasks")), "milk");
    compare(Exchanges.typed("see the note [1]"), "see the note [1]");
  }

  function test_activityOf() {
    compare(Exchanges.activityOf("mcp__meals__plan_week"), "meals");
    compare(Exchanges.activityOf("Read"), "Read");
  }
}
