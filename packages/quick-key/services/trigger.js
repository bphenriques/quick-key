.pragma library

// Where the shell listens: one socket per Wayland display, as foot's server does, so a nested session's shell never answers the outer one.
function path(runtimeDir, display) {
  return (runtimeDir || "/tmp") + "/quick-key-" + (display || "wayland-0") + ".sock";
}

// `<target> <call> [argument]`, the argument the rest of the line, so a key path keeps its spaces; null for a line without both names.
function parse(line) {
  const match = /^\s*(\S+)\s+(\S+)(?:\s+(.*?))?\s*$/.exec(line);
  return match ? { target: match[1], call: match[2], argument: match[3] ?? "" } : null;
}

// What a line answers, given each target's calls by name: the call's result as text, "" for none, or an error naming the line.
function answer(line, targets) {
  const parsed = parse(line);
  const own = (table, name) => !!table && Object.prototype.hasOwnProperty.call(table, name);
  if (!parsed || !own(targets, parsed.target) || !own(targets[parsed.target], parsed.call)) return "error: no such call: " + line.trim();
  try {
    const result = targets[parsed.target][parsed.call](parsed.argument);
    return result === undefined ? "" : String(result);
  } catch (error) {
    // Answered all the same, so the client never waits on a call that threw.
    return "error: " + (error?.message ?? error);
  }
}
