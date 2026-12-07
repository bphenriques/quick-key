import QtQuick
import qs
import "colours.js" as Colours

// A dot in a colour that is data, not the theme's (a calendar's), or a bar when stretched; a dim tone dims it like text.
Rectangle {
  // A colour, or one written as CSS writes it (#rrggbbaa).
  property var fill: "transparent"
  property string tone: "normal"
  property real size: Config.theme.fontSize
  readonly property color shade: Colours.qt(fill)

  implicitWidth: size
  implicitHeight: size
  radius: Math.min(width, height) / 2
  color: tone === "dim" ? Qt.alpha(shade, Config.theme.dimOpacity) : shade
}
