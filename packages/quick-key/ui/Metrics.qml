pragma Singleton

import QtQuick
import Quickshell
import qs

// The font's measures and the kit's fixed sizes, so sizes in characters or lines agree everywhere.
Singleton {
  // The font being monospace.
  readonly property real cell: cellMetrics.advanceWidth
  // As a Label draws one.
  readonly property real line: fontMetrics.height
  readonly property int itemPaddingX: 8
  readonly property int itemPaddingY: 5
  // Above a heading, so the month's title and a day's beside it start on one line.
  readonly property real headingPadding: Config.theme.spacing / 2
  // With its icon and label (a Label rounds its line up): what a level's height counts in.
  readonly property real row: Math.max(Math.ceil(line), Config.theme.iconSize) + 2 * itemPaddingY
  // A row's, less its island's padding past a bar's (half the theme's), so an input island is as tall as the bar.
  readonly property real prompt: Math.max(Math.ceil(line), row - Config.theme.padding / 2)
  // Between columns of rows (a level's, the keys a modifier reaches).
  readonly property real columnGap: Math.max(Config.theme.padding, cell)
  // About twelve characters: a column of actions, the least a fitted island's label takes, a title before its times fold.
  readonly property real labelMin: 12 * cell
  // The items a list numbers on its digits, 1 to 9.
  readonly property int digits: 9
  // Also its length in a row.
  readonly property int meterThickness: 6
  readonly property int meterLength: 48
  readonly property int thumbThickness: 3
  // The pop-up's level length and icon size: 160 and 28 at 11 points.
  readonly property int osdLength: Math.round(160 * Config.theme.fontSize / 11)
  readonly property int osdIconSize: Math.round(28 * Config.theme.fontSize / 11)

  // The window's own ratio of physical to logical pixels: Screen.devicePixelRatio rounds a fractional scale up (2 at 1.75).
  function ratio(window) {
    return window?.devicePixelRatio ?? 1;
  }

  // Its ink, whatever cell its font gives it; reading the font keeps a binding on it.
  function glyphWidth(glyph, size) {
    return glyphMetrics.tightBoundingRect(glyph).width * size * 0.75 / glyphMetrics.font.pointSize;
  }

  // Its font's line, unrounded: a Text rounds its height up, which would lift a glyph centred by it.
  function glyphLine(size) {
    return glyphMetrics.height * size * 0.75 / glyphMetrics.font.pointSize;
  }

  // As wide as a Label draws it, strong too: a monospace font's bold takes the same cells.
  function advance(text) {
    return fontMetrics.advanceWidth(text);
  }

  // At the icon size, in points as Icon draws a glyph.
  FontMetrics {
    id: glyphMetrics
    font.family: Config.theme.monospaceFont
    font.pointSize: Config.theme.iconSize * 0.75
  }

  TextMetrics {
    id: cellMetrics
    font: fontMetrics.font
    text: "0"
  }

  FontMetrics {
    id: fontMetrics
    font.family: Config.theme.monospaceFont
    font.pointSize: Config.theme.fontSize
  }
}
