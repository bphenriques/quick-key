import QtQuick

// In a gutter of `chars` characters, so a level's labels start together, and never narrower than the key.
Item {
  id: root

  property var key
  property bool paired: false
  property int chars: 1
  // While it cannot run now: a pair the bar's cursor takes, a letter while an input has the caret.
  property bool dim: false

  implicitWidth: Metrics.cell * Math.max(chars, label.text.length)
  implicitHeight: label.implicitHeight

  Label {
    id: label
    tone: root.dim ? "dim" : "primary"
    text: MenuKeys.label(root.key, root.paired)
  }
}
