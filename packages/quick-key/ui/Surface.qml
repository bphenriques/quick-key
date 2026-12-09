import QtQuick
import QtQuick.Window
import qs

// The theme's background, outlined in its border colour, or in its tone for a state.
Rectangle {
  property string tone: ""
  property int depth: 0

  color: Tone.surface(undefined, depth)
  border.color: tone ? Tone.color(tone) : Config.colors.border
  border.width: Config.theme.borderWidth / Screen.devicePixelRatio
  radius: Config.theme.radius
}
