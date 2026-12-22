.pragma library

// Pure: each takes `now` and a locale's `names`, so a unit test reads them without a shell (tests/unit).

// Three letters if still distinct (en_GB's Sept); `short` is Locale.ShortFormat, beyond a library's reach.
function names(locale, short) {
  return {
    locale,
    weekdays: abbreviated(Array.from({ length: 7 }, (_, day) => locale.dayName(day, short))),
    months: abbreviated(Array.from({ length: 12 }, (_, month) => locale.monthName(month, short))),
    time: locale.timeFormat(short)
  };
}

// Without a closing dot (fr's janv.).
function abbreviated(names) {
  const plain = names.map(name => name.replace(/\.$/, ""));
  const cut = plain.map(name => name.slice(0, 3));
  return new Set(cut).size === cut.length ? cut : plain;
}

// After % (%-d unpadded), as the check names them.
var taken = "aAbBdmyYHIMpo%";

// Codes the pattern draws as written, once each.
function untaken(pattern) {
  const found = [];
  pattern.replace(/%-?([a-zA-Z%])/g, (all, code) => {
    if (!taken.includes(code) && !found.includes("%" + code)) found.push("%" + code);
    return all;
  });
  return found;
}

// %a %A %b %B as `names` says them, %d %m %y %Y %H %I %M %p %%, %-d unpadded, plus %o, the English ordinal.
function format(date, pattern, names) {
  const pad = (value, flag) => flag === "-" ? String(value) : String(value).padStart(2, "0");
  return pattern.replace(/%(-?)([a-zA-Z%])/g, (all, flag, code) => {
    switch (code) {
    case "a": return names.weekdays[date.getDay()];
    case "A": return names.locale.dayName(date.getDay());
    case "b": return names.months[date.getMonth()];
    case "B": return names.locale.monthName(date.getMonth());
    case "d": return pad(date.getDate(), flag);
    case "m": return pad(date.getMonth() + 1, flag);
    case "y": return pad(date.getFullYear() % 100, flag);
    case "Y": return String(date.getFullYear());
    case "H": return pad(date.getHours(), flag);
    case "I": return pad(date.getHours() % 12 || 12, flag);
    case "M": return pad(date.getMinutes(), flag);
    case "p": return date.getHours() < 12 ? names.locale.amText : names.locale.pmText;
    case "o": return ordinal(date.getDate());
    case "%": return "%";
    default: return all;
    }
  });
}

const nearDays = { "-1": "yesterday", "0": "today", "1": "tomorrow" };

// 14:30, 2:30 PM.
function time(moment, names) {
  return moment.toLocaleTimeString(names.locale, names.time);
}

// 0 today, 1 tomorrow, -1 yesterday.
function daysFrom(moment, now) {
  const midnight = day => new Date(day.getFullYear(), day.getMonth(), day.getDate());
  return Math.round((midnight(moment) - midnight(now)) / 86400000);
}

// Yesterday, today, tomorrow, a weekday within the coming week, else its date (3 Nov), its year if not this one; a past weekday reads as the next.
function day(moment, now, names) {
  const days = daysFrom(moment, now);
  return nearDays[days] ?? (days > 0 && days < 7 ? names.weekdays[moment.getDay()] : format(moment, moment.getFullYear() === now.getFullYear() ? "%-d %b" : "%-d %b %Y", names));
}

// Today its time, else its day, with its time when `timed` (tomorrow 09:30).
function when(moment, timed, now, names) {
  if (!timed) return day(moment, now, names);
  return daysFrom(moment, now) === 0 ? time(moment, names) : day(moment, now, names) + " " + time(moment, names);
}

// Its time today, else its day.
function recent(moment, now, names) {
  return when(moment, daysFrom(moment, now) === 0, now, names);
}

// Yesterday, Today, Tomorrow, else in full (Wednesday 26 November), its year if not this one, in sentence case where names are lowercase (pt).
function heading(moment, now, names) {
  return sentence(nearDays[daysFrom(moment, now)] ?? format(moment, moment.getFullYear() === now.getFullYear() ? "%A %-d %B" : "%A %-d %B %Y", names));
}

// November 2026, in sentence case as `heading` is.
function monthHeading(moment, names) {
  return sentence(names.locale.standaloneMonthName(moment.getMonth()) + " " + moment.getFullYear());
}

function sentence(text) {
  return text[0].toUpperCase() + text.slice(1);
}

// Six weeks from the one holding the 1st of `month`, weeks starting on `firstDay` (0 Sunday), so a month's grid never changes height.
function monthDays(year, month, firstDay) {
  const first = new Date(year, month, 1);
  const lead = (first.getDay() - firstDay + 7) % 7;
  return Array.from({ length: 42 }, (_, i) => new Date(first.getFullYear(), first.getMonth(), 1 - lead + i));
}

// Whether `minutes` have passed since `moment`; never for none.
function stale(moment, minutes, now) {
  return !!moment && now - moment >= minutes * 60000;
}

// Under the heading of `from`: its weekday within a week, with its time when `timed` (Sat 18:00); beyond, its date alone (3 Dec).
function dayAfter(moment, from, timed, names) {
  if (daysFrom(moment, from) >= 7) return format(moment, "%-d %b", names);
  return timed ? names.weekdays[moment.getDay()] + " " + time(moment, names) : names.weekdays[moment.getDay()];
}

function dayKey(day) {
  return Qt.formatDate(day, "yyyy-MM-dd");
}

function minuteKey(moment) {
  return Qt.formatDateTime(moment, "yyyy-MM-ddTHH:mm");
}

// A month or year away keeps its day, or the month's last when it has fewer.
function moved(day, years, months, days) {
  const year = day.getFullYear() + years;
  const month = day.getMonth() + months;
  const last = new Date(year, month + 1, 0).getDate();
  return new Date(year, month, Math.min(day.getDate(), last) + days);
}

// As local time: Date would read a bare date as UTC.
function parse(text) {
  const [date, time] = text.split("T");
  const [year, month, day] = date.split("-").map(Number);
  const [hours, minutes] = (time ?? "0:0").split(":").map(Number);
  return new Date(year, month - 1, day, hours, minutes);
}

function ordinal(day) {
  if (day >= 11 && day <= 13) return "th";
  return ["th", "st", "nd", "rd"][day % 10] ?? "th";
}
