import QtQuick
import QtQuick.Window
import qs

// A panel: the theme's background, outlined in its border colour, or in its tone for a state.
Rectangle {
  property string tone: ""

  color: Tone.surface()
  border.color: tone ? Tone.color(tone) : Config.colors.border
  border.width: Config.theme.borderWidth / Screen.devicePixelRatio
  radius: Config.theme.radius
}
