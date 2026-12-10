.pragma library

// Whether a surface shown on output `on` is dismissed as the compositor focuses `focused`: one known and elsewhere takes the keys.
function leaves(shown, focused, on) {
  return shown && focused !== "" && focused !== on;
}
