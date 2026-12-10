import QtQuick
import qs

// One surface of a Stack: its content on a Surface, or on one behind each item the content lists in `parts` while `split`.
QtObject {
  // Unique within its Stack, which keeps each island by it and names it in `focus`.
  property string name
  property Component content
  // Nothing to show: it shows empty while an island farther from the edge shows, else stays out.
  property bool empty: false
  // Its own width, no wider than the screen leaves; unset (-1), the Stack's.
  property real width: -1
  // As wide as its content, no wider than the Stack, over `width`.
  property bool fits: false
  // Its sides take the theme's padding plus `inset`, so a row's content lines up across islands.
  property real padding: Config.theme.padding
  property real inset: 0
  // Shorter, its content sits against the screen's edge.
  property real minimumHeight: 0
  // While set, it keeps the tallest it has been, its content against the screen's edge, until it changes.
  property var holdKey: ""
  // Taller than its content, the content sits at its top, as a list reads down from the first row.
  property bool fromTop: false
  property bool split: false
  // Cut to what the screen leaves past the other islands.
  property bool cut: false
  // For a state (the island with the cursor); unset, the theme's border.
  property string tone: ""
  // Another island, by name, it hangs beside on the right, top edges level, outside the stack; stacked where the screen lacks the room.
  property string beside: ""
  // In the theme's `raised` colour, for an island that pops over the others.
  property bool raised: false

  signal clicked
  signal secondaryClicked
}
