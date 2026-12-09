# events.json as calendar.file holds it, each event dated `day` days from today, its calendar named by its colour.
def date(d): now + d * 86400 | localtime | strftime("%Y-%m-%d");
def calendars: [{ name: "work", color: "#4285f4" }, { name: "personal", color: "#33b679" }, { name: "family", color: "#f4511e" }, { name: "holidays", color: "#8e24aa" }];
{ updated: (now | localtime | strftime("%Y-%m-%dT%H:%M")),
  calendars: calendars,
  events: map(
    . as $e | { title, color, location, calendar: (calendars | map(select(.color == $e.color)) | .[0].name) }
    + if .start then { allDay: false, start: "\(date(.day))T\(.start)", end: "\(date(.day))T\(.end)" }
      else { allDay: true, start: date(.day), end: date(.day + (.days // 1) - 1) } end
    | with_entries(select(.value != null))) }
