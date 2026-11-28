import QtQuick
import qs

// Text in the theme font, coloured by `tone` (see Tone); `strong` for the one to find first (a heading, the clock, the item in use).
Text {
  id: root

  property string tone: "normal"
  property bool strong: false

  color: Tone.color(tone)
  // Only while shown: what changed while its surface was closed is there as it opens.
  Behavior on color {
    enabled: root.visible

    ColorAnimation {
      duration: Config.theme.animationDuration
    }
  }
  font.family: Config.theme.monospaceFont
  font.pointSize: Config.theme.fontSize
  font.bold: strong
  // Never rich text: stream titles can carry whole XML documents (Bauer Media radio does).
  textFormat: Text.PlainText
}
