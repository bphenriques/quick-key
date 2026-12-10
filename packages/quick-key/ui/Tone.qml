pragma Singleton

import QtQuick
import Quickshell
import qs

// Dim is the normal colour at reduced alpha, so widgets never set opacity to dim.
Singleton {
  function color(tone) {
    switch (tone) {
    case "primary": return Config.colors.primary;
    case "warning": return Config.colors.warning;
    case "alert": return Config.colors.alert;
    case "dim": return Qt.alpha(Config.colors.foreground, Config.theme.dimOpacity);
    default: return Config.colors.foreground;
    }
  }

  // At the theme's opacity unless given; `raised` for a surface that pops over the others.
  function surface(opacity = Config.theme.surfaceOpacity, raised = false) {
    return Qt.alpha(raised ? Config.colors.raised : Config.colors.background, opacity);
  }

  // Behind something (a highlight, a meter's track); `strength` multiplies theme.highlightOpacity.
  function wash(tone, strength = 1) {
    return Qt.alpha(color(tone), strength * Config.theme.highlightOpacity);
  }
}
