import qs
import qs.ui

// The tasks' commands, each given its arguments as $1, $2... (docs/src/tasks.md); `file` is the tasks file.
PluginSettings {
  // Its icon, so its row has one without its own.
  icon: Glyphs.tasks
  // Given a task's id and title, ticks it off and writes the file again.
  property string done
  // Given a task's id and title, unticks it and writes the file again.
  property string reopen
  // Given a title, the due as typed and `high` or nothing, adds a task to the first list and writes the file again.
  property string add
  // Syncs, as the menu opens on a file `syncAfter` minutes old, and after a tick.
  property string sync
  // Minutes old the file may be before opening the menu syncs it; syncing on every opening would keep the calendar syncing.
  property int syncAfter: 5
  // Minutes after which the last sync shows in warning.
  property int staleAfter: 120
  // The order to start in; the `sort` action picks another.
  property string sort: "due"
  // What the done ones show at the start; the `completed` action picks another.
  property string completed: "hidden"
  // The `sort` action's icon, by the order in use.
  property var sortIcons: ({
    due: "\u{F1547}", // md-sort_calendar_ascending
    priority: "\u{F1389}", // md-sort_numeric_ascending
    title: "\u{F05BD}", // md-sort_alphabetical_ascending
    list: "\u{F1860}" // md-format_list_group
  })
  // The `completed` action's icon, by what the done ones show.
  property var completedIcons: ({
    hidden: "\u{F06D1}", // md-eye_off_outline
    shown: "\u{F06D0}", // md-eye_outline
    only: "\u{F012D}" // md-check_all
  })
  // The `lists` action's icon.
  property string listsIcon: "\u{F0279}" // md-format_list_bulleted
  // The `add` action's icon.
  property string addIcon: "\u{F0415}" // md-plus
  // Given a title and a time, as a timed task falls due; unset, no reminders.
  property string remind
  // What sort and completed take, in the order their actions list them.
  readonly property var choices: ({ sort: ["due", "priority", "title", "list"], completed: ["hidden", "shown", "only"] })
}
