pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs

// Icon, an optional title, text elided to fit and a detail on the right; with a title, the text is a value beside it, right-aligned.
// Squeezed, the title keeps its width and value and detail shorten to `least` (a strong value with `keepsStrong`, none), so nothing leaves the island.
// Each label fills, as a layout fixes one that does not fill at its full width.
RowLayout {
  id: root

  property string glyph
  property string image
  // Never changes; what it reports follows on the right.
  property string title
  property string text
  property string detail
  // Before the detail (a mode, a submenu, a late task's alarm), icons the height of its text, in the detail's tone.
  property var detailGlyphs: []
  // The icon's, the title's and, without a title, the text's.
  property string tone: "normal"
  // What reports: the detail's, and with a title the text's too.
  property string valueTone: "dim"
  // Right after its title rather than on the right, for a row alone in reporting (an action in its level).
  property bool packed: false

  // All of a short value (80%, EN), else `chars` characters, and at least `keeps` of it.
  function least(label, chars) {
    const whole = Math.ceil(label.implicitWidth);
    return Math.max(whole <= short ? whole : chars * Metrics.cell, Math.min(whole, keeps));
  }
  // Six characters, rounded up as each width is, so a six-character value counts as short.
  readonly property real short: Math.ceil(6 * Metrics.cell)
  // What a crowded bar leaves each value (a crowded bar's share), so a short one stays whole beside a long one.
  property real keeps: 0
  // In a bar its detail shortens to `least`; a row's stays whole, its title giving way.
  property bool inBar: false
  // A bar's action: untitled, its text is its label, whole while `keeps` leaves each value past its floor in `least`, so values give way first.
  property bool holdsLabel: false
  readonly property bool labelHeld: holdsLabel && !titled
  // The whole widths `keeps` holds to: text and detail, but a strong value kept whole, a held label and a short value, which never gives.
  readonly property var values: [textLabel.visible && !(strong && keepsStrong) && !labelHeld ? textLabel : null, detailLabel.visible ? detailLabel : null]
    .filter(label => label).map(label => Math.ceil(label.implicitWidth)).filter(width => width > short)
  // The volume or brightness (0 to 1); below 0, none.
  property real meter: -1
  property string meterTone: "primary"
  // A colour that is data (a task's list), as a dot after the detail.
  property string swatch: ""
  // One that names the row (a calendar's), as a dot between icon and label, a row's spacing from each.
  property string dot: ""
  property bool struck: false
  // The one to find first (the clock).
  property bool strong: false
  // Squeezed, it stays whole, so the shortage falls on its neighbours (a bar's anchor).
  property bool keepsStrong: false
  property bool busy: false
  // Off where it stands in no column (see Icon).
  property bool squareIcon: true
  property bool iconHeld: false
  property bool labelShown: true
  readonly property bool titled: title !== ""
  // So a bar item tips it whole.
  readonly property bool cut: textLabel.truncated || detailLabel.truncated

  spacing: Config.theme.spacing

  Icon {
    busy: root.busy
    square: root.squareIcon
    glyph: root.glyph
    source: root.image
    holdsPlace: root.iconHeld
    tone: root.tone
  }

  Swatch {
    visible: root.dot !== ""
    size: Metrics.cell
    fill: root.dot || "transparent"
    tone: root.tone
  }

  Label {
    id: titleLabel
    visible: root.titled && root.labelShown
    // With no value beside it, pushing the detail to the right.
    Layout.fillWidth: true
    // Rounded up: a layout rounds sizes down, and a fraction short would elide the label.
    Layout.maximumWidth: root.packed || root.text !== "" ? Math.ceil(implicitWidth) : Number.POSITIVE_INFINITY
    Layout.minimumWidth: Math.ceil(implicitWidth)
    elide: Text.ElideRight
    tone: root.tone
    text: root.title
  }

  Label {
    id: textLabel
    visible: root.text !== "" && (root.titled || root.labelShown)
    // Packed, as wide as itself at most, still shortening when squeezed.
    Layout.fillWidth: true
    Layout.maximumWidth: root.packed ? Math.ceil(implicitWidth) : Number.POSITIVE_INFINITY
    // A short value (80%, EN) stays whole: only a longer one gives way.
    Layout.minimumWidth: root.strong && root.keepsStrong || root.labelHeld && root.keeps >= 2 * Metrics.cell ? Math.ceil(implicitWidth) : root.least(textLabel, 2)
    horizontalAlignment: root.titled && !root.packed ? Text.AlignRight : Text.AlignLeft
    elide: Text.ElideRight
    font.strikeout: root.struck
    strong: root.strong
    tone: root.titled ? root.valueTone : root.tone
    text: root.text
  }

  Repeater {
    model: root.detailGlyphs.length

    Icon {
      required property int index
      size: detailLabel.implicitHeight
      tone: root.valueTone
      glyph: root.detailGlyphs[index] ?? ""
    }
  }

  Label {
    id: detailLabel
    visible: root.detail !== ""
    Layout.fillWidth: true
    Layout.maximumWidth: Math.ceil(implicitWidth)
    Layout.minimumWidth: root.inBar ? root.least(detailLabel, root.labelHeld ? 2 : 4) : Math.ceil(implicitWidth)
    elide: Text.ElideRight
    horizontalAlignment: Text.AlignRight
    tone: root.valueTone
    text: root.detail
  }

  Swatch {
    visible: root.swatch !== ""
    size: Metrics.cell
    fill: root.swatch || "transparent"
    tone: root.tone
  }

  // A neighbour, not the value: the full gap, half of it from the row.
  Meter {
    visible: root.meter >= 0
    Layout.leftMargin: Config.theme.spacing / 2
    Layout.preferredWidth: Metrics.meterLength
    value: Math.max(0, root.meter)
    tone: root.meterTone
  }

  // Packed, what is left of the row stays empty after the value.
  Item {
    visible: root.packed
    Layout.fillWidth: true
  }
}
