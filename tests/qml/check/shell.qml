import QtQuick
import Quickshell
import qs
import qs.builtins

// Each of `wrong`: what is wrong, a config holding it, and a part of each problem it names, nothing else.
ShellRoot {
  id: root

  function menu(entries) {
    return { menu: { entries: entries } };
  }

  // Else what it named, so a failing case says why.
  function names(config, problems) {
    const found = Validation.check(config);
    const right = found.length === problems.length && problems.every(part => found.some(each => each.includes(part)));
    if (!right) console.info("# found " + JSON.stringify(found));
    return right;
  }

  readonly property var wrong: [
    ["a fractional font size", { theme: { fontSize: 11.5 } }, "theme.fontSize is 11.5, not a whole number"],
    ["a margin past any screen", { theme: { edgeMargin: 1000 } }, "theme.edgeMargin is 1000, not 0 to 400"],
    ["a font past any screen", { theme: { fontSize: 500 } }, "theme.fontSize is 500, not 6 to 32"],
    ["padding past any screen", { theme: { padding: 5000 } }, "theme.padding is 5000, not 0 to 50"],
    ["a level of 40 columns", { menu: { entries: [{ key: "a", desc: "A", icon: "x", submenu: [], columns: 40 }] } }, "sets columns to 40, not 1 to 9"],
    ["an app icon mode that is none", { theme: { appIcons: "gray" } }, "theme.appIcons is 'gray', not one of colour, grey, tint"],
    ["an island gap past any screen", { theme: { islandGap: 100 } }, "theme.islandGap is 100, not 0 to 50"],
    ["a divider opacity past one", { theme: { dividerOpacity: 2 } }, "theme.dividerOpacity is 2, not 0 to 1"],
    ["a highlight in a tone rows do not take", { theme: { highlight: "alert" } }, "theme.highlight is 'alert', not one of normal, primary"],
    ["a misspelt setting beside a wrong value and a wrong entry", { theme: { accnt: "#fff", fontSize: 500 }, colour: 1, menu: { entries: [{ key: "Escape", desc: "X", icon: "x", cmd: "true" }] } },
      ["theme.accnt is not a setting", "colour is not a setting", "theme.fontSize is 500", "keys reserved for the menu in the top level: Escape"]],
    ["a setting of the wrong kind beside a misspelt one and a wrong entry", { theme: { fontSize: "12", accnt: "#fff" }, menu: { entries: [{ key: "Escape", desc: "X", icon: "x", cmd: "true" }] } },
      ["theme.fontSize takes a number", "theme.accnt is not a setting", "keys reserved for the menu in the top level: Escape"]],
    ["menu settings of the wrong kind, read as unset by the menu's checks", { menu: { width: "wide", layout: "body", bar: 5, entries: [{ key: "Escape", desc: "X", icon: "x", cmd: "true" }] } },
      ["menu.width takes a number", "menu.layout takes a list", "menu.bar holds settings, not a value", "keys reserved for the menu in the top level: Escape"]],
    ["a layout naming no island", { menu: { layout: ["input", "body", "tray"] } }, "menu.layout names 'tray', none of input, body, bar"],
    ["a layout holding a number", { menu: { layout: ["body", 5] } }, "menu.layout holds a number, not an island's name or a docked level"],
    ["a docked level naming no entry", { menu: { layout: ["body", { level: "z" }] } }, "menu.layout docks 'z', which no top-level entry binds"],
    ["a docked level naming a key path", { menu: { layout: ["body", { level: "a 2" }] } }, "menu.layout docks 'a 2', a key path"],
    ["a docked level naming a bar entry", { menu: { layout: ["body", { level: "c" }] } }, "menu.layout docks 'c', a bar entry"],
    ["a docked level without a level", { menu: { layout: ["body", { key: "a" }] } }, ["menu.layout's docked level 1 sets key, which a docked level does not take", "menu.layout's docked level 1 takes a key"]],
    ["a docked level holding its level's setting", { menu: { layout: ["body", { level: "t", limit: 3 }], entries: [{ key: "t", desc: "T", list: "tray" }] } },
      "menu.layout's docked level on 't' sets limit, which a docked level does not take: set it on its entry"],
    ["a docked level of an entry without a level", { menu:{ layout: ["body", { level: "x" }], entries: [{ key: "x", desc: "X", icon: "x", cmd: "true" }] } }, "menu.layout docks 'x', which opens no level"],
    ["a docked level twice", { menu: { layout: ["body", { level: "t" }, { level: "t" }], entries: [{ key: "t", desc: "T", list: "tray" }] } }, "menu.layout docks 't' more than once"],
    ["a docked entry's icon, activeWhen, bar, status and format", { menu: { layout: ["body", { level: "t" }], entries: [{ key: "t", desc: "T", icon: "x", activeWhen: "wifi", list: "tray",
      status: "battery", format: "{level}", bar: { left: [] } }] } },
      ["'T' (t) in the top level sets icon, which does nothing on a docked level: it works on a row or bar entry", "sets activeWhen, which does nothing on a docked level",
        "sets bar, which does nothing on a docked level: it works on a row or bar entry opening a level", "sets status, which does nothing on a docked level", "sets format, which does nothing on a docked level"]],
    ["a layout without a body", { menu: { layout: ["input", "bar"] } }, "menu.layout shows no body"],
    ["a layout with two bodies", { menu: { layout: ["body", "body", "bar"] } }, "menu.layout shows body more than once"],
    ["a layout with two inputs", { menu: { layout: ["input", "body", "input"] } }, "menu.layout shows input more than once"],
    ["a layout with two bars", { menu: { layout: ["bar", "body", "bar"] } }, "menu.layout shows bar more than once"],
    ["a top-level input on a layout without one", { menu: { input: { desc: "Note", cmd: "true" }, layout: ["body", "bar"] } }, "menu.input is set, but menu.layout shows no input"],
    ["a level's input on a layout without one", { menu: { layout: ["body", "bar"], entries: [{ key: "x", desc: "X", icon: "x", list: "tray", submenu: [{ key: "y", desc: "Y", icon: "x", submenu: [], input: { desc: "Add", cmd: "true" } }] }] } }, "'Y' (y) in the top level > X sets input, but menu.layout shows no input"],
    ["a level's input under an entry's layout without one", menu([{ key: "x", desc: "X", icon: "x", submenu: [{ key: "y", desc: "Y", icon: "x", submenu: [], input: { desc: "Add", cmd: "true" } }], layout: ["body"] }]),
      "'Y' (y) in the top level > X sets input, but its level's layout shows no input"],
    ["an entry's layout naming no island, without a body, with two inputs", menu([{ key: "x", desc: "X", icon: "x", submenu: [], layout: ["input", "input", "tray"] }]),
      ["'X' (x) in the top level sets a layout that names 'tray'", "sets a layout that shows neither body nor bar, so its entries show nowhere: add \"bar\" to it", "sets a layout that shows input more than once"]],
    ["a body-less layout on a level of what only the body draws: a height, columns, a docked level, a row on a digit", menu([{ key: "x", desc: "X", icon: "x", height: 3, columns: 2,
      layout: [{ level: "t" }, "bar"], submenu: [{ key: "t", desc: "T", submenu: [] }, { key: "1", desc: "One", icon: "x", cmd: "true" }] }]),
      ["'X' (x) in the top level sets a layout that shows no body, which its height, columns need: add \"body\" to it, or drop them",
        "sets a layout that shows no body, which a docked level sits beside: add \"body\" to it", "sets a layout that shows no body, so 'One' (1) on a digit, a row, shows nowhere: give it a letter"]],
    ["a body-less layout showing an input", menu([{ key: "r", desc: "Resize", icon: "x", layout: ["input", "bar"], submenu: [{ key: "f", desc: "F", icon: "x", cmd: "true" }] }]),
      "'Resize' (r) in the top level sets a layout that shows no body, so its input shows nothing: drop \"input\" from it"],
    ["a body-less layout on a level without entries", menu([{ key: "r", desc: "Resize", icon: "x", layout: ["bar"], submenu: [] }]),
      "'Resize' (r) in the top level sets a layout that shows its bar alone, which shows only its name, as its level has no entries"],
    ["a body-less layout on a list's and a view's level", menu([{ key: "t", desc: "Tray", icon: "x", list: "tray", layout: ["bar"] }, { key: "c", desc: "Calendar", icon: "x", view: "calendar", layout: ["bar"] }]),
      ["'Tray' (t) in the top level sets a layout that shows no body, which its list needs: add \"body\" to it, or drop it",
        "'Calendar' (c) in the top level sets a layout that shows no body, which its view needs: add \"body\" to it, or drop it"]],
    ["a fold that is none, the name too, and folds where the bar shows none of a level's entries: a menu's, a list's on a layout without a bar, one of digits alone", menu([
      { key: "a", desc: "A", icon: "x", list: "tray", fold: "name", submenu: [{ key: "m", desc: "M", icon: "x", cmd: "true" }] },
      { key: "b", desc: "B", icon: "x", fold: "icons", submenu: [{ key: "m", desc: "M", icon: "x", cmd: "true" }] },
      { key: "c", desc: "C", icon: "x", list: "tray", fold: "icons", layout: ["body"], submenu: [{ key: "m", desc: "M", icon: "x", cmd: "true" }] },
      { key: "d", desc: "D", icon: "x", view: "calendar", fold: "icons" }]),
      ["'A' (a) in the top level sets fold to 'name', not one of icons", "'B' (b) in the top level sets fold, but its bar shows none of its level's entries",
        "'C' (c) in the top level sets fold, but its bar shows none", "'D' (d) in the top level sets fold, but its bar shows none"]],
    ["an entry's layout docking what its level does not bind, a key path, a bar entry or a row without a level", menu([{ key: "x", desc: "X", icon: "x", layout: ["body", { level: "t" }, { level: "y z" }, { level: "b" }, { level: "c" }],
      submenu: [{ key: "c", desc: "C", icon: "x", cmd: "true" }], bar: { left: [{ key: "b", desc: "B", icon: "x", cmd: "true" }] } }]),
      ["sets a layout that docks 't', which no entry of its level binds", "docks 'y z', a key path", "docks 'b', a bar entry", "docks 'c', which opens no level"]],
    ["an entry's docked entry's layout", menu([{ key: "x", desc: "X", icon: "x", layout: ["body", { level: "t" }], submenu: [{ key: "t", desc: "T", list: "tray", layout: ["body"] }] }]),
      "'T' (t) in the top level > X sets layout, which does nothing on a docked level: it works on a row or bar entry opening a level"],
    ["a docked level's letter twice", { menu: { layout: ["body", { level: "t" }], entries: [{ key: "t", desc: "Tasks", list: "tray", submenu: [{ key: "c", desc: "Done", icon: "x", cmd: "true" }, { key: "c", desc: "Clear", icon: "x", cmd: "true" }] }] } },
      "menu: the top level > Tasks puts two things on c: 'Done' and 'Clear'"],
    ["two docked lists, their digits on one screen", { menu: { layout: ["body", { level: "t" }, { level: "w" }], entries: [{ key: "t", desc: "Tray", list: "tray", limit: 2 }, { key: "w", desc: "Wi-Fi", list: "wifi", limit: 3 }] } },
      "menu: the top level puts two things on 1, 2: 'Tray' on docked t and 'Wi-Fi' on docked w"],
    ["a docked level's row on a bar key with Ctrl", { menu: { layout: ["body", { level: "t" }], bar: { left: [{ key: "x", desc: "X", icon: "x", cmd: "true" }] }, entries: [{ key: "t", desc: "Tasks", list: "tray", submenu: [{ key: "Ctrl+x", desc: "Cut", icon: "x", cmd: "true" }] }] } },
      "menu: the top level puts two things on Ctrl+x: 'Cut' on docked t and 'X' on the bar"],
    ["a view's key on a docked level", menu([{ key: "c", desc: "Calendar", icon: "x", view: "calendar", layout: ["body", { level: "t" }], submenu: [{ key: "t", desc: "Tasks", list: "tray" }] }]),
      "menu: the top level > Calendar puts two things on t: the calendar view and 'Tasks'"],
    ["a row on a key its level's view takes", menu([{ key: "c", desc: "Calendar", icon: "x", view: "calendar", submenu: [{ key: "t", desc: "Tea", icon: "x", cmd: "true" }, { key: "Right", desc: "Next", icon: "x", cmd: "true" }] }]),
      ["menu: the top level > Calendar puts two things on t: the calendar view and 'Tea'", "menu: the top level > Calendar puts two things on Right: the calendar view and 'Next'"]],
    ["a row on the Ctrl form of a pair that steps", menu([{ key: "a", desc: "Audio", icon: "x", submenu: [{ key: ["Left", "Right"], desc: "Volume", action: "sinkVolume" }, { key: "Ctrl+Left", desc: "Back", icon: "x", cmd: "true" }] }]),
      "menu: the top level > Audio puts two things on Ctrl+Left: 'Back' and 'Volume, fine'"],
    ["a docked list on a level that lists",menu([{ key: "w", desc: "Wi-Fi", icon: "x", list: "wifi", layout: ["body", { level: "e" }], submenu: [{ key: "e", desc: "Events", list: "tray", limit: 2 }] }]),
      "menu: the top level > Wi-Fi puts two things on 1, 2: 'wifi' and 'Events' on docked e"],
    ["a layout on an entry without a level", menu([{ key: "x", desc: "X", icon: "x", cmd: "true", layout: ["body"] }]), "sets layout, which does nothing on a row opening no level: it works on a row or bar entry opening a level"],
    ["an entry without a key beside a command plugin named as a removed one", { plugins: { notifications: { type: "command", read: "true" } }, menu: { entries: [{ desc: "Lock", icon: "x", cmd: "true" }] } }, "'Lock' in the top level needs a key"],
    ["a list setting given as text", { popups: { show: "battery" } }, "popups.show takes a list"],
    ["a submenu that is no list", { menu: { entries: [{ key: "a", desc: "A", icon: "x", submenu: "abc" }] } }, "sets submenu to a string, not a list"],
    ["an empty row in a submenu", { menu: { entries: [{ key: "a", desc: "A", icon: "x", submenu: [{ key: "b", desc: "B", icon: "x", cmd: "true" }, null] }] } }, "menu: the top level > A's 2nd entry is not one"],
    ["a key that is no name", { menu: { bar: { right: [{ key: 5, desc: "X", status: "battery" }] } } }, "sets key to a number, not a string or a list"],
    ["a pair of keys holding no name", { menu: { bar: { right: [{ key: ["a", 5], desc: "X", status: "battery" }] } } }, "sets key to no key names"],
    ["a field of another kind", { menu: { entries: [{ key: "a", desc: "A", cmd: "true", icon: "x", closes: "yes" }] } }, "sets closes to a string, not a boolean"],
    ["an entry's keepOpen, its rename hint gone past v0.41.1", { menu: { entries: [{ key: "a", desc: "A", cmd: "true", icon: "x", keepOpen: true }] } }, "sets keepOpen, which no entry takes"],
    ["a plugin type that is no name", { plugins: { x: { type: 5 } } }, "x.type takes a plugin's name or path"],
    ["a plugin without a type, its name no shipped one", { plugins: { vpn: { read: "x" } } }, "names type 'vpn', which is neither shipped nor in " + Config.configDir + "/plugins; for a command plugin, set type = \"command\""],
    ["a plugin type that does not exist", { plugins: { x: { type: "colorSchem" } } }, "names type 'colorSchem', which is neither shipped"],
    ["dictation, shipped until v0.45.0", { plugins: { dictation: {} } }, "names type 'dictation', which is neither shipped"],
    ["a key no keyboard sends", { menu: { entries: [{ key: "Esc", desc: "X", cmd: "true", icon: "x" }] } }, "keys the menu does not take (an arrow"],
    ["keys a keyboard sends that the menu does not take", menu(["F1", "Home", "Delete"].map(key => ({ key, desc: key, cmd: "true", icon: "x" }))), "keys the menu does not take (an arrow"],
    ["Ctrl with a symbol", { menu: { entries: [{ key: "Ctrl+.", desc: "X", cmd: "true", icon: "x" }] } }, "keys the menu does not take (an arrow"],
    ["keys as written elsewhere: Shift, Super, Enter and Space", menu(["Shift+c", "Super+x", "Enter", "Space"].map(key => ({ key, desc: key, cmd: "true", icon: "x" }))),
      "one symbol: C for Shift+c, Return for Enter, space for Space; Super is the compositor's) in the top level: Shift+c, Super+x, Enter, Space"],
    ["a colour that is no colour", { theme: { alert: "rgba(255,0,0,0.5)" } }, "theme.alert: 'rgba(255,0,0,0.5)' is no colour"],
    ["an opacity past 1", { theme: { surfaceOpacity: 2 } }, "theme.surfaceOpacity is 2, not 0 to 1"],
    ["the depth step, its rename hint gone past v0.41.1", { theme: { depthStep: 0.06 } }, "theme.depthStep is not a setting"],
    ["no columns", { menu: { columns: 0 } }, "menu.columns is 0, not 1 to 9"],
    ["a height of no whole rows", menu([{ key: "a", desc: "A", icon: "x", submenu: [], height: 2.5 }]), "'A' (a) in the top level sets height to 2.5, not a whole number"],
    ["a height of no rows", { menu: { height: 0 } }, "menu.height is 0, not 1 or more"],
    ["a height as text", { menu: { height: "4" } }, "menu.height takes a number"],
    ["a height as bounds", menu([{ key: "a", desc: "A", icon: "x", submenu: [], height: { min: 2, max: 3 } }]), "sets height to a map, not a number"],
    ["a height on a view", menu([{ key: "c", desc: "Calendar", icon: "x", view: "calendar", submenu: [], height: 4 }]), "cannot combine height with view"],
    ["a height on an entry with no rows", menu([{ key: "x", desc: "X", icon: "x", cmd: "true", height: 4 }]), "can only set height with submenu or list"],
    ["a height on a bar entry's list", { menu: { bar: { right: [{ desc: "Tray", list: "tray", height: 3 }] } } },
      "'Tray' in the top level's bar sets height, which does nothing on a keyless list in a bar: it works on a row or bar entry opening a level"],
    ["a level's fields, an icon, a status, a light and a shortcut on a keyless list in a bar", { menu: { bar: { right: [{ desc: "Tray", list: "tray", submenu: [{ key: "x", desc: "X", icon: "x", cmd: "true" }],
      input: { desc: "Add", cmd: "true" }, width: 300, columns: 1, legend: ["Escape"], layout: ["input", "body"], bar: { left: [] }, icon: "x", status: "battery", activeWhen: "wifi", shortcut: "Mod+T" }] } } },
      ["submenu", "input", "width", "columns", "legend", "layout", "bar", "icon", "status", "activeWhen", "shortcut"].map(field => "'Tray' in the top level's bar sets " + field + ", which does nothing on a keyless list in a bar")],
    ["a limit on a bar entry's list with a key", { menu: { bar: { right: [{ key: "b", desc: "Tray", icon: "x", list: "tray", limit: 3 }] } } },
      "'Tray' (b) in the top level's bar sets limit, which does nothing on a bar entry opening a level: it works on a docked level or a keyless list in a bar"],
    ["a docked entry's height", { menu: { layout: ["body", { level: "t" }], entries: [{ key: "t", desc: "T", submenu: [], height: 3 }] } },
      "'T' (t) in the top level sets height, which does nothing on a docked level: it works on a row or bar entry opening a level"],
    ["a limit of no whole items", { menu: { bar: { right: [{ desc: "Tray", list: "tray", limit: 2.5 }] } } }, "'Tray' in the top level's bar sets limit to 2.5, not a whole number"],
    ["a battery threshold past full", { battery: { low: 150 } }, "battery.low is 150, not 0 to 100"],
    ["a hide on an entry without a list", menu([{ key: "x", desc: "X", icon: "x", cmd: "true", hide: ["blueman"] }]), "'X' (x) in the top level can only set hide with list"],
    ["battery thresholds the wrong way round",{ battery: { low: 5, critical: 50 } }, "battery.critical is 50, not below battery.low"],
    ["a group given as a value, once, the rest still checked", { theme: 5, audio: { step: "5" } }, ["theme holds settings, not a value", "audio.step takes a number"]],
    ["a battery threshold of another kind, its order unjudged", { battery: { low: "x", critical: 30 } }, "battery.low takes a number"],
    ["a bar slot that is no list", { menu: { bar: { left: "battery" } } }, "menu.bar.left takes a list"],
    ["a level's bar slot that is no list", menu([{ key: "a", desc: "A", icon: "x", submenu: [], bar: { right: "battery" } }]), "menu: the top level > A's bar.right takes a list"],
    ["a level's bar slot misspelt", { menu: { entries: [{ key: "a", desc: "A", icon: "x", submenu: [], bar: { rigth: [] } }] } }, "bar sets rigth, none of left, center, right"],
    ["a setting the shell does not declare", { audio: { stepp: 1 } }, "audio.stepp is not a setting"],
    ["a value of another kind", { audio: { step: "5" } }, "audio.step takes a number"],
    ["a plugin with two sources", { plugins: { x: { type: "command", watch: "a", read: "b" } } }, "more than one of watch, read and file"],
    ["a plugin with a built-in name", { plugins: { sink: { type: "command" } } }, "takes a built-in name"],
    ["a plugin named after the menu's IPC target", { plugins: { menu: { type: "command" } } }, "plugins.menu takes a built-in name"],
    ["a plugin named after the inputs' kept drafts", { plugins: { drafts: { type: "command" } } }, "plugins.drafts takes a built-in name"],
    ["a name in a bar neither a status nor a plugin", { menu: { bar: { left: ["nope"] } } }, "'nope' in the top level's bar is neither a status ("],
    ["a list's name in a bar, as a status's would be", { menu: { bar: { right: ["tray"] } } }, "nor a plugin under plugins: it is a list, so write { desc = \"Tray\"; list = \"tray\"; }"],
    ["a pop-up that is neither a status nor a plugin", { popups: { show: ["nope"] } }, "popups.show"],
    ["a status by a name it does not have, in a bar and a pop-up", { popups: { show: ["volume"] }, menu: { bar: { left: ["volume"] } } },
      ["popups.show: 'volume' is neither a status (sink, source", "'volume' in the top level's bar is neither a status (sink, source"]],
    ["a bar entry without a desc, named by its status", { menu: { bar: { left: [{ status: "battery" }] } } }, "menu: the battery entry in the top level's bar needs a desc"],
    ["an entry without a desc, named by its key", menu([{ key: "z", icon: "x", cmd: "true" }]), "menu: the entry on 'z' in the top level needs a desc"],
    ["two entries of one desc, told apart by their keys", menu([{ key: "v", desc: "Volume", icon: "x", cmd: "true" }, { key: "w", desc: "Volume", icon: "x", cmd: "true", closes: 1 }]),
      "menu: 'Volume' (w) in the top level sets closes to a number"],
    ["a spacer of no width", { menu: { bar: { left: [{ spacer: 0 }] } } }, "menu: a spacer in the top level's bar sets spacer to 0, not "],
    ["an empty group", { menu: { bar: { right: [{ group: [] }] } } }, "menu: a group in the top level's bar holds nothing"],
    ["a group in a group", { menu: { bar: { right: [{ group: [{ group: ["battery"] }] }] } } }, "menu: a group in the top level's bar holds a group, as groups do not nest"],
    ["a group with a desc", { menu: { bar: { right: [{ group: ["battery"], desc: "Power" }] } } }, "menu: a group in the top level's bar sets desc beside group, which takes nothing else"],
    ["a group's member checked as the slot's", { menu: { bar: { right: [{ group: ["nope"] }] } } }, "'nope' in the top level's bar is neither a status ("],
    ["a spacer of no whole pixels", { menu: { bar: { left: [{ spacer: 4.5 }] } } }, "menu: a spacer in the top level's bar sets spacer to 4.5, not a whole number"],
    ["a spacer's width as text", { menu: { bar: { left: [{ spacer: "8" }] } } }, "menu: a spacer in the top level's bar sets spacer to a string, not a number"],
    ["a spacer that also runs", { menu: { bar: { left: [{ spacer: 8, desc: "Gap", cmd: "true" }] } } }, "menu: 'Gap' in the top level's bar sets desc, cmd beside spacer, which draws nothing"],
    ["a spacer among a level's rows", menu([{ spacer: 8 }]), "menu: a spacer in the top level sets spacer, which does nothing on a row opening no level: it works on a bar entry"],
    ["a plugin named after the bar's spacer", { plugins: { spacer: { type: "command" } } }, "plugins.spacer takes a built-in name"],
    ["a bar slot holding a number", { menu: { bar: { left: ["clock", 5] } } }, "menu: the top level's bar.left's 2nd entry is not one"],
    ["a clock format with codes the clock does not take", { clock: { format: "%a %e %b %R:%S %%S" } }, "clock.format takes %e, %R, %S, which the clock does not"],
    ["a clock format as Waybar writes it", { clock: { format: "{:%H:%M}" } }, "clock.format: '{:%H:%M}' is written as Waybar's: write %H:%M"],
    ["a class that does not exist, on a look and in an item's list", { plugins: { x: { type: "command", show: { up: { class: "red" } }, items: [{ id: "a", class: ["warning", "Warning"] }] } } },
      ["plugins.x.show.up.class is 'red', not one of warning, critical, primary, dim", "plugins.x.items[0].class is 'Warning', not one of"]],
    ["a bar key the body binds with Ctrl", { menu: { bar: { left: [{ key: "x", desc: "X", icon: "x", cmd: "true" }] }, entries: [{ key: "Ctrl+x", desc: "Y", icon: "x", cmd: "true" }] } }, "menu: the top level puts two things on Ctrl+x: 'Y' and 'X' on the bar"],
    ["two lists without a key in one bar, across its slots", { menu: { bar: { left: [{ desc: "Wi-Fi", list: "wifi" }], right: [{ desc: "Tray", list: "tray" }] } } },
      "menu: the top level's bar shows 'Wi-Fi' and 'Tray' as lists without a key, whose items would share its digits"],
    ["a bar key with a modifier", { menu: { bar: { left: [{ key: "Alt+x", desc: "X", icon: "x", cmd: "true" }] } } }, "bar keys with a modifier"],
    ["a limit outside a bar", menu([{ key: "x", desc: "X", icon: "x", list: "tray", limit: 3 }]), "sets limit, which does nothing on a row opening a level: it works on a docked level or a keyless list in a bar"],
    ["a hide on a list other than the tray", menu([{ key: "x", desc: "X", icon: "x", list: "wifi", hide: ["blueman"] }]), "can only set hide with list 'tray'"],
    ["a hide naming an item by other than its id", { menu: { bar: { right: [{ desc: "Tray", list: "tray", hide: [3] }] } } }, "takes each item's id as a string"],
    ["a format without a status", menu([{ key: "x", desc: "X", icon: "x", cmd: "true", format: "{a}" }]), "can only set format with status"],
    ["a bar entry with only its text, which does nothing", { menu: { bar: { left: [{ key: "x", desc: "X" }] } } }, "needs one of cmd, action, submenu, list or view, or only a status"],
    ["an entry in the body that only shows a status", menu([{ key: "x", desc: "X", status: "battery" }]), "needs one of cmd, action, submenu, list or view"],
    ["a field misspelt, which is why the entry does nothing", menu([{ key: "l", desc: "Lock", icon: "x", command: "true" }]), "sets command, which no entry takes"],
    ["a list neither built in nor a plugin's", menu([{ key: "x", desc: "X", icon: "x", list: "nope" }]), "names list 'nope'"],
    ["the calendars list, its rename hint gone past v0.41.1", menu([{ key: "l", desc: "Calendars", icon: "x", list: "calendars" }]), "names list 'calendars', neither built in nor a plugin"],
    ["an action that is not built in", menu([{ key: "x", desc: "X", action: "nope" }]), "runs action 'nope', which is neither built in nor"],
    ["a pair action with one key", menu([{ key: "v", desc: "Volume", action: "sinkVolume" }]), "needs two keys"],
    ["a cycle on an action without choices", menu([{ key: "m", desc: "Mute", action: "sinkMute", cycle: true }]), "sets cycle, but 'sinkMute' has no choices"],
    ["a cycle without an action", menu([{ key: "x", desc: "X", icon: "x", cmd: "true", cycle: false }]), "can only set cycle with action"],
    ["a closes with nothing to run", menu([{ key: "x", desc: "X", icon: "x", submenu: [], closes: false }]), "can only set closes with cmd, action or status"],
    ["both cmd and action", menu([{ key: "m", desc: "Mute", cmd: "true", action: "sinkMute" }]), "needs one of cmd, action"],
    ["a field no entry takes", menu([{ key: "x", desc: "X", icon: "x", cmd: "true", command: "true" }]), "sets command, which no entry takes"],
    ["a legend naming no key", menu([{ key: "c", desc: "Calendar", icon: "x", view: "calendar", legend: ["Ctrl+up", "Page_Down"] }]), "legend names no key as ? names them (Ctrl+Up, Page_Down): Ctrl+up"],
    ["a legend on an entry without a level", menu([{ key: "x", desc: "X", icon: "x", cmd: "true", legend: ["Escape"] }]), "sets legend, which does nothing on a row opening no level: it works on a row or bar entry opening a level or a docked level"],
    ["a legend on a level whose layout shows no bar", menu([{ key: "c", desc: "Calendar", icon: "x", view: "calendar", legend: ["Escape"], layout: ["body"] }]),
      "'Calendar' (c) in the top level sets legend, but its level's layout shows no bar"],
    ["a legend under a top layout without a bar", { menu: { layout: ["body"], entries: [{ key: "c", desc: "Calendar", icon: "x", view: "calendar", legend: ["Escape"] }] } },
      "'Calendar' (c) in the top level sets legend, but its level's layout shows no bar"],
    ["columns on a row opening no level", menu([{ key: "x", desc: "X", icon: "x", cmd: "true", columns: 2 }]),
      "sets columns, which does nothing on a row opening no level: it works on a row or bar entry opening a level or a docked level"],
    ["a command beside a submenu", menu([{ key: "x", desc: "X", icon: "x", cmd: "true", submenu: [] }]),
      "sets cmd, which does nothing on a row opening a level: it works on a row or bar entry opening no level"],
    ["closes where it does nothing: on a level, and on a bar entry showing only a built-in status", { menu: { entries: [{ key: "x", desc: "X", icon: "x", submenu: [], status: "battery", closes: false }],
      bar: { left: [{ desc: "Battery", status: "battery", closes: true }] } } },
      ["'X' (x) in the top level sets closes, which does nothing on a row opening a level: it works on a row or bar entry opening no level",
        "'Battery' in the top level's bar sets closes, but runs nothing: 'battery' is a built-in status, not a plugin's"]],
    ["showWhen naming no state, even after a !, and on a row", { menu: { entries: [{ key: "x", desc: "X", icon: "x", cmd: "true", showWhen: "wifi" }],
      bar: { left: [{ key: "a", desc: "Awake", action: "keepAwake", showWhen: "!nope" }, { key: "b", desc: "Asleep", action: "keepAwake", showWhen: "!keepAwake" }] } } },
      ["'X' (x) in the top level sets showWhen, which does nothing on a row opening no level: it works on a bar entry", "'Awake' (a) in the top level's bar names showWhen '!nope'"]],
    ["a shortcut on a row", menu([{ key: "x", desc: "X", icon: "x", cmd: "true", shortcut: "Mod+X" }]), "sets shortcut, which does nothing on a row opening no level: it works on a bar entry"],
    ["a legend on a plugin without a panel listing keys", { plugins: { x: { type: "command", legend: ["PgDn"] } } }, "plugins.x.legend is not a setting"],
    ["a reserved key", menu([{ key: "Escape", desc: "X", icon: "x", cmd: "true" }]), "keys reserved for the menu in the top level: Escape"],
    ["a key bound twice", menu([{ key: "x", desc: "X", icon: "x", cmd: "true" }, { key: "x", desc: "Y", icon: "x", cmd: "true" }]), "menu: the top level puts two things on x: 'X' and 'Y'"],
    ["a pin that is an id", menu([{ key: "a", desc: "A", icon: "x", list: "sinks", pins: ["bluez_output.*"] }]), "takes each pin as { match, desc }"],
    ["a pin without its desc", menu([{ key: "a", desc: "A", icon: "x", list: "sinks", pins: [{ match: "bluez_output.*" }] }]), "takes each pin as { match, desc }"],
    ["a digit beside a list", menu([{ key: "x", desc: "X", icon: "x", list: "tray", submenu: [{ key: "1", desc: "One", icon: "i", cmd: "true" }] }]), "binds a digit"],
    ["a wrong entry in a level below", menu([{ key: "x", desc: "X", icon: "x", submenu: [{ desc: "Y", icon: "x", cmd: "true" }] }]), "'Y' in the top level > X needs a key"],
    ["an input on an entry without a level", menu([{ key: "x", desc: "X", icon: "x", cmd: "true", input: { desc: "Add", cmd: "true" } }]), "sets input, which does nothing on a row opening no level: it works on a row or bar entry opening a level or a docked level"],
    ["an input setting a key, which Tab is for every input", menu([{ key: "x", desc: "X", icon: "x", list: "tray", input: { key: "a", desc: "Add", cmd: "true" } }]), "sets input.key, which no input takes"],
    ["an entry on Tab, which moves to the input", menu([{ key: "Tab", desc: "X", icon: "x", cmd: "true" }]), "keys reserved for the menu in the top level: Tab"],
    ["a top-level input with nowhere for its text", { menu: { input: { desc: "Note" } } }, "menu.input gives its input's text to nothing"],
    ["an input with nowhere for its text", menu([{ key: "x", desc: "X", icon: "x", list: "tray", input: { desc: "Add" } }]), "gives its input's text to nothing"],
    ["a plugin setting its plugin does not declare", { plugins: { d: { type: "dunst", activat: "x" } } }, "plugins.d.activat is not a setting"],
    ["a plugin setting of another kind", { plugins: { t: { type: "tasks", syncAfter: "5" } } }, "plugins.t.syncAfter takes a number"],
    ["a glyph that does not exist", { glyphs: { wifii: "x" } }, "glyphs.wifii is not a glyph"],
    ["a glyph of another kind, as config.json sets it too", { glyphs: { batteryLevels: "x" } }, "glyphs.batteryLevels takes a list of glyphs"],
    ["a map where a list is declared", { popups: { show: { a: 1 } } }, "popups.show takes a list"],
    ["entries that are not a list", { menu: { entries: "x" } }, "the top level takes a list of entries"],
    ["an entry that is not one", menu([{ key: "a", desc: "A", icon: "x", cmd: "true" }, { key: "b", desc: "B", icon: "x", cmd: "true" }, null]), "menu: the top level's 3rd entry is not one"],
    ["a plugin that is not a map of settings", { plugins: { x: "on" } }, "plugins.x takes a map of settings"],
    ["a pop-up named after what every object inherits", { popups: { show: ["toString"] } }, "popups.show: 'toString' is neither a status ("],
    ["a status named after what every object inherits", menu([{ key: "x", desc: "X", icon: "x", list: "tray", submenu: [{ key: "a", desc: "A", status: "constructor", cmd: "true" }] }]), "names status 'constructor'"],
    ["a field named after what every object inherits", menu([{ key: "x", desc: "X", cmd: "true", icon: "x", constructor: 1 }]), "sets constructor, which no entry takes"],
    ["a format naming a field its status has not, {icon} being every status's", menu([{ key: "a", desc: "Audio", icon: "x", status: "sink", format: "{icon} {device}|{volme}", cmd: "true" }]), "formats {volme}, which sink has not ({device}, {volume})"],
    ["a volume past what speakers take", { audio: { max: 500 } }, "audio.max is 500, not 1 to 150"],
    ["a glyph named after what every object inherits", { glyphs: { objectName: "x" } }, "glyphs.objectName is not a glyph"],
    ["a music title pattern that is not one", { music: { titleMatch: "([(" } }, "music.titleMatch: '([(' is no regular expression"],
    ["a look that is not one", { plugins: { x: { type: "command", show: { "true": "x" } } } }, "plugins.x.show.true takes a map"],
    ["an item without a string id", { plugins: { x: { type: "command", items: [{ id: 1 }] } } }, "plugins.x.items[0] takes a map with a string id"],
    ["a plugin's glyph, its rename hint gone past v0.30.0", { plugins: { x: { type: "command", glyph: "g" } } }, "plugins.x.glyph is not a setting"],
    ["the tasks' glyphs, their rename hint gone past v0.31.0", { glyphs: { sorts: { due: "x" } } }, "glyphs.sorts is not a glyph"],
    ["a tasks sort it no longer has", { plugins: { t: { type: "tasks", sort: "title" } } }, "plugins.t.sort is 'title', not one of due, priority"],
    ["the tasks showing only the done ones, which they no longer do", { plugins: { t: { type: "tasks", completed: "only" } } }, "plugins.t.completed is 'only', not one of hidden, shown"],
    ["a command ending in ;, which would run its first argument", { calendar: { remind: "notify-send x ;\n" } }, "calendar.remind ends in ';'"],
    ["a plugin's command ending in &&", { plugins: { t: { type: "tasks", done: "todo done &&" } } }, "plugins.t.done ends in '&&'"],
    ["a plugin key it does not declare ending in ;", { plugins: { t: { type: "tasks", don: "todo done ;" } } }, "plugins.t.don is not a setting"],
    ["an input's command ending in a pipe", menu([{ key: "x", desc: "X", icon: "x", list: "tray", input: { desc: "Add", cmd: "add |" } }]), "input.cmd ends in '|'"]
  ]

  Suite {
    cases: [
      {
        name: "no config, and the starter menu, have nothing wrong",
        until: () => Config.starterEntries.length > 0 && root.names({}, []) && root.names(root.menu(Array.from(Config.starterEntries)), [])
      },
      {
        name: "the starter names what ends the session by its verb, Shut down",
        until: () => JSON.stringify(Config.starterBar.right).includes("\"Shut down\"") && !JSON.stringify(Config.starterBar.right).includes("Shutdown")
      },
      {
        name: "the starter's Music level says why its rows dim with no player: its bar shows no song playing",
        until: () => {
          const music = Array.from(Config.starterEntries).find(entry => entry.key === "m");
          const song = Array.from(music?.bar?.left ?? []).find(item => item.status === "music");
          return !!song && song.format.includes("{song}") && Statuses.builtin.music.fields().song === "no song playing";
        }
      },
      {
        name: "an input handing a command its text, on a view in a bar, has nothing wrong",
        timeout: 0,
        until: () => root.names({ menu: { bar: { left: [{ key: "c", desc: "Calendar", status: "clock", view: "calendar", input: { desc: "Add an event", cmd: "true" } }] } } }, [])
      },
      {
        name: "a primary highlight has nothing wrong",
        timeout: 0,
        until: () => root.names({ theme: { highlight: "primary" } }, [])
      },
      {
        name: "a top-level input handing a command its text has nothing wrong",
        timeout: 0,
        until: () => root.names({ menu: { input: { desc: "Note", cmd: "true" } } }, [])
      },
      {
        name: "a docked level's letters on the body's, on its own key and on another docked level's have nothing wrong, as they act only with its cursor",
        timeout: 0,
        until: () => root.names({ menu: { layout: ["body", { level: "t" }, { level: "w" }], entries: [{ key: "c", desc: "Calendar", icon: "x", cmd: "true" }, { key: "w", desc: "Wi-Fi", submenu: [] },
            { key: "t", desc: "Tasks", list: "tray", submenu: ["c", "t", "n", "w"].map(key => ({ key, desc: key, icon: "x", cmd: "true" })) }] } }, [])
      },
      {
        name: "a layout in any order, or without an input or a bar, has nothing wrong",
        timeout: 0,
        until: () => root.names({ menu: { layout: ["bar", "body", "input"] } }, []) && root.names({ menu: { layout: ["body"] } }, [])
      },
      {
        name: "a level's layout of its bar alone, a row opening a level there with an input the layout it opened from shows, has nothing wrong",
        timeout: 0,
        until: () => root.names({ menu: { layout: ["body", "bar"], entries: [{ key: "r", desc: "Resize", icon: "x", layout: ["bar"], submenu: [{ key: ["Left", "Right"], desc: "Width", icon: "x", cmd: ["true", "true"] },
          { key: "f", desc: "Full width", icon: "x", cmd: "true" }, { key: "s", desc: "Sub", icon: "x", submenu: [] }] }] } }, [])
          && root.names(root.menu([{ key: "r", desc: "Resize", icon: "x", layout: ["bar"], submenu: [{ key: "y", desc: "Y", icon: "x", submenu: [], input: { desc: "Add", cmd: "true" } }] }]), [])
      },
      {
        name: "a fold on a list's level, a docked one's and a bar alone's, has nothing wrong",
        timeout: 0,
        until: () => root.names({ menu: { layout: ["input", { level: "t" }, "body", "bar"], entries: [{ key: "t", desc: "T", list: "tray", fold: "icons", submenu: [{ key: "m", desc: "M", icon: "x", cmd: "true" }] },
          { key: "r", desc: "Resize", icon: "x", fold: "icons", layout: ["bar"], submenu: [{ key: "f", desc: "F", icon: "x", cmd: "true" }] }] } }, [])
      },
      {
        name: "a docked list with a limit, and a docked level of a starter entry, have nothing wrong",
        timeout: 0,
        until: () => root.names({ menu: { layout: ["input", { level: "t" }, "body", "bar"], entries: [{ key: "t", desc: "T", list: "tray", limit: 3, input: { desc: "Add", cmd: "true" } }] } }, [])
          && root.names({ menu: { layout: [{ level: "a" }, "body"] } }, [])
      },
      {
        name: "an entry's layout, in a bar too, docking its level's own list with an input, shows inputs past a top layout without one",
        timeout: 0,
        until: () => root.names({ menu: { layout: ["body", "bar"], entries: [{ key: "x", desc: "X", icon: "x", layout: ["input", { level: "t" }, "body"],
          submenu: [{ key: "t", desc: "T", list: "tray", limit: 3, input: { desc: "Add", cmd: "true" } }, { key: "y", desc: "Y", icon: "x", submenu: [], input: { desc: "Add", cmd: "true" } }] }],
          bar: { left: [{ key: "c", desc: "Calendar", status: "clock", view: "calendar", layout: ["input", "body", "bar"] }] } } }, [])
      },
      {
        name: "a height in rows on the top level, a submenu, a list and bar entries opening a level, a keyed list's hiding items included, has nothing wrong",
        timeout: 0,
        until: () => root.names({ menu: { height: 4, entries: [{ key: "a", desc: "A", icon: "x", submenu: [], height: 5 }, { key: "b", desc: "B", icon: "x", list: "tray", height: 2 }],
          bar: { left: [{ key: "s", desc: "S", icon: "x", submenu: [], height: 3 }, { key: "l", desc: "L", icon: "x", list: "tray", hide: ["blueman"], height: 3 }] } } }, [])
      },
      {
        name: "a spacer by name or with its width, in the top level's bar and a level's, has nothing wrong",
        timeout: 0,
        until: () => root.names({ menu: { bar: { left: ["spacer", { spacer: 24 }], right: ["clock", "spacer", "battery"] },
          entries: [{ key: "a", desc: "A", icon: "x", submenu: [], bar: { center: [{ spacer: 4 }, "spacer"] } }] } }, [])
      },
      {
        name: "groups of names and entries, a spacer in one, in the top level's bar and a level's, have nothing wrong",
        timeout: 0,
        until: () => root.names({ menu: { bar: { right: [{ group: ["clock", "spacer", { desc: "Tray", list: "tray" }] }, "battery", { group: ["battery"] }] },
          entries: [{ key: "a", desc: "A", icon: "x", submenu: [], bar: { left: [{ group: [{ key: "b", desc: "B", cmd: "true" }] }] } }] } }, [])
      },
      {
        name: "the tray hiding items, in a bar and on a level, has nothing wrong",
        timeout: 0,
        until: () => root.names({ menu: { bar: { right: [{ desc: "Tray", list: "tray", limit: 5, hide: ["blueman"] }] }, entries: [{ key: "t", desc: "Tray", icon: "x", list: "tray", hide: ["blueman", "nm-applet"] }] } }, [])
      },
      {
        name: "a row without an icon has nothing wrong",
        timeout: 0,
        until: () => root.names(root.menu([{ key: "l", desc: "Lock", cmd: "true" }]), [])
      },
      {
        name: "a bar entry showing only its text has nothing wrong",
        timeout: 0,
        until: () => root.names({ menu: { bar: { left: [{ key: "x", desc: "Lock", cmd: "true" }] } } }, [])
      },
      {
        name: "a plugin's own settings have nothing wrong",
        timeout: 0,
        until: () => root.names({ plugins: { t: { type: "tasks", add: "true", sync: "true" } } }, [])
      },
      {
        name: "a plugin's icon and classes on its looks and items have nothing wrong",
        timeout: 0,
        until: () => root.names({ plugins: { x: { type: "command", icon: "g", show: { up: { icon: "u", class: "critical" }, down: { class: ["dim"], own: "x" } }, items: [{ id: "a", desc: "A", class: "warning" }, { id: "b", class: "" }] } } }, [])
      },
      {
        name: "a clock format of the codes the clock takes has nothing wrong",
        timeout: 0,
        until: () => root.names({ clock: { format: "%A, %-d%o %B %I:%M %p %y%Y%m%d%H %a %b 100%%" } }, [])
      },
      {
        name: "a command ending in an escaped semicolon has nothing wrong",
        timeout: 0,
        until: () => root.names({ calendar: { remind: "find . -exec echo {} \\;" } }, [])
      },
      {
        name: "a theme name that is neither yours nor shipped (config.json's Nord) names the presets",
        until: () => Config.themeWarning.includes("theme Nord not found") && Config.themeWarning.includes("nor a preset: catppuccin-latte, catppuccin-mocha")
      },
      {
        name: "an entry with a desc but no key is said to need only a key",
        timeout: 0,
        until: () => Validation.check(root.menu([{ desc: "Lock", icon: "x", cmd: "true" }])).join() === "menu: 'Lock' in the top level needs a key"
      }
    ].concat(root.wrong.map(([what, config, problem]) => ({
      name: what + " is named, and nothing else",
      timeout: 0,
      until: () => root.names(config, [].concat(problem))
    })), [
      // A reload would start the suite over, from the file as saved, and never reach its end.
      {
        name: "a save that changes nothing reloads nothing",
        start: () => root.save("{ \"theme\": { \"name\": \"Nord\" }, \"glyphs\": { \"batteryLevels\": \"x\" } }\n"),
        until: () => Date.now() - root.saved > 1000
      },
      {
        name: "a save caught halfway keeps the running config",
        start: () => root.save("{ \"theme\": "),
        until: () => Date.now() - root.saved > 1000
      }
    ])
  }

  property real saved: 0

  // The store's copy is read-only, so as an editor saves: written aside, then moved over it.
  function save(text) {
    saved = Date.now();
    Quickshell.execDetached(["sh", "-c", "printf %s \"$2\" > \"$1.new\" && mv -f \"$1.new\" \"$1\"", "sh", Config.configDir + "/config.json", text]);
  }
}
