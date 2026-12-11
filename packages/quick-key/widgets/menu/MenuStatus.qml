import QtQuick
import qs.ui
import qs.builtins

// Its status by name, else icon and label; a row keeps the label with the status as value, a bar the status alone.
StatusLine {
  id: root

  property var item: ({})
  // The status alone, dim unless lit.
  property bool quiet: false
  // Its glyph alone, its value left to a tip.
  property bool glyphOnly: false

  readonly property string status: item.status ?? ""
  // Over the status's fields ("{song}"); after a | its detail, kept whole on the right ("{title}|{when}").
  readonly property string format: item.format ?? ""
  readonly property bool active: item.active ?? false
  // Its value follows its label, with the status's meter.
  readonly property bool inLevel: item.inLevel ?? false
  // Warning on a late task's date.
  readonly property string itemTone: item.tone ?? ""
  readonly property var shape: Statuses.of(status, Statuses.pinned(item))
  // Waybar's "{icon}": in a bar its icon alone, the status's own value in its tip.
  readonly property bool iconAlone: format === "{icon}"
  // Without what the glyph already says (Bluetooth off).
  readonly property var value: format && !iconAlone ? Statuses.value({}, shape.fields, format)
    : quiet && !item.icon && !iconAlone && shape.barFormat ? Statuses.value({}, shape.fields, shape.barFormat) : shape
  // A spinner while working, its tone otherwise, as every surface draws Phase.
  readonly property bool statusBusy: shape.phase === "working"

  glyph: item.icon || shape.glyph
  image: item.image ?? ""
  iconHeld: item.iconHeld ?? false
  swatch: item.swatch ?? ""
  dot: item.dot ?? ""
  busy: item.busy ?? false
  squareIcon: !quiet
  title: status && !quiet ? item.desc ?? "" : ""
  text: glyphOnly ? "" : status ? value.text : item.desc ?? ""
  detail: glyphOnly ? "" : status ? value.detail : item.detail ?? ""
  detailGlyphs: status ? value.glyphs ?? [] : item.glyphs ?? []
  // The bar's anchor (the clock), or on a row what is in use, so colour is not all that says so.
  strong: shape.strong || (!status && active)
  keepsStrong: quiet
  // Each output's volume, lit while in use; unset, the status's in its level, else none.
  meter: item.meter !== undefined ? item.meter : inLevel ? shape.meter : -1
  meterTone: item.meter !== undefined ? (active ? "primary" : "dim") : shape.muted ? "dim" : "primary"
  // Over a format, which shows other fields, the tone of the first field shown that has one.
  readonly property string statusTone: format && !iconAlone ? (format.match(/\{\w+\}/g) ?? []).map(field => shape.fieldTones[field.slice(1, -1)]).find(tone => tone) ?? "" : shape.tone
  // Lit while on; what is not lit dims, but for the strong one.
  readonly property string barTone: statusTone || Phase.tone(shape.phase) || (active || shape.active ? "primary" : strong ? "normal" : "dim")
  readonly property string ownValueTone: itemTone || statusTone || Phase.tone(shape.phase)

  // With a status, its label and icon stay plain and its value takes the tone; without one, a listed item's look.
  tone: item.done ? "dim" : quiet ? barTone : status || !active ? "normal" : "primary"
  valueTone: item.done ? "dim" : (status ? ownValueTone : itemTone) || (active ? "primary" : "dim")
  // A ticked task still runs.
  struck: !!item.done

  // For a tip: what it shows, whole; and its label with its value, which its glyph alone leaves out.
  readonly property string whole: [title, text, detail].filter(part => part).join(", ")
  readonly property string named: [item.desc ?? ""].concat(status ? [value.text, value.detail] : [item.detail ?? ""]).filter(part => part).join(", ")
  // A plugin's own, which replaces either.
  readonly property string tooltip: shape.tooltip
}
