.pragma library

// What a line `<target> <call> [argument]` answers, given each target's calls by name: the call's result as text, "" for none, else `error: <message>`. The argument is the rest of the line, so a key path keeps its spaces.
function answer(line, targets) {
  const [, target, call, argument = ""] = /^\s*(\S+)\s+(\S+)(?:\s+(.*?))?\s*$/.exec(line) ?? [];
  const own = (table, name) => Object.prototype.hasOwnProperty.call(table, name);
  if (!own(targets, target) || !own(targets[target], call)) return "error: no such call: " + line.trim();
  try {
    return String(targets[target][call](argument) ?? "");
  } catch (error) {
    // Answered all the same, so the client never waits on a call that threw.
    return "error: " + (error?.message ?? error);
  }
}
