import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.builtins
import qs.services
import qs.ui
import qs.widgets.menu
import qs.widgets.menu.calendar

// The events are events.json's, around 12 November 2026; the clock starts at noon that day (default.nix).
ShellRoot {
  id: root

  // Before a case scrolled them away.
  property real rested: -1

  function times(title, day) {
    const row = Calendar.timeline.find(row => row.event.title === title && row.key === Clock.dayKey(day));
    return events.times(row.event, row.day).join("|");
  }

  // The visible dim text under `item`, depth first.
  function dimLines(item) {
    const own = item.tone === "dim" && item.visible && item.text ? [item.text] : [];
    return own.concat(...Array.from(item.children ?? []).map(child => root.dimLines(child)));
  }

  // Whole, as a sync does.
  function write(json) {
    Quickshell.execDetached(["sh", "-c", 'printf "%s" "$2" > "$1.tmp" && mv "$1.tmp" "$1"', "sh", Config.calendar.file, JSON.stringify(json)]);
  }

  Suite {
    id: suite
    cases: [
      {
        name: "the month's title starts as low as a day's heading beside it",
        until: () => {
          const title = Array.from(month.children).find(child => child.text === month.title);
          return title.y + title.topPadding === Metrics.headingPadding && Metrics.headingPadding > 0;
        }
      },
      {
        name: "an event shows on every day it overlaps, all-day ones first",
        until: () => Calendar.timeline.map(row => row.key.slice(8) + " " + row.event.title).join() ===
          "12 Holiday,12 Night shift,13 Night shift,14 Night shift,20 Trip,21 Trip,25 Call,26 Standup,26 Standup"
      },
      {
        name: "a day gives its events and their colours, each once in the file's calendar order, for the month's dots",
        until: () => Calendar.eventsOn(new Date(2026, 10, 12)).map(event => event.title).join() === "Holiday,Night shift"
          && Calendar.colorsOn(new Date(2026, 10, 12)).join() === "#4285f4,#33b679" && Calendar.colorsOn(new Date(2026, 10, 15)).length === 0
      },
      {
        name: "the calendars action's choices are the file's calendars in order, on while shown, with their colour; a hidden one's events show nowhere until chosen again, the action and the calendars status counting those shown",
        until: () => {
          const titles = () => Calendar.timeline.map(row => row.event.title);
          const action = Actions.builtin.calendars;
          const rows = () => action.choices();
          const listed = action.multiple && rows().map(row => [row.desc, row.active ? "shown" : "hidden", row.dot].join(" ")).join()
            === "work shown #4285f4,home shown #33b679,birthdays hidden #f6bf26";
          const count = () => Statuses.of("calendars").detail === action.detail() ? action.detail() : "differ";
          const byFile = !titles().includes("Birthday") && count() === "2/3";
          action.choose(rows()[0].id);
          const hidden = !titles().some(title => ["Night shift", "Call", "Standup"].includes(title)) && Calendar.colorsOn(new Date(2026, 10, 12)).join() === "#33b679"
            && !rows()[0].active && Kept.value("calendar.hidden").work === true && count() === "1/3";
          action.choose(rows()[0].id);
          action.choose(rows()[2].id);
          const shown = titles().includes("Birthday") && titles().includes("Night shift") && count() === "";
          action.choose(rows()[2].id);
          return listed && byFile && hidden && shown && JSON.stringify(Kept.value("calendar.hidden")) === "{}";
        }
      },
      {
        name: "a timed event's times take one line; one running past its day says when it ends, a middle day all day",
        until: () => [
          times("Standup", new Date(2026, 10, 26)), times("Call", new Date(2026, 10, 25)),
          times("Night shift", new Date(2026, 10, 12)), times("Night shift", new Date(2026, 10, 13)), times("Night shift", new Date(2026, 10, 14)),
          times("Trip", new Date(2026, 10, 20)), times("Trip", new Date(2026, 10, 21))
        ].join() === "09:00–09:15|,09:00|,22:00|to Sat 01:00,All day|to Sat 01:00,to 01:00|,All day|to Sat,All day|"
      },
      {
        name: "a timed event ending a week or more on says its date alone, as wide as the time column holds, and its time in the details",
        until: () => {
          const day = new Date(2026, 10, 23);
          const far = { start: new Date(2026, 10, 23, 9), end: new Date(2026, 10, 30, 18), allDay: false };
          const near = { start: new Date(2026, 10, 23, 9), end: new Date(2026, 10, 28, 18), allDay: false };
          const column = events.times(far, day);
          return column.join("|") === "09:00|to 30 Nov" && events.times(near, day).join("|") === "09:00|to Sat 18:00"
            && column[1].length <= events.timeChars && events.times(far, day, true)[1].endsWith(" 18:00");
        }
      },
      {
        name: "the days the file was synced over are known, so a day past them is not taken for one without events",
        until: () => Calendar.synced(new Date(2026, 10, 12)) && Calendar.synced(new Date(2027, 10, 12))
          && !Calendar.synced(new Date(2027, 10, 13)) && !Calendar.synced(new Date(2026, 8, 10))
      },
      {
        name: "the keys reaching one of today's events that are over unfold them, and stepping back folds them again",
        until: () => {
          const now = Clock.date.getTime();
          const today = Clock.dayKey(Clock.date);
          calendar.select(new Date());
          calendar.focus({ id: "next", key: today, day: new Date(), event: { allDay: false, end: new Date(now + 3600000) } });
          const ahead = calendar.unfolded;
          calendar.focus({ id: "over", key: today, day: new Date(), event: { allDay: false, end: new Date(now - 60000) } });
          calendar.focus({ id: "next", key: today, day: new Date(), event: { allDay: false, end: new Date(now + 3600000) } });
          const kept = calendar.unfolded;
          calendar.stepBack();
          return !ahead && kept && !calendar.unfolded;
        }
      },
      {
        name: "on a narrow list the times fold under each title",
        until: () => !events.folded && narrow.folded && events.lineCount(Calendar.timeline[6]) === 1 && narrow.lineCount(Calendar.timeline[6]) === 2
      },
      {
        name: "the events follow the selected day from one day with events to another",
        start: () => events.selected = new Date(2026, 10, 25),
        until: () => events.contentY > 0
      },
      {
        name: "the last day scrolls to the top as any other, under its heading",
        start: () => events.selected = new Date(2026, 10, 26),
        until: () => {
          const item = events.itemAtIndex(events.rows.findIndex(row => row.key === "2026-11-26"));
          return !!item && Math.abs(item.y - events.contentY - events.headingHeight) < 1;
        }
      },
      {
        name: "shown again, the events rest where new ones would, a scroll away dropped",
        start: () => {
          root.rested = shownAgain.contentY;
          shownAgain.positionViewAtBeginning();
          shownAgain.visible = false;
          shownAgain.visible = true;
        },
        // Within a heading: ListView places what is above from its estimate.
        until: () => root.rested > shownAgain.originY && Math.abs(shownAgain.contentY - root.rested) <= shownAgain.headingHeight
      },
      {
        name: "no row is current, so nothing eases after the rows as they move",
        until: () => shownAgain.count > 0 && shownAgain.currentIndex === -1 && events.count > 0 && events.currentIndex === -1
      },
      {
        name: "after the width changes, a day's heading shows only with its first row whole under it",
        start: () => widened.width = 400,
        until: () => {
          // Headings are the list's items with a section; each holds the heading that hides.
          const headings = Array.from(widened.contentItem.children).filter(item => item.section !== undefined && item.children[0]?.visible);
          const first = heading => widened.itemAtIndex(widened.rows.findIndex(row => row.key === heading.section));
          return !widened.folded && headings.length > 1 && headings.every(heading => first(heading)?.visible);
        }
      },
      {
        name: "Return on a focused event shows it whole, its legend then dimming Return; Escape hides it, then leaves the event",
        until: () => {
          const dim = () => calendar.legend.find(key => key.key === "Return")?.dim;
          calendar.select(new Date(2026, 10, 12));
          calendar.handleKey("Return");
          const focused = calendar.focused !== "" && !calendar.details && dim() === false;
          calendar.handleKey("Return");
          const shown = calendar.details && dim() === true;
          return focused && shown && calendar.stepBack() && !calendar.details && calendar.focused !== ""
            && calendar.stepBack() && calendar.focused === "" && !calendar.stepBack();
        }
      },
      {
        name: "the legend dims Return without an event on or after the selected day for it to focus",
        until: () => {
          const dim = () => calendar.legend.find(key => key.key === "Return")?.dim;
          calendar.select(new Date(2026, 10, 27));
          const after = dim();
          calendar.select(new Date(2026, 10, 26));
          return after === true && dim() === false;
        }
      },
      {
        name: "an event's details take the place of the rows, which hold still, until they close, a dim line naming its calendar",
        start: () => {
          events.selected = new Date(2026, 10, 12);
          events.focused = Calendar.timeline[1].id;
          events.details = true;
        },
        until: () => events.detailRow?.event.title === "Night shift" && !events.interactive
          && events.rows.every((_, at) => !events.itemAtIndex(at)?.visible) && root.dimLines(events).includes("work")
      },
      {
        name: "closing the details shows the rows again",
        start: () => events.details = false,
        until: () => !events.detailRow && events.interactive && events.itemAtIndex(1)?.visible
      },
      {
        name: "two events alike on one day are told apart by uid, so Down steps from one to the other",
        until: () => {
          const pair = Calendar.timeline.filter(row => row.event.title === "Standup");
          calendar.focus(pair[0]);
          calendar.handleKey("Down");
          return pair.length === 2 && pair[0].id !== pair[1].id && calendar.focused === pair[1].id;
        }
      },
      {
        name: "an event not reminded yet is, and kept",
        // One five minutes on.
        start: () => {
          const start = Clock.minuteKey(new Date(Date.now() + 300000));
          Kept.set("calendar.reminded", []);
          write({ events: [{ uid: "soon", title: "Soon", start, end: start, color: "#4285f4" }] });
        },
        until: () => {
          if (!Calendar.timeline.some(row => row.event.title === "Soon")) return false;
          Calendar.remind();
          reminded.reload();
          return reminded.text().split("\n").includes("Soon") && Array.from(Kept.value("calendar.reminded") ?? []).some(id => id.endsWith(" soon"));
        }
      },
      {
        name: "a hidden calendar's event is neither next in the calendar status nor reminded",
        start: () => {
          const start = Clock.minuteKey(new Date(Date.now() + 300000));
          write({ calendars: [{ name: "work", color: "#4285f4", hidden: true }], events: [
            { uid: "hidden", title: "Hidden", start, end: start, color: "#4285f4", calendar: "work" },
            { uid: "loose", title: "Loose", start: "2026-01-01", end: "2026-01-01", allDay: true }
          ] });
        },
        until: () => {
          if (!Calendar.timeline.some(row => row.event.title === "Loose")) return false;
          Calendar.remind();
          reminded.reload();
          return Calendar.next === null && Statuses.builtin.calendar.fields().title === undefined && !reminded.text().split("\n").includes("Hidden");
        }
      },
      {
        name: "the calendar status's more says how many more start today",
        start: () => {
          const at = minutes => Clock.minuteKey(new Date(Date.now() + minutes * 60000));
          write({ events: [{ uid: "first", title: "First", start: at(5), end: at(5) }, { uid: "second", title: "Second", start: at(10), end: at(10) }] });
        },
        until: () => Calendar.next?.title === "First" && Statuses.builtin.calendar.fields().more === "+1 today"
      },
      {
        name: "today opens under its heading when its events fit, those all day and over in view above what is next",
        // Today: one all day, one over at its first minute, one ahead at its last; then days enough to scroll past it.
        start: () => {
          const day = Clock.dayKey(new Date());
          const later = days => Clock.dayKey(Clock.moved(new Date(), 0, 0, days));
          write({ events: [
            { uid: "birthday", title: "Birthday", start: day, end: day, allDay: true, color: "#33b679" },
            { uid: "standup", title: "Standup", start: day + "T00:00", end: day + "T00:01", location: "Office", color: "#4285f4" },
            { uid: "dinner", title: "Dinner", start: day + "T23:58", end: day + "T23:59", location: "Home", color: "#4285f4" }
          ].concat([1, 2, 3, 4].map(days => ({ uid: "trip" + days, title: "Trip", start: later(days), end: later(days), allDay: true, color: "#33b679" }))) });
        },
        until: () => {
          if (!Calendar.timeline.some(row => row.event.title === "Dinner")) return false;
          if (!today.active) {
            today.active = true;
            today.item.height = 240;
          }
          const list = today.item;
          return list.count === 7 && Math.abs(list.contentY - list.originY) < 1 && !!list.itemAtIndex(0)?.visible;
        }
      },
      {
        name: "the last sync reads its time today, read after a Sync label",
        start: () => write({ events: [], updated: Clock.dayKey(new Date()) + "T08:30" }),
        until: () => Statuses.builtin.calendar.fields().updated === Clock.time(new Date(2000, 0, 1, 8, 30))
      },
      {
        name: "the last sync reads its day before today",
        start: () => write({ events: [], updated: Clock.dayKey(Clock.moved(new Date(), 0, 0, -1)) + "T08:30" }),
        until: () => Statuses.builtin.calendar.fields().updated === "yesterday"
      },
      {
        name: "a sync under way says it runs, read after a Sync label",
        start: () => write({ events: [], syncing: true }),
        until: () => Calendar.syncing && Statuses.builtin.calendar.fields().updated === "running..."
      },
      {
        name: "a failed sync alerts where the sync's age shows, never on the next event a row names",
        start: () => write({ events: [{ uid: "late", title: "Late", start: "2026-11-12T23:00", end: "2026-11-12T23:30" }], updated: "2026-11-12T08:30", error: "work: could not sync" }),
        until: () => suite.holds({ error: Calendar.error !== "", event: nextRow.text !== "" && nextRow.valueTone !== "alert", sync: syncRow.valueTone === "alert" },
          nextRow.text, nextRow.valueTone, syncRow.valueTone)
      },
      {
        name: "with no events file the level says not synced where the events go",
        start: () => Quickshell.execDetached(["rm", Config.calendar.file]),
        until: () => !Calendar.enabled && Array.from(view.children).some(child => child.visible && child.text === Words.notSynced)
      }
    ]
  }

  CalendarView {
    id: view
    width: 600
    model: calendar
  }

  FileView {
    id: reminded
    path: Quickshell.env("XDG_RUNTIME_DIR") + "/reminded"
    blockLoading: true
    printErrors: false
  }

  // Short enough that the last day is out of view from the first.
  CalendarEvents {
    id: events
    width: 400
    height: 100
    selected: new Date(2026, 10, 12)
  }

  CalendarEvents {
    id: narrow
    width: 150
    height: 100
    selected: new Date(2026, 10, 12)
  }

  // Narrow, then widened as the level lays it out: its rows' times fold, then unfold.
  CalendarEvents {
    id: widened
    width: 150
    height: 260
    selected: new Date(2026, 10, 12)
  }

  CalendarModel {
    id: calendar
  }

  MenuStatus {
    id: nextRow
    item: ({ desc: "Calendar", status: "calendar", format: "{when} {title}|{more}" })
  }

  MenuStatus {
    id: syncRow
    item: ({ desc: "Sync", status: "calendar", format: "{updated}" })
  }

  // Made once today's events are written, then given its height, as the menu opens on them; a window lays its rows out later.
  FloatingWindow {
    implicitWidth: 400
    implicitHeight: 240

    Loader {
      id: today
      active: false
      sourceComponent: CalendarEvents {
        width: 400
        height: 0
        selected: new Date()
      }
    }
  }

  // Visibility needs a window.
  FloatingWindow {
    implicitWidth: 400
    implicitHeight: 100

    CalendarEvents {
      id: shownAgain
      width: 400
      height: 100
      selected: new Date(2026, 10, 26)
    }
  }

  CalendarMonth {
    id: month
    width: 300
    title: "November 2026"
    selected: new Date(2026, 10, 12)
  }
}
