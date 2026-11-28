import QtQuick
import qs

// `value` follows `shown` over theme.animationDuration; `loaded` holds until faded out, so leaving is seen, not cut.
Item {
  id: root

  property bool shown: false
  property real value: shown ? 1 : 0
  readonly property bool loaded: value > 0
  // Off, `value` follows at once: for a fade inside a surface while it hides, as Label eases only while shown.
  property bool eases: true

  Behavior on value {
    enabled: root.eases

    NumberAnimation {
      duration: Config.theme.animationDuration
    }
  }
}
