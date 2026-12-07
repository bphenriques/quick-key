import QtQuick
import QtQuick.Window
import qs

Rectangle {
  readonly property real thickness: Config.theme.borderWidth / Screen.devicePixelRatio

  implicitHeight: thickness
  implicitWidth: thickness
  color: Config.colors.border
}
