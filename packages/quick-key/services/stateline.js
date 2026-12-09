.pragma library

// A state line's or an item's fields under Waybar's names, as a custom module prints them (docs/src/plugins.md#the-state-line).

// The class words known, each with the tone it draws in.
const tones = { warning: "warning", critical: "alert", primary: "primary", dim: "dim" };
const classes = Object.keys(tones);
// `tone` took these before `class`; read until the next release that is not a beta.
const oldTones = ["primary", "warning", "alert", "dim"];

// Its class's first known word (a word, or a list as Waybar's may be), else an old tone, else none.
function tone(line) {
  const known = [].concat(line?.class ?? []).find(word => classes.includes(word));
  return known ? tones[known] : oldTones.includes(line?.tone) ? line.tone : "";
}

// Whether a line or one of its items still sends `tone`.
function renamed(line, items) {
  return line?.tone !== undefined || Array.from(items ?? []).some(item => item?.tone !== undefined);
}
