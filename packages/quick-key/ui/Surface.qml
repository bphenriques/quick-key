import QtQuick
import Quickshell
import qs

// The theme's background, outlined in its border colour, or in its tone for a state.
Rectangle {
  property string tone: ""
  property bool raised: false

  color: Tone.surface(undefined, raised)
  border.color: tone ? Tone.color(tone) : Config.colors.border
  border.width: Config.theme.borderWidth / Metrics.ratio(QsWindow.window)
  radius: Config.theme.radius
}
