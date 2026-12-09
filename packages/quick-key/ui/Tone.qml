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

  // At the theme's opacity unless given; `depth` mixes in that many theme.depthStep of the foreground.
  function surface(opacity = Config.theme.surfaceOpacity, depth = 0) {
    return Qt.alpha(Qt.tint(Config.colors.background, Qt.alpha(Config.colors.foreground, depth * Config.theme.depthStep)), opacity);
  }

  // Behind something (a highlight, a meter's track); `strength` multiplies theme.highlightOpacity.
  function wash(tone, strength = 1) {
    return Qt.alpha(color(tone), strength * Config.theme.highlightOpacity);
  }
}
