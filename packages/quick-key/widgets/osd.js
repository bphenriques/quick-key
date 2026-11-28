.pragma library

// The output a showing goes to: the one its status concerns while it is a screen, else the focused one.
function output(concerns, screens, focused) {
  return concerns && screens.includes(concerns) ? concerns : focused;
}
