import QtQuick

// As long as the share of a list shown (`fraction`), a line at least so a long list's stays seen; none while all of it shows.
Rectangle {
  property real fraction: 1

  visible: fraction < 1
  width: Metrics.thumbThickness
  height: parent ? Math.min(parent.height, Math.max(Metrics.line, parent.height * fraction)) : 0
  radius: width / 2
  color: Tone.color("dim")
}
