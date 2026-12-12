import QtQuick
import qs.ui

Rectangle {
  property var plugin: null

  implicitWidth: 40
  implicitHeight: Metrics.line
  color: Tone.color(plugin ? "primary" : "alert")
}
