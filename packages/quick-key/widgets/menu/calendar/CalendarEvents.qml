pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs
import qs.services
import qs.ui

// Every event under a heading per day (Calendar.timeline), from the selected day on, the focused one kept in view.
ListView {
  id: root

  required property var selected
  property string focused: ""
  // The focused event shown whole, in place of the rows.
  property bool details: false
  // Today's past events a row each (CalendarModel.unfolded).
  property bool unfolded: false

  signal picked(var row)

  readonly property string selectedKey: Clock.dayKey(selected)

  // Kept apart from `model`, which cannot be read while ListView replaces it.
  readonly property var rows: Calendar.rowsFrom(selectedKey, earlierIds ? earlierIds.split("\n") : [])

  // A string, so the clock's minute rebuilds the rows only as an event ends.
  readonly property string earlierIds: unfolded ? "" : Calendar.earlierIds().join("\n")

  // Keys, the role sections need, each delegate reading its row by index: ListView copies an array of objects whole (17 ms for a year's).
  model: rows.map(row => row.key)

  clip: true
  spacing: Config.theme.spacing / 2
  boundsBehavior: Flickable.StopAtBounds
  interactive: !details
  // A ListView eases a highlight onto its current row as rows move, drawing for seconds after each open, and makes the first current on a count change.
  onCountChanged: currentIndex = -1

  readonly property var detailRow: details ? rows[Calendar.rowAt(rows, focused)] ?? null : null

  // The focused event, else the selected day; today rests on its first timed event not over yet when the day's start leaves it out.
  function follow() {
    // Its height can be set before its rows exist.
    if (!rows) return;
    const at = focused ? Calendar.rowAt(rows, focused) : Calendar.span(rows, selectedKey)[0];
    if (!rows[at]) return;
    positionViewAtIndex(at, focused ? ListView.Contain : ListView.Beginning);
    // Rows for a new size are made as the window next draws: until then itemAtIndex has none to measure.
    forceLayout();
    showHeading(at, !focused);
    const now = focused ? at : Calendar.firstOn(rows, selectedKey);
    const item = itemAtIndex(now);
    if (now > at && !(item && fits(item.y, item.height))) positionViewAtIndex(now, ListView.Beginning);
  }

  // The heading on top when `top`: ListView leaves either to its estimate of what is above.
  function showHeading(at, top) {
    const item = itemAtIndex(at);
    if (item && rows[at - 1]?.key !== rows[at].key && (top || item.y - contentY < headingHeight))
      contentY = Math.max(originY, item.y - headingHeight);
  }

  // Rows changed under the same keys (an event retitled) signal nothing, and need not: each delegate rereads its row by index.
  onModelChanged: follow()
  // Kept built while closed, or docked: shown again, it rests where a new one would.
  onVisibleChanged: if (visible) follow()
  onSelectedKeyChanged: follow()
  onFocusedChanged: follow()
  onHeightChanged: follow()
  // A row's height follows the width (folded), which the level lays out after the height.
  onWidthChanged: follow()

  // All day, else start to end; one running past `day` says when it ends (to Sat 18:00), to the minute when `whole`.
  function times(event, day, whole) {
    const dayEnd = new Date(day.getFullYear(), day.getMonth(), day.getDate() + 1);
    // An all-day event ends at the midnight after its last day.
    const last = event.allDay ? new Date(event.end - 1) : event.end;
    const ends = event.end > dayEnd ? Words.until(whole ? Clock.when(last, !event.allDay) : Clock.dayAfter(last, day, !event.allDay)) : "";
    if (event.allDay || (event.start <= day && event.end >= dayEnd)) return [Words.allDay, ends];
    if (event.start < day) return [Words.until(Clock.time(event.end)), ""];
    if (ends) return [Clock.time(event.start), ends];
    return [event.end > event.start ? Words.range(Clock.time(event.start), Clock.time(event.end)) : Clock.time(event.start), ""];
  }

  // The longest the time column says (to Sat 18:00, to 28 Nov), so titles start together.
  readonly property int timeChars: {
    const from = new Date(2000, 0, 1);
    const time = Clock.time(new Date(2000, 0, 1, 12, 30));
    // Each weekday within a week of `from`, then each month's date beyond it.
    const ends = Array.from({ length: 19 }, (_, i) => i < 7 ? new Date(2000, 0, 1 + i, 12, 30) : new Date(2000, i - 7, 28, 12, 30));
    return Math.max(...ends.map(end => Words.until(Clock.dayAfter(end, from, true)).length), Words.range(time, time).length, Words.allDay.length);
  }
  readonly property real swatchWidth: Config.theme.fontSize / 4
  // Below about 12 characters left for titles, the times fold into each title's second line.
  readonly property bool folded: width - 2 * Metrics.itemPaddingX - swatchWidth - timeChars * Metrics.cell - 2 * Config.theme.spacing < 12 * Metrics.cell

  // Two for an end, a place, or times folded under the title.
  function lineCount(row) {
    if (!row?.event) return 1;
    return folded || times(row.event, row.day)[1] || row.event.location ? 2 : 1;
  }

  function rowHeight(row) {
    return lineCount(row) * Metrics.line + 2 * Metrics.itemPaddingY;
  }

  // A sliver of a row reads as a glitch, at either edge.
  function fits(y, height) {
    return y >= contentY - 1 && y + height <= contentY + root.height + 1;
  }

  readonly property real headingPadding: Config.theme.spacing / 2
  readonly property real headingHeight: Metrics.line + headingPadding
  // The footer lets it scroll to the top as any other day does.
  readonly property real lastDayHeight: {
    const last = rows.length ? rows[rows.length - 1].key : "";
    return rows.slice(Calendar.span(rows, last)[0]).reduce((sum, row) => sum + rowHeight(row) + spacing, headingHeight);
  }

  footer: Item {
    width: root.width
    height: Math.max(0, root.height - root.lastDayHeight)
  }

  section.property: "modelData"
  // Pinned on top, a heading would need a fill of its own over a translucent panel.
  section.labelPositioning: ViewSection.InlineLabels
  // ListView reuses a heading and shows it again itself, so what hides it is inside, not its own `visible`.
  section.delegate: Item {
    id: group
    required property string section
    // Apart from the check below, which reruns on each scroll frame.
    readonly property real firstHeight: root.rowHeight(root.rows[Calendar.span(root.rows, group.section)[0]])

    width: root.width
    implicitHeight: heading.implicitHeight

    Item {
      anchors.fill: parent
      // A heading alone at the bottom says nothing.
      visible: !root.details && root.fits(group.y, group.height + group.firstHeight)

      DayHeading {
        id: heading
        day: Clock.parse(group.section)
      }
    }
  }

  component DayHeading: Label {
    required property var day

    leftPadding: Metrics.itemPaddingX
    topPadding: root.headingPadding
    tone: "dim"
    strong: true
    text: Clock.heading(day)
  }

  delegate: ListItem {
    id: row
    required property int index
    readonly property var item: root.rows[index] ?? ({})
    readonly property var event: item.event
    // This row is the line today's past events fold into.
    readonly property var earlier: item.earlier ?? null
    readonly property string earlierTitles: earlier ? earlier.map(event => event.title).join(", ") : ""
    readonly property var lines: event ? root.times(event, item.day) : ["", ""]
    readonly property bool twoLines: root.lineCount(item) === 2
    // What is over dims, so what is ahead stands out.
    readonly property string textTone: event && event.end > Clock.date ? "normal" : "dim"

    width: ListView.view.width
    // By counted height: hidden, its layout never updates, so the height it last laid out could keep it hidden.
    visible: !root.details && root.fits(y, root.rowHeight(item))
    enabled: !!event
    dimsWhenDisabled: false
    current: !!event && item.id === root.focused
    onActivated: root.picked(item)

    Label {
      visible: !row.event && !row.earlier
      tone: "dim"
      // Dayless only past a shrunk list's end, until ListView drops the row.
      text: !row.item.day || Calendar.synced(row.item.day) ? Words.noEvents : Words.notSynced
    }

    Swatch {
      visible: !!row.event || !!row.earlier
      Layout.fillHeight: true
      size: root.swatchWidth
      fill: row.event?.color ?? "transparent"
      // Dimmed, transparent would turn black: the folded line keeps the place, not a colour.
      tone: row.event ? row.textTone : "normal"
    }

    ColumnLayout {
      visible: (!!row.event || !!row.earlier) && !root.folded
      // Whole pixels: the layout snaps a width to them, and a fraction short cuts the longest time to an ellipsis.
      Layout.minimumWidth: Math.ceil(root.timeChars * Metrics.cell)
      Layout.maximumWidth: Layout.minimumWidth
      Layout.alignment: Qt.AlignTop
      spacing: 0

      Label {
        Layout.fillWidth: true
        elide: Text.ElideRight
        tone: row.textTone
        text: row.earlier ? Words.earlier(row.earlier.length) : row.lines[0]
      }

      Label {
        visible: row.twoLines
        Layout.fillWidth: true
        elide: Text.ElideRight
        tone: "dim"
        text: row.lines[1]
      }
    }

    ColumnLayout {
      visible: !!row.event || !!row.earlier
      Layout.fillWidth: true
      Layout.alignment: Qt.AlignTop
      spacing: 0

      Label {
        Layout.fillWidth: true
        elide: Text.ElideRight
        tone: row.textTone
        text: !row.earlier ? row.event?.title ?? "" : root.folded ? Words.beside([Words.earlier(row.earlier.length), row.earlierTitles]) : row.earlierTitles
      }

      Label {
        visible: row.twoLines
        Layout.fillWidth: true
        elide: Text.ElideRight
        tone: "dim"
        text: root.folded ? Words.beside([row.lines.filter(line => line).join(" "), row.event?.location]) : row.event?.location ?? ""
      }
    }
  }

  // In place of the rows until Escape: a change of surface, as opening a level is.
  ColumnLayout {
    // Not among the rows, so it holds still at the top.
    parent: root
    visible: !!root.detailRow
    width: root.width
    spacing: 0

    DayHeading {
      day: root.detailRow?.day ?? Clock.date
    }

    ListItem {
      Layout.fillWidth: true
      current: true

      Swatch {
        Layout.fillHeight: true
        size: root.swatchWidth
        fill: root.detailRow?.event?.color ?? "transparent"
      }

      ColumnLayout {
        Layout.fillWidth: true
        spacing: 0

        Label {
          Layout.fillWidth: true
          wrapMode: Text.Wrap
          strong: true
          text: root.detailRow?.event?.title ?? ""
        }

        DetailLine {
          text: root.detailRow ? root.times(root.detailRow.event, root.detailRow.day, true).filter(line => line).join(" ") : ""
        }

        DetailLine {
          text: root.detailRow?.event?.location ?? ""
        }

        DetailLine {
          text: Calendar.calendarOf(root.detailRow?.event)
        }
      }
    }
  }

  // A line under the details' title, none while it has nothing to say.
  component DetailLine: Label {
    visible: text !== ""
    Layout.fillWidth: true
    wrapMode: Text.Wrap
    tone: "dim"
  }
}
