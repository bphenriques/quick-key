import QtQuick
import qs
import "colours.js" as Colours

// A colour that is data, not the theme's (a calendar's), as a dot or a stretched bar; a dim tone dims it like text.
Rectangle {
  // Or one as CSS writes it (#rrggbbaa).
  property var fill: "transparent"
  property string tone: "normal"
  property real size: Config.theme.fontSize
  readonly property color shade: Colours.qt(fill)

  implicitWidth: size
  implicitHeight: size
  radius: Math.min(width, height) / 2
  color: tone === "dim" ? Qt.alpha(shade, Config.theme.dimOpacity) : shade
}
