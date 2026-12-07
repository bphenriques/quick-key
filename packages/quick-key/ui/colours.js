.pragma library

// #rgb, #rrggbb or #rrggbbaa, alpha last, as CSS and Waybar write it.
function valid(colour) {
  return typeof colour === "string" && /^#([0-9a-fA-F]{3}|[0-9a-fA-F]{6}|[0-9a-fA-F]{8})$/.test(colour);
}

// Qt takes the alpha first; any other text passes as given.
function qt(colour) {
  const parts = typeof colour === "string" ? colour.match(/^#([0-9a-fA-F]{6})([0-9a-fA-F]{2})$/) : null;
  return parts ? "#" + parts[2] + parts[1] : colour;
}
