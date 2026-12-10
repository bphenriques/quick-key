.pragma library

// Pure, for tests/unit: each exchange { prompt, reply, error, stopped, after, input, table, steps, images }, the agent's images marked `agent`.

// Asking again what failed replaces that exchange, keeping its `after`.
// The images it carries are what `stored` keeps of each, never their data.
function sent(exchanges, prompt, after, input, images) {
  const last = exchanges[exchanges.length - 1];
  const retried = last && last.error && last.prompt === prompt;
  const kept = retried ? exchanges.slice(0, -1) : exchanges;
  const exchange = { prompt, reply: "", error: "", stopped: false, after: after || (retried ? last.after : ""), input };
  return kept.concat([images && images.length ? Object.assign(exchange, { images: images.map(stored) }) : exchange]);
}

// The types an image may have: what an agent may read, and what the image command decodes.
const imageType = /^image\/(png|jpeg|webp)$/;

// As the image command prints it: `hash mime bytes width height`, then the base64 when it read the clipboard; null for anything else.
function imageOf(output) {
  const [line = "", data = ""] = output.trim().split("\n");
  const [hash, mime, ...sizes] = line.trim().split(/\s+/);
  const [bytes, w, h] = sizes.map(Number);
  const valid = /^[0-9a-f]{64}$/.test(hash) && imageType.test(mime) && [bytes, w, h].every(n => n > 0);
  return valid ? { hash, mime, bytes, w, h, data: data.trim() } : null;
}

// An image as an exchange keeps it, about 100 bytes: its file by hash, never its data.
function stored(image) {
  return { hash: image.hash, mime: image.mime, bytes: image.bytes, w: image.w, h: image.h };
}

// The hashes of the images the exchanges and the attachments hold, each once.
function named(exchanges, attachments) {
  const hashes = exchanges.reduce((all, exchange) => all.concat((exchange.images ?? []).map(image => image.hash)), attachments.map(image => image.hash));
  return hashes.filter((hash, index) => hash && hashes.indexOf(hash) === index);
}

// Its files in the image folder: as sent, and its thumbnail.
function fileOf(image) {
  return image.hash + "." + image.mime.split("/")[1];
}

function thumbnailOf(image) {
  return image.hash + ".t.jpg";
}

// The images' bytes together, decimal as file managers say it: 640 B, 34 kB, 1.2 MB.
function sizeOf(images) {
  const bytes = images.reduce((sum, image) => sum + image.bytes, 0);
  const kB = Math.round(bytes / 1000);
  return bytes < 1000 ? bytes + " B" : kB < 1000 ? kB + " kB" : (bytes / 1e6).toFixed(1) + " MB";
}

// Written ones only, the question's then the answer's, each of the agent's once: as the conversation draws them and `view` counts them.
function shownOf(exchange) {
  const all = (exchange.images ?? []).filter(image => image.hash);
  const made = all.filter((image, index) => image.agent && all.findIndex(other => other.agent && other.hash === image.hash) === index);
  return all.filter(image => !image.agent).concat(made);
}

// Stopped, what streamed stays, as people stop because they have read enough; answered with nothing, `none`, an image being something.
function closed(last, outcome, none, hasTable) {
  const reply = outcome.answered || outcome.stopped ? last.reply : "";
  const error = outcome.answered ? (reply || shownOf(last).some(image => image.agent) ? "" : none) : outcome.error ?? "Stopped";
  return Object.assign({}, last, { reply, error, stopped: !outcome.answered && !!outcome.stopped, table: !!(outcome.answered && hasTable(reply)) });
}

// Blocked on an approval while `working`, its question then `asking` it.
function described(exchange, working, approval, activity, asking) {
  const phase = working ? (approval ? "blocked" : "working") : exchange.stopped ? "idle" : exchange.error ? "error" : "done";
  const kind = phase === "blocked" ? "permission" : "";
  return {
    question: exchange.prompt,
    // A stopped answer keeps what came, the stop on a line after it.
    text: kind === "permission" ? asking(approval) : exchange.stopped && exchange.reply ? exchange.reply + "\n\n" + exchange.error : exchange.error || exchange.reply,
    phase: phase,
    kind: kind,
    activity: phase === "working" ? activity : "",
    table: !!exchange.table,
    steps: exchange.steps ?? [],
    images: shownOf(exchange).filter(image => !image.agent),
    replyImages: shownOf(exchange).filter(image => image.agent)
  };
}

// A turn a restart cut short reads as stopped, as one you stopped does, not as answered with nothing.
function restored(exchanges) {
  const last = exchanges[exchanges.length - 1];
  return last && !last.reply && !last.error ? exchanges.slice(0, -1).concat([Object.assign({}, last, { error: "Stopped", stopped: true })]) : exchanges;
}

// Sent on a line of its own beside what was typed; `typed` drops it from a replayed prompt, so a turn shows as typed.
function marked(context) {
  return "\n[" + context + "]";
}

function typed(prompt) {
  return prompt.replace(/\n+\[[^\n]*\]\s*$/, "").trim();
}

// Built in place, whole before it shows: a user's chunk after an answer, its text or the agent's image, starts the next exchange.
function replayed(history, role, chunk) {
  const last = history[history.length - 1];
  if (role === "user" && (!last || answered(last))) history.push({ prompt: chunk, reply: "" });
  else if (role === "user") last.prompt += chunk;
  else if (last) last.reply += chunk;
  else history.push({ prompt: "", reply: chunk });
}

// An image, as `replayed` places a chunk: the object returned, empty but for an agent's mark, is the exchange's, for its file to fill once written.
function pictured(history, role) {
  const last = history[history.length - 1];
  const entry = last && (role === "agent" || !answered(last)) ? last : history[history.push({ prompt: "", reply: "" }) - 1];
  const image = role === "agent" ? { agent: true } : {};
  entry.images = (entry.images ?? []).concat([image]);
  return image;
}

function answered(entry) {
  return !!entry.reply || (entry.images ?? []).some(image => image.agent);
}

// With its data, not a reference to the agent's own store (blob:, a URI), and of a type the image command decodes.
function replayable(block) {
  return typeof block.data === "string" && block.data !== "" && !block.data.includes(":") && imageType.test(block.mimeType);
}

// As the conversation shows a replayed exchange: an image never written is a step, `lost` saying how many.
function recovered(entry, hasTable, lost) {
  const all = entry.images ?? [];
  const images = all.filter(image => image.hash);
  const exchange = { prompt: typed(entry.prompt), reply: entry.reply, error: "", stopped: false, after: "", input: false, table: hasTable(entry.reply) };
  return Object.assign(exchange, images.length ? { images } : {}, all.length > images.length ? { steps: [lost(all.length - images.length)] } : {});
}

// An MCP tool by its server (mcp__meals__plan_week: meals), the rest by name.
function activityOf(title) {
  return title.startsWith("mcp__") ? title.split("__")[1] : title;
}
