pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs
import qs.services
import qs.ui

Scope {
  id: root

  readonly property MenuModel menu: MenuModel {}
  readonly property var islands: menu.layout.map(name => ({ input: inputIsland, body: bodyIsland, bar: barIsland, keys: keysIsland, [menu.choices.island]: choicesIsland })[name] ?? Array.from(pinnedIslands.instances).find(island => island.name === name)).filter(island => island)

  function modifier(event) {
    if (event.key === Qt.Key_Control) return "Ctrl";
    if (event.key === Qt.Key_Super_L || event.key === Qt.Key_Super_R || event.key === Qt.Key_Meta) return "Super";
    return "";
  }

  Component {
    id: statuses

    BarSlot {
      implicitWidth: Layout.preferredWidth
      menu: root.menu
      alignment: Qt.AlignRight
      items: root.menu.bar.barOf(root.menu.bar.top.right)
    }
  }

  Binding {
    target: Panels
    property: "statuses"
    value: statuses
  }

  // By name, for IPC and the socket.
  readonly property var calls: ({
      toggle: () => root.menu.toggle(),
      toggleEntry: key => root.menu.toggleEntry(key),
      press: path => root.menu.press(path),
      keys: () => root.menu.keyMap()
    })

  // The menu.
  IpcHandler {
    target: "menu"

    // Opens the menu at its top level, or closes it.
    function toggle(): void {
      root.calls.toggle();
    }

    // Opens the top level's row, pinned level or bar entry on that key, or closes it.
    function toggleEntry(key: string): void {
      root.calls.toggleEntry(key);
    }

    // Runs a key path (`a 2`) from the top level as typing it would; false if a key took nothing or closed the menu before the path ended.
    function press(path: string): bool {
      return root.calls.press(path);
    }

    // The key paths `press` takes, as Markdown.
    function keys(): string {
      return root.calls.keys();
    }
  }

  SocketTrigger {
    targets: ({ menu: root.calls })
  }

  Timer {
    id: held
    property string modifier
    interval: 1000
    onTriggered: root.menu.hold(modifier)
  }

  Stack {
    id: stack
    shown: root.menu.open
    namespace: "menu"
    width: root.menu.body.width
    focus: root.menu.inputFocused || root.menu.focused.filtering ? "input" : "body"
    passesClicks: root.menu.passesClicks
    onDismissed: root.menu.hide()
    onKeyPressed: event => {
      if (root.modifier(event) && !event.isAutoRepeat) {
        held.modifier = root.modifier(event);
        held.restart();
      }
      event.accepted = root.menu.handleKey(event);
    }
    onKeyReleased: event => {
      if (!root.modifier(event)) return;
      held.stop();
      root.menu.hold("");
    }

    islands: root.islands
  }

  // Filtering, the filter takes it, the input waiting under it. It never shrinks within its visit's conversation.
  Island {
    id: inputIsland
    name: "input"
    empty: root.menu.inputEmpty
    holdKey: root.menu.input.holdKey
    padding: Config.theme.padding / 2
    // So its key column lines up with the body's keys.
    inset: Metrics.itemPaddingX
    content: MenuInput {
      menu: root.menu
    }
  }

  Island {
    id: bodyIsland
    name: "body"
    cut: true
    raised: root.menu.body.raised
    minimumHeight: root.menu.body.minHeight + 2 * padding
    onClicked: root.menu.focusIsland("body")
    // As Escape does, but never closing the top level.
    onSecondaryClicked: if (root.menu.level) root.menu.stepBack()
    content: MenuBody {
      menu: root.menu
      level: root.menu.body
    }
  }

  // As wide as its entry; never shrinking while its layout shows, made anew as it comes back.
  Variants {
    id: pinnedIslands
    model: root.menu.pinnedLevels

    Island {
      id: pin
      required property LevelModel modelData
      // Its level goes first as a layout changes.
      name: modelData?.island ?? ""
      width: modelData?.width ?? -1
      holdKey: root.menu.visit
      fromTop: true
      raised: modelData?.raised ?? false
      tone: root.menu.outlined === modelData ? "primary" : ""
      onClicked: root.menu.focusIsland(modelData.island)
      content: MenuBody {
        menu: root.menu
        level: pin.modelData
      }
    }
  }

  // Its own width, beside the island it acts on.
  Island {
    id: choicesIsland
    name: root.menu.choices.island
    width: root.menu.choices.width
    beside: root.menu.actedOn
    raised: root.menu.choices.raised
    tone: root.menu.outlined === root.menu.choices ? "primary" : ""
    content: MenuBody {
      menu: root.menu
      level: root.menu.choices
    }
  }

  // A held key's list where the body draws nowhere (MenuModel.hintsApart); each still runs on a click.
  Island {
    id: keysIsland
    name: "keys"
    fits: true
    empty: root.menu.hints.length === 0
    content: ColumnLayout {
      spacing: 0

      Repeater {
        model: root.menu.hints.length

        MenuRow {
          required property int index
          item: root.menu.hints[index] ?? ({})
          menu: root.menu
          level: root.menu.body
          Layout.fillWidth: true
          chars: root.menu.keyChars(root.menu.hints)
        }
      }
    }
  }

  Island {
    id: barIsland
    name: "bar"
    empty: root.menu.bar.empty
    split: Config.menu.splitBar
    padding: Config.theme.padding / 4
    // So a level's bar without the clock is as tall as the top level's and the body holds still.
    minimumHeight: Metrics.line + 2 * Metrics.itemPaddingY + Config.theme.padding / 2
    content: MenuBar {
      menu: root.menu
      room: stack.room - 2 * Config.theme.padding
      onPicked: key => key === "Escape" && root.menu.focused.filtering ? root.menu.input.escaped() : root.menu.dispatch(key)
    }
  }
}
