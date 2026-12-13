import QtQuick
import Quickshell
import qs

Rectangle {
  // The window's ratio: Screen.devicePixelRatio rounds a fractional scale up (2 at 1.75), short of a whole pixel.
  readonly property real thickness: Config.theme.borderWidth / (QsWindow.window?.devicePixelRatio ?? 1)

  implicitHeight: thickness
  implicitWidth: thickness
  color: Qt.alpha(Config.colors.border, Config.colors.border.a * Config.theme.dividerOpacity)
}
