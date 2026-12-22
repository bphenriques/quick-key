// What `/` finds in a list and the page of it shown (ListFilter.qml).

// Case and accents aside, so "cafe" finds "Café".
function fold(text) {
  return text.toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "");
}

// The items whose label (labels, folded, by index) holds every word of `query`; with no word, those not hidden.
function found(items, labels, query) {
  const words = fold(query).split(/\s+/).filter(word => word !== "");
  return words.length === 0 ? items.filter(item => !item.hidden) : items.filter((item, i) => words.every(word => labels[i].includes(word)));
}

// `size` of them from `first`, each on its digit, a tenth on 0 as the digits run on the keyboard; the one at `index` current.
function rows(found, first, size, index) {
  return found.slice(first, first + size).map((item, i) => Object.assign({}, item, { key: String((i + 1) % 10), listed: true, current: first + i === index }));
}
