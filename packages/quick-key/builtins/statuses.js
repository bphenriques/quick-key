.pragma library

// A format with each {field} replaced; a field without a value leaves nothing.
function formatted(format, fields) {
  return format.replace(/\{(\w+)\}/g, (_, name) => fields[name] ?? "").trim();
}

// { text, detail, glyphs }: an entry's format over the status's own, `|` before the detail; with neither, its value().
function value(status, fields, format) {
  const shape = format || status.format;
  if (shape == null) return status.value(fields);
  const [text, detail] = shape.split("|");
  return { text: formatted(text, fields), detail: formatted(detail ?? "", fields) };
}

// One showing, its showWhen on, a status while it has a glyph, or a text or detail under the item's format. `shape`: the status's (Statuses.of).
function shown(item, shape) {
  if (item.shows === false) return false;
  if (!item.status) return true;
  const shows = item.format ? value({}, shape.fields, item.format) : shape;
  return !!(item.icon || shape.glyph || shows.text || shows.detail);
}

// KiB in GiB to a tenth ("15.5 GiB").
function gib(kib) {
  return (kib / 1048576).toFixed(1) + " GiB";
}
