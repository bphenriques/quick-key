# events.json as calendar.file holds it, each event dated `day` days from today.
def date(d): now + d * 86400 | localtime | strftime("%Y-%m-%d");
{ updated: (now | localtime | strftime("%Y-%m-%dT%H:%M")),
  events: map(
    { title, color, location }
    + if .start then { allDay: false, start: "\(date(.day))T\(.start)", end: "\(date(.day))T\(.end)" }
      else { allDay: true, start: date(.day), end: date(.day + (.days // 1) - 1) } end
    | with_entries(select(.value != null))) }
