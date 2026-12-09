.pragma library

// The scheme a line names: gsettings quotes it, and its monitor puts the key before it (`color-scheme: 'prefer-dark'`).
function of(line) {
  const text = String(line ?? "").trim();
  return text.match(/'([^']*)'$/)?.[1] ?? text;
}

// Dark goes to the default, which apps take as light; anything else to dark.
function toggled(scheme) {
  return scheme === "prefer-dark" ? "default" : "prefer-dark";
}
