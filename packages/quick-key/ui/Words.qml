pragma Singleton

import QtQuick
import Quickshell

// One word per meaning, so a state or a key is never named two ways (DESIGN.md: labels, keys).
Singleton {
  // What opens a picker or an app, what is under way, what waits on you.
  readonly property string ellipsis: "..."

  // A conversation's phases, as its answer and the prompt under it say them.
  readonly property string replyPrompt: "Reply" + ellipsis
  readonly property string thinking: "Thinking"
  readonly property string running: "running" + ellipsis
  // A picker's filter, empty and when it leaves nothing.
  readonly property string filterPrompt: "Filter" + ellipsis

  // What Return does after a turn in `phase`: nothing while it works (typing ahead is free) or waits on an approval (the bar's keys); after a failure, `own`.
  function next(phase, own) {
    return phase === "working" || phase === "blocked" ? "" : phase === "error" ? own : replyPrompt;
  }

  // Rows shown of all there are, from the first shown (2-10 of 14).
  function rangeOf(first, count, total) {
    return (count > 1 ? (first + 1) + "-" + (first + count) : String(first + 1)) + " of " + total;
  }

  // What `0` lists past a docked list's rows (all 14).
  function all(total) {
    return "all " + total;
  }

  // How many show of all, only while some are hidden (2/3): a show-or-hide list's entry.
  function shownOf(count, total) {
    return count < total ? count + "/" + total : "";
  }

  function noMatch(text) {
    return "Nothing matches \"" + text + "\"";
  }

  function updated(when) {
    return "updated " + when;
  }

  // When an event runs: all day, from one time to another, or to when it ends.
  readonly property string allDay: "All day"
  function range(from, to) {
    return from + "–" + to;
  }
  function until(when) {
    return "to " + when;
  }

  // Today's events that are over, folded into one line.
  function earlier(count) {
    return count + " earlier";
  }

  // Images a turn carries, said where they do not show.
  function images(count) {
    return count > 1 ? count + " images" : count ? "Image" : "";
  }

  // What a line says beside another (09:00–09:15 · Rua Augusta 120), the empty left out.
  function beside(parts) {
    return parts.filter(part => part).join(" · ");
  }

  // Why an empty list says it is empty; emptyList for one that gives no reason (a plugin without `empty`).
  readonly property string emptyList: "No items"
  readonly property string emptyTray: "No apps in the tray"
  readonly property string emptyNetworks: "No saved networks in range"
  readonly property string emptyNoAdapter: "No Bluetooth adapter"
  readonly property string emptyNoPaired: "No paired devices"
  readonly property string emptyBluetoothOff: "Bluetooth off"
  readonly property string emptyOutputs: "No outputs"
  readonly property string emptyInputs: "No inputs"
  readonly property string emptyStreams: "No app playing sound"
  readonly property string noEvents: "No events"
  // A day past the range the events file was synced over.
  readonly property string notSynced: "Not synced"
  readonly property string noPowerProfiles: "No power profiles"
  // A battery warning: its title, and how much is left.
  readonly property string batteryLow: "Battery low"
  readonly property string batteryCritical: "Battery critical"
  function batteryLeft(percentage) {
    return percentage + "% left";
  }
  // A power profile by its name, as a row says it; lowercase on a row's right.
  readonly property var powerProfiles: ({ "power-saver": "Power saver", balanced: "Balanced", performance: "Performance" })

  function devicesConnected(count) {
    return count + " devices connected";
  }

  // A value's words, on the right of a row: lowercase but for a name; "off" after what is off, unless the row names it.
  readonly property string off: "off"
  readonly property string paused: "paused"
  readonly property string wifiOff: "Wi-Fi off"
  readonly property string disconnected: "disconnected"
  readonly property string ethernet: "Ethernet"
  readonly property string noInternet: "no internet"
  readonly property string muted: "muted"
  readonly property string noSong: "no song playing"
  readonly property string noDevice: "no device connected"

  // What carries the sound when its own name says nothing.
  readonly property string speakers: "Speakers"
  readonly property string headphones: "Headphones"

  // A named toggle's pill, the state in its name.
  function keepAwakeState(keep) {
    return "Keep awake " + (keep ? "on" : "off");
  }

  // What a key does, in a legend: a lowercase word or two, or a phrase `?` says too.
  readonly property string clear: "clear"
  readonly property string copy: "copy"
  readonly property string details: "details"
  readonly property string event: "event"
  readonly property string events: "events"
  readonly property string help: "keys"
  readonly property string history: "history"
  readonly property string menu: "menu"
  readonly property string month: "month"
  readonly property string move: "move"
  readonly property string pick: "pick"
  readonly property string today: "today"

  // What a key does, listed on `?`.
  readonly property string helpBarKeys: "Hold: Ctrl"
  readonly property string helpCompositor: "Hold: shortcuts"
  readonly property string helpItemMenu: "Open an item's menu"
  readonly property string helpBarItemMenu: "Open a bar item's menu"
  readonly property string helpMove: "Move"
  readonly property string helpRun: "Run the row"
  readonly property string helpFilter: "Filter the list"
  readonly property string helpMore: "Show the whole list"
  readonly property string helpDay: "Move a day"
  readonly property string helpWeek: "Move a week"
  readonly property string helpMonth: "Move a month"
  readonly property string helpYear: "Move a year"
  readonly property string helpToday: "Go to today"
  readonly property string helpTab: "Go to each input, then back"
  readonly property string helpSendLeave: "Send and leave"
  readonly property string helpRecall: "Resume an earlier conversation"
  readonly property string helpClear: "Clear"
  readonly property string helpBack: "Back"

  // A pair's Ctrl form, stepping by 1 (Volume, fine).
  function fine(desc) {
    return desc + ", fine";
  }
}
