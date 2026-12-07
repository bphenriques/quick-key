import QtQuick
import qs

// One surface of a Stack: its content on a Surface, or on one behind each item the content lists in `parts` while `split`.
QtObject {
  // Unique within its Stack, which keeps each island by it; what the Stack's `focus` names to give it the keys.
  property string name
  property Component content
  // Nothing to show: it shows empty while an island farther from the edge shows, else stays out.
  property bool empty: false
  // Its own width, no wider than the screen leaves; unset (-1), the Stack's.
  property real width: -1
  // Above and below the content; its sides take the theme's padding plus `inset`, so a row's content lines up across islands.
  property real padding: Config.theme.padding
  property real inset: 0
  // Its least height: shorter, its content sits against the screen's edge.
  property real minimumHeight: 0
  // While set, it keeps the tallest it has been, its content against the screen's edge, until it changes.
  property var holdKey: ""
  // Taller than its content, the content sits at its top instead, as a list's rows read down from the first.
  property bool fromTop: false
  property bool split: false
  // Cut to what the screen leaves past the other islands, when it must be.
  property bool cut: false
  // Its outline's tone, for a state (the island with the cursor); unset, the theme's border.
  property string tone: ""

  signal clicked
  signal secondaryClicked
}
