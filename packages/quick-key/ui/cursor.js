.pragma library

// Where an arrow in `free` takes a cursor over `count` rows laid out row-major in `columns`, by index; -1 for any other key.
// From none (`at` -1) ↓→ land on the first row and ↑← on the last; an edge holds it, so ↓ stays put above a short last row.
function next(count, columns, at, name, free) {
  const by = { Down: columns, Up: -columns, Right: 1, Left: -1 }[name];
  if (!by || !Array.from(free).includes(name) || count === 0) return -1;
  if (at < 0) return by > 0 ? 0 : count - 1;
  return at + by >= 0 && at + by < count ? at + by : at;
}

// Whether ↑ or ↓ from `at` would leave the rows, where `next` holds the cursor: there the island beside may take it.
function atEdge(count, columns, at, name) {
  const by = { Down: columns, Up: -columns }[name];
  return by !== undefined && at >= 0 && (at + by < 0 || at + by >= count);
}

// The first of the `size` rows a window over `count` shows with the cursor at `at`: the page holding it, so its digits change a page at a time.
function pageOf(count, size, at) {
  return count > 0 ? Math.floor(Math.max(0, Math.min(at, count - 1)) / size) * size : 0;
}

// Where PgDn (`pages` 1) or PgUp (-1) takes a cursor at `at`: the first row of the page it shows; past the last page or the first, its last row or first.
function paged(count, size, at, pages) {
  if (count === 0) return -1;
  const page = pageOf(count, size, at);
  const next = Math.max(0, Math.min(pageOf(count, size, count - 1), page + pages * size));
  return next !== page ? next : pages > 0 ? Math.min(count, page + size) - 1 : page;
}

// The arrows of `pairs` that `taken` leaves free, each pair whole or not at all, as one list.
function freed(pairs, taken) {
  return pairs.filter(pair => !pair.some(key => taken(key))).reduce((all, pair) => all.concat(pair), []);
}
