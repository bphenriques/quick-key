import QtQuick
import Quickshell
import qs

Rectangle {
  readonly property real thickness: Config.theme.borderWidth / Metrics.ratio(QsWindow.window)

  implicitHeight: thickness
  implicitWidth: thickness
  color: Qt.alpha(Config.colors.border, Config.colors.border.a * Config.theme.dividerOpacity)
}
