pragma Singleton

import QtQuick
import Quickshell
import qs
import "clock.js" as Lib

// The one place a moment is said (clock.js, from now), so every surface says it alike; locale from Config.clock, else the machine's.
Singleton {
  id: root

  readonly property date date: clock.date
  readonly property var locale: Config.clock.locale ? Qt.locale(Config.clock.locale) : Qt.locale()
  readonly property int firstDayOfWeek: Config.clock.firstDayOfWeek >= 0 ? Config.clock.firstDayOfWeek : locale.firstDayOfWeek
  readonly property var names: Lib.names(locale, Locale.ShortFormat)
  readonly property var weekdays: names.weekdays
  readonly property string text: Config.clock.format ? Lib.format(date, Config.clock.format, names)
    : Lib.format(date, "%A %-d %B", names) + " " + Lib.time(date, names)
  // Needing no now.
  readonly property var dayKey: Lib.dayKey
  readonly property var minuteKey: Lib.minuteKey
  readonly property var parse: Lib.parse
  readonly property var moved: Lib.moved

  function time(moment) {
    return Lib.time(moment, names);
  }

  function day(moment) {
    return Lib.day(moment, date, names);
  }

  // Both read only now's day: given `from`, today's midnight, a binding that says days alone wakes once a day, not each minute.
  function when(moment, timed, from) {
    return Lib.when(moment, timed, from ?? date, names);
  }

  function recent(moment, from) {
    return Lib.recent(moment, from ?? date, names);
  }

  function heading(moment) {
    return Lib.heading(moment, date, names);
  }

  function dayAfter(moment, from, timed) {
    return Lib.dayAfter(moment, from, timed, names);
  }

  // Never for none.
  function stale(moment, minutes) {
    return !!moment && date - moment >= minutes * 60000;
  }

  // November 2026, in sentence case as `heading` is.
  function monthHeading(moment) {
    const text = locale.standaloneMonthName(moment.getMonth()) + " " + moment.getFullYear();
    return text[0].toUpperCase() + text.slice(1);
  }

  SystemClock {
    id: clock
    precision: SystemClock.Minutes
  }
}
