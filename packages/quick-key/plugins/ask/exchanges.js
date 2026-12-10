.pragma library

// Pure, for tests/unit: each exchange { prompt, reply, error, stopped, after, input, table, steps }.

// Asking again what failed replaces that exchange, keeping its `after`.
// The images it carries are told by `images`, a step's words, never their data.
function sent(exchanges, prompt, after, input, images) {
  const last = exchanges[exchanges.length - 1];
  const retried = last && last.error && last.prompt === prompt;
  const kept = retried ? exchanges.slice(0, -1) : exchanges;
  const exchange = { prompt, reply: "", error: "", stopped: false, after: after || (retried ? last.after : ""), input };
  return kept.concat([images ? Object.assign(exchange, { steps: [images] }) : exchange]);
}

// Base64 as the image command prints it: an ACP image block, its type by its first bytes, else null for anything but PNG, JPEG or WebP.
function imageOf(data) {
  const mimeType = data.startsWith("iVBORw0KGgo") ? "image/png" : data.startsWith("/9j/") ? "image/jpeg" : /^UklGR.{6}XRUJQ/.test(data) ? "image/webp" : "";
  return mimeType ? { type: "image", mimeType, data } : null;
}

// The image blocks' bytes together, decimal as file managers say it: 640 B, 34 kB, 1.2 MB.
function sizeOf(images) {
  const bytes = images.reduce((sum, { data }) => sum + Math.floor(data.length * 3 / 4) - (data.endsWith("==") ? 2 : data.endsWith("=") ? 1 : 0), 0);
  const kB = Math.round(bytes / 1000);
  return bytes < 1000 ? bytes + " B" : kB < 1000 ? kB + " kB" : (bytes / 1e6).toFixed(1) + " MB";
}

// Stopped, what streamed stays, as people stop because they have read enough; answered with nothing, `none`.
function closed(last, outcome, none, hasTable) {
  const reply = outcome.answered || outcome.stopped ? last.reply : "";
  const error = outcome.answered ? (reply ? "" : none) : outcome.error ?? "Stopped";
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
    steps: exchange.steps ?? []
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

// Built in place, whole before it shows: a user's chunk after a reply starts the next exchange.
function replayed(history, role, chunk) {
  const last = history[history.length - 1];
  if (role === "user" && (!last || last.reply)) history.push({ prompt: chunk, reply: "" });
  else if (role === "user") last.prompt += chunk;
  else if (last) last.reply += chunk;
  else history.push({ prompt: "", reply: chunk });
}

// An MCP tool by its server (mcp__meals__plan_week: meals), the rest by name.
function activityOf(title) {
  return title.startsWith("mcp__") ? title.split("__")[1] : title;
}
