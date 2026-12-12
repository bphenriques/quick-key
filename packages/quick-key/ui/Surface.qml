import QtQuick
import Quickshell
import qs

// The theme's background, outlined in its border colour, or in its tone for a state.
Rectangle {
  property string tone: ""
  property bool raised: false

  color: Tone.surface(undefined, raised)
  border.color: tone ? Tone.color(tone) : Config.colors.border
  // The window's ratio: Screen.devicePixelRatio rounds a fractional scale up (2 at 1.75), short of a whole pixel.
  border.width: Config.theme.borderWidth / (QsWindow.window?.devicePixelRatio ?? 1)
  radius: Config.theme.radius
}
