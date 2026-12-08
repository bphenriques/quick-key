pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

// Keys a level takes beyond its rows, on one line; a single key also takes a click.
RowLayout {
  id: root

  // [{ key, what, clickable, dim }], a key being a name or a pair of names (["Left", "Right"]); a `?` entry's desc, lowercased, stands in for what.
  // `dim` for a key that cannot run now: it keeps its place but takes no click.
  property var keys: []
  // 0 to sit on a line of text.
  property real verticalPadding: Metrics.itemPaddingY

  signal picked(var key)

  spacing: 0

  Repeater {
    model: root.keys.length

    // A pair names no one key, so only `clickable` entries take a click.
    ListItem {
      id: entry
      required property int index
      readonly property var hint: root.keys[index] ?? ({})

      enabled: !!hint.clickable && !hint.dim
      verticalPadding: root.verticalPadding
      dimsWhenDisabled: false
      onActivated: root.picked(entry.hint.key)

      // A range no key reaches (an action's choices past nine) has none.
      KeyHint {
        visible: key !== ""
        key: entry.hint.key ?? ""
        paired: true
        tone: entry.hint.dim ? "dim" : "primary"
      }

      Label {
        tone: "dim"
        text: entry.hint.what ?? (entry.hint.desc ?? "").replace(/^./, first => first.toLowerCase())
      }
    }
  }
}
