import QtQuick

// As long as the share of a list shown (`fraction`); none while all of it shows.
Rectangle {
  property real fraction: 1

  visible: fraction < 1
  width: Metrics.thumbThickness
  height: parent ? parent.height * fraction : 0
  radius: width / 2
  color: Tone.color("dim")
}
