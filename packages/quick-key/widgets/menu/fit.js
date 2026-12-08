.pragma library

// What a bar's actions hold to, pure, given the widths its layout draws, so the cursor arriving never folds or moves them (docs/src/menu.md).

// Glyphs alone when every label, `gap` apart, does not fit beside the widest legend the level can show and the slots, each `slotGap` before it.
// `at`: { room, actions: labelled widths, gap, legends: each legend's width, slots: visible slots' widths, slotGap }.
function glyphsAlone(at) {
  const actions = Array.from(at.actions ?? [], width => width || 0);
  if (actions.length === 0) return false;
  const legend = Math.max(0, ...Array.from(at.legends ?? []));
  const slots = Array.from(at.slots ?? []).reduce((sum, width) => sum + width + at.slotGap, 0);
  const labelled = actions.reduce((sum, width) => sum + width, 0) + (actions.length - 1) * at.gap;
  return labelled > at.room - slots - (legend > 0 ? legend + at.gap : 0);
}

// The details an action may show: with choices, each one's label lowercased when the one in use reads so, else only the one it shows.
// `shownOf` (Words.shownOf) for a `multiple` action, whose detail counts the choices shown: its widest count, all but one of them, held too.
function details(detail, choices, shownOf) {
  if (shownOf) {
    const total = Array.from(choices ?? []).length;
    const widest = total > 0 ? shownOf(total - 1, total) : "";
    return widest && widest !== detail ? [detail, widest] : [detail];
  }
  const each = Array.from(choices ?? []).map(choice => String(choice.desc ?? choice.id ?? "").toLowerCase());
  return each.includes(detail) ? [detail].concat(each.filter(other => other !== detail)) : [detail];
}
