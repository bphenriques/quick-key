import QtQuick
import QtQuick.Layouts
import Quickshell
import qs
import qs.builtins
import qs.services
import qs.ui
import qs.widgets.menu
import "ui/places.js" as Places

// The menu suites' shared config, views and helpers.
ShellRoot {
  id: root

  property alias menu: menu
  property alias probe: probe
  property alias barItem: barItem
  property alias glyphInk: glyphInk
  property alias cutItem: cutItem
  property alias crowded: crowded
  property alias crowdedSlot: crowdedSlot
  property alias drawnSlot: drawnSlot
  property alias pinRow: pinRow
  property alias filledRow: filledRow
  property alias compactRow: compactRow
  property alias heldRow: heldRow
  property alias bar: bar
  property alias bodyView: bodyView
  property alias pinView: pinView
  property alias linePrompt: linePrompt
  property alias iconItem: iconItem
  property alias inputView: inputView
  property alias easedLabel: easedLabel
  property alias flatSurface: flatSurface
  property alias choicesSurface: choicesSurface
  property alias wheel: wheel
  property alias tipHost: tipHost
  property alias tip: tip

  // Run once the lists its cases read at once have loaded.
  property Component tests

  // Once; null until it has.
  property var acted: null
  property bool pathRan: false
  property bool pathClosed: false
  property string ran: ""
  // Long enough to give way.
  readonly property string neighbour: "tomorrow 11:00 Grocery run at the market"

  // A level where each key reaches something else: a row, the bar, a listed item and its own menu, the input.
  readonly property var keyedLevel: ({ kind: "entry", entry: { list: "keyed", input: { desc: "Add", cmd: "true" },
    submenu: [{ key: "f", desc: "Row", action: "row" }, { key: "Ctrl+y", desc: "Body", action: "row" }],
    bar: { left: [{ key: "x", desc: "Bar", action: "bar" }, { key: "y", desc: "Shadowed", action: "bar" }, { desc: "Keyed", list: "keyed" }] } } })
  readonly property var bareLevel: ({ kind: "entry", entry: { list: "keyed" } })
  readonly property var slashLevel: ({ kind: "entry", entry: { list: "keyed", submenu: [{ key: "/", desc: "Slash", action: "row" }] } })
  readonly property var calendarLevel: ({ kind: "entry", entry: { view: "calendar", list: "keyed", submenu: [{ key: "Right", desc: "Right", action: "row" }] } })
  readonly property var downLevel: ({ kind: "entry", entry: { list: "keyed", submenu: [{ key: "Down", desc: "Down", action: "row" }] } })
  // A menu's grid of rows, two columns, a capital among them (labels).
  readonly property var gridLevel: ({ kind: "actions", title: "Grid", actions: [{ key: "f", desc: "Row", select: () => root.ran = "row" },
    { key: "R", desc: "Capital", select: () => root.ran = "capital" }, { key: "g", desc: "Third", select: () => root.ran = "third" }] })
  // Those of config.json, while a case pins others.
  property var entries: null

  // A top level whose list on t, Tasks, is docked between the input and the body, showing `limit` of its items.
  function pinning(limit, more = []) {
    menu.hide();
    if (!root.entries) root.entries = Config.menu.entries;
    Config.menu.entries = [{ key: "t", desc: "Tasks", list: "devices", limit, input: { desc: "Add a task...", cmd: "true" }, submenu: [{ key: "f", desc: "Flip", action: "flip" }] },
      { key: "a", desc: "Audio", submenu: [] }].concat(more);
    Config.menu.layout = ["input", { level: "t" }, "body", "bar"].concat(more.map(entry => ({ level: entry.key })));
    menu.show();
    return menu.modelOf("t");
  }

  // Tasks docked on t, Audio opening in the body, and Calendar, on c and on Tasks' o, with a layout of its own docking its Events on e.
  function routing() {
    const calendar = { key: "c", desc: "Calendar", layout: ["input", { level: "e" }, "body", "bar"], submenu: [{ key: "e", desc: "Events", list: "devices", limit: 2,
      input: { desc: "Add an event...", cmd: "true" }, submenu: [{ key: "g", desc: "Go", cmd: "true" }] }, { key: "d", desc: "Day", submenu: [] }] };
    root.pinning(2, []);
    menu.hide();
    Config.menu.entries = [Object.assign({}, Config.menu.entries[0], { submenu: [Object.assign({}, calendar, { key: "o" })] }), Config.menu.entries[1], calendar];
    menu.show();
    return menu.modelOf("t");
  }

  // As the Stack places open choices on a screen `screen` wide: x past the centred island they act on, -1 stacking right above it.
  function besideX(screen) {
    const anchor = menu.actedOn ? menu.modelOf(menu.actedOn).width : 0;
    return anchor ? Places.beside(Math.round((screen - anchor) / 2) + anchor, menu.choices.width, screen, Config.theme.edgeMargin, Config.theme.spacing / 2) : -1;
  }

  function unpinning() {
    menu.hide();
    Config.menu.layout = ["input", "body", "bar"];
    Config.menu.entries = root.entries;
    return true;
  }

  ListFilter {
    id: probe
    size: 3
  }

  BarItem {
    id: barItem
    menu: menu
  }

  TextMetrics {
    id: glyphInk
    font.family: Config.theme.monospaceFont
    font.pointSize: Config.theme.iconSize * 0.75
    text: Glyphs.search
  }

  function findIn(item, test) {
    for (const child of Array.from(item.children)) {
      const found = test(child) ? child : findIn(child, test);
      if (found) return found;
    }
    return null;
  }

  function findAll(item, test) {
    return Array.from(item.children).reduce((found, child) => found.concat(test(child) ? [child] : [], root.findAll(child, test)), []);
  }

  function inputPrompt() {
    return Array.from(inputView.children).find(child => child instanceof Prompt);
  }

  function fieldOf(prompt) {
    const area = Array.from(prompt.children).find(child => child instanceof TextArea);
    return Array.from(area.contentItem.children).find(child => child instanceof TextEdit);
  }

  function tipOf(item) {
    return Array.from(item.children).find(child => child instanceof Tip)?.text ?? "";
  }

  // A bar lays them out only in a window.
  FloatingWindow {
    implicitWidth: 300
    implicitHeight: 100

    BarItem {
      id: cutItem
      menu: menu
      width: 80
      item: ({ desc: "Calendar", status: "calendar", format: root.neighbour })
    }

    RowLayout {
      id: crowded
      y: 80

      BarSlot {
        id: crowdedSlot
        menu: menu
        items: [{ key: "", desc: "clock", status: "clock", uid: "clock" }, { key: "", desc: "Calendar", status: "calendar", format: root.neighbour, uid: "next" }]
      }
    }

    // A plugin's drawn bar item beside a status.
    BarSlot {
      id: drawnSlot
      y: 40
      width: wanted
      menu: menu
      items: [{ key: "", desc: "Drawn", status: "drawn", uid: "drawn", entry: {} }, { key: "", desc: "clock", status: "clock", uid: "clock" }]
    }

    MenuRow {
      id: pinRow
      y: 70
      menu: menu
      level: menu.body
    }

    MenuRow {
      id: filledRow
      menu: menu
      level: menu.body
      item: ({ key: "1", desc: "x", icon: Glyphs.search })
    }

    // A bar's action, as the tasks' Sort, on a bar too crowded for labels.
    MenuRow {
      id: compactRow
      menu: menu
      level: menu.body
      hugs: true
      compact: true
      item: ({ key: "s", desc: "Sort", icon: Glyphs.search, detail: "by due date" })
    }

    // A bar's action, as the tasks' Sync, whose value changes width.
    MenuRow {
      id: heldRow
      menu: menu
      level: menu.body
      hugs: true
      holds: true
    }

    MenuBar {
      id: bar
      y: 40
      menu: menu
      room: 300
    }

    MenuBody {
      id: bodyView
      width: 300
      menu: menu
      level: menu.body
    }

    MenuBody {
      id: pinView
      y: 200
      width: 300
      menu: menu
      level: menu.body
    }

    // The input island's prompt and a bar's icon, as the clock's.
    Prompt {
      id: linePrompt
      width: 300
    }

    BarItem {
      id: iconItem
      menu: menu
      item: ({ desc: "Calendar", icon: Glyphs.search })
    }

    // Kept built as the menu closes, as its surface is.
    MenuInput {
      id: inputView
      y: 60
      width: 300
      menu: menu
    }

    Label {
      id: easedLabel
    }

    // A body's and choices', as the menu draws them.
    Surface {
      id: flatSurface
    }

    Surface {
      id: choicesSurface
      raised: true
    }

    WheelSteps {
      id: wheel
    }

    Item {
      id: tipHost
      y: 90

      Tip {
        id: tip
        text: "Named"
      }
    }
  }

  MenuModel {
    id: menu
  }

  LazyLoader {
    active: Lists.items("devices").length === 2 && Lists.items("hides").length === 2 && Plugins.get("many")?.items.length === 10000
    component: root.tests
  }
}
