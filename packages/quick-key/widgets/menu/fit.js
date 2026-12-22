.pragma library

// What a crowded bar folds and cuts, and a bar alone's width, pure, given the widths its layout draws, so the cursor never folds or moves them (menu-detail.md).

// The room a bar takes whole: a bar alone's name (`head`), its actions `gap` apart, the widest legend the level can show, the slots each `slotGap` before it.
// `at`: { head, actions: their widths, gap, legends: each legend's width, slots: visible slots' widths, slotGap }.
function wants(at) {
  const actions = Array.from(at.actions ?? [], width => width || 0);
  const legend = Math.max(0, ...Array.from(at.legends ?? []));
  const slots = Array.from(at.slots ?? []).reduce((sum, width) => sum + width + at.slotGap, 0);
  const labelled = actions.reduce((sum, width) => sum + width, 0) + (actions.length - 1) * at.gap;
  return (at.head ?? 0) + Math.max(0, labelled + (legend > 0 ? legend + at.gap : 0)) + slots;
}

// Glyphs alone when the labels do not fit in `room` (wants, `actions` the labelled widths), and only when every action has a glyph (`glyphs`),
// so a bar never mixes glyphs alone with labels; else its text gives way (waterline).
function glyphsAlone(at) {
  const actions = Array.from(at.actions ?? []);
  return actions.length > 0 && actions.every((_, i) => at.glyphs?.[i]) && wants(at) > at.room;
}

// A bar's measures, which never follow what it decides (MenuBar.widths): `gap` between its parts, `actionGap` between actions, `head` a bar alone's name,
// `labelled` and `folded` its actions' widths, `glyphs` which fold, `legends` each legend's, `actionsShown` and `count` its actions,
// and each slot's { shown, wanted, least } (`left`, `centre`, `right`). Each decision below reads one step of the latches MenuBar keeps between them.

const sides = ["left", "centre", "right"];

function slotWidths(w) {
  return sides.map(side => w[side]).filter(slot => slot.shown).map(slot => slot.wanted);
}

// The widest legend the cursor may add, an action gap past any action.
function legendRoom(w) {
  const widest = Math.max(0, ...Array.from(w.legends ?? []));
  return widest > 0 && w.count > 0 ? widest + w.actionGap : widest;
}

// Centred, what each side has of `room`.
function half(w, room) {
  return (room - w.centre.wanted) / 2 - w.gap;
}

// Whether each side's least fits its half, the actions' name and widest legend on the left's.
function halvesFit(w, half) {
  const actions = w.actionsShown ? legendRoom(w) + w.head + w.gap : 0;
  return Math.max(w.left.least + actions, w.right.least) <= half;
}

// Glyphs alone, the labels not fitting `room`, or centred their side's `half`; `at`: { room, centred, half }.
function crowded(w, at) {
  const room = at.centred ? at.half : at.room;
  const slots = at.centred ? [w.left.wanted] : slotWidths(w);
  return glyphsAlone({
    room, head: w.head, actions: w.labelled, glyphs: w.glyphs, gap: w.actionGap, legends: w.legends, slots, slotGap: w.gap
  });
}

// What the bar takes whole, as its level's `fold` folds it.
function wanted(w, fold) {
  const actions = fold === "icons" ? w.folded : w.labelled;
  return wants({ head: w.head, actions, gap: w.actionGap, legends: w.legends, slots: slotWidths(w), slotGap: w.gap });
}

// Every text shortened, what the bar still takes: centred, the centre whole and the right its half.
function needed(w, centred, half) {
  const least = {
    left: w.left.least,
    centre: centred ? w.centre.wanted : w.centre.least,
    right: centred ? half : w.right.least
  };
  let sum = w.actionsShown ? legendRoom(w) + w.head : -w.gap;
  for (const side of sides) {
    if (w[side].shown) sum += least[side] + w.gap;
  }
  return sum;
}

// What each value keeps (waterline), in the whole bar and, centred, each side in its half: { all, left, right }.
// `at`: { room, centred, half, compact, values: each part's value widths ({ actions, left, centre, right }) }.
function keeps(w, at) {
  const within = (values, wanted, room) =>
    waterline(values, values.reduce((left, width) => left + width, room - wanted));
  const labels = at.compact ? w.folded : w.labelled;
  const actions = wants({ head: w.head, actions: labels, gap: w.actionGap, legends: w.legends });
  const slots = slotWidths(w).reduce((sum, width) => sum + width + w.gap, 0);
  const shown = sides.filter(side => w[side].shown);
  const values = at.values.actions.concat(...shown.map(side => at.values[side]));
  const all = within(values, slots + (w.actionsShown ? actions : -w.gap), at.room);
  if (!at.centred) return { all, left: all, right: all };
  const beforeLeft = w.actionsShown ? actions + w.gap : 0;
  const left = within(at.values.actions.concat(at.values.left), beforeLeft + w.left.wanted, at.half);
  const right = within(at.values.right, w.right.wanted, at.half);
  return { all, left, right };
}

// Beside a glyph shown alone, the value stays while it warns, or counts what a show-or-hide list leaves out (`2/3`): state the keys never hide.
function keepsValue(tone, hides) {
  return tone === "warning" || tone === "alert" || !!hides;
}

// The details an action may show: with choices, each one's brief or else label lowercased when the one in use reads so, else only the one it shows.
// `shownOf` (Words.shownOf) for a `multiple` action, whose detail counts the choices shown: its widest count, all but one of them, held too.
function details(detail, choices, shownOf) {
  if (shownOf) {
    const total = Array.from(choices ?? []).length;
    const widest = total > 0 ? shownOf(total - 1, total) : "";
    return widest && widest !== detail ? [detail, widest] : [detail];
  }
  const each = Array.from(choices ?? []).map(choice => choice.brief ?? String(choice.desc ?? choice.id ?? "").toLowerCase());
  return each.includes(detail) ? [detail].concat(each.filter(other => other !== detail)) : [detail];
}

// A slot's runs, each [first, last] of its shown items: a group's (`pill`) apart, the items outside groups ("") together, a run of none shown left out.
function runs(parts) {
  return Array.from(parts ?? []).reduce((all, part, i) => {
    if (!part.shown) return all;
    const last = all[all.length - 1];
    if (last && parts[last[1]].pill === part.pill) last[1] = i;
    else all.push([i, i]);
    return all;
  }, []);
}

// What each value in a crowded bar keeps, so the longest give way first and a short one only once they are as short; Infinity while all fit, 0 when none can give.
// `values`: each value's whole width; `room`: what they share.
function waterline(values, room) {
  const sorted = Array.from(values ?? [], width => width || 0).sort((a, b) => a - b);
  let left = room;
  for (let i = 0; i < sorted.length; i++) {
    const rest = sorted.length - i;
    if (sorted[i] * rest > left) return Math.max(0, left / rest);
    left -= sorted[i];
  }
  return left < 0 ? 0 : Number.POSITIVE_INFINITY;
}
