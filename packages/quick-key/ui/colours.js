.pragma library

// A colour as CSS and Waybar write it: #rgb, #rrggbb, or #rrggbbaa, its alpha last.
function valid(colour) {
  return typeof colour === "string" && /^#([0-9a-fA-F]{3}|[0-9a-fA-F]{6}|[0-9a-fA-F]{8})$/.test(colour);
}

// In the order Qt reads it, which takes an alpha first; any other text as given.
function qt(colour) {
  const parts = typeof colour === "string" ? colour.match(/^#([0-9a-fA-F]{6})([0-9a-fA-F]{2})$/) : null;
  return parts ? "#" + parts[2] + parts[1] : colour;
}
