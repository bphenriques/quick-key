import QtQuick
import QtTest
import "keymap.js" as Keymap

TestCase {
  name: "keymap"

  readonly property var words: ({ helpMove: "Move", helpRun: "Run", helpBack: "Back", helpClear: "Clear", helpTab: "Tab", helpFilter: "Filter", helpItemMenu: "Menu", helpBarItemMenu: "Bar menu", helpBarKeys: "Bar", helpSendLeave: "Send" })
  readonly property var letters: ["a", "A", "b", "d", "w", "m"].map(key => ({ key, desc: key }))
  readonly property var tasks: [{ key: "s", desc: "Sort" }, { key: "c", desc: "Done" }, { key: "y", desc: "Sync" }].concat([1, 2, 3].map(i => ({ key: String(i), desc: "Task " + i, listed: true })))
  // The owner's: Tasks docked on t (Sort, Done, Sync; three items, the rest on /), the top level's letters with the cursor, the bar's Ctrl keys.
  readonly property var owner: Keymap.rest({
    islands: [
      { name: "t", items: tasks, filters: true, onBar: true, docked: true },
      { name: "body", items: letters, docks: [{ key: "t", desc: "Tasks" }], focused: true, free: ["Up", "Down", "Left", "Right"] }
    ],
    bar: [{ key: "x", desc: "X" }, { key: "1", desc: "Tray", app: { hasMenu: true } }],
    holds: { Ctrl: true },
    tab: true,
    words: words
  })
  readonly property var starter: Keymap.rest({ islands: [{ name: "body", items: letters, focused: true, free: ["Up", "Down", "Left", "Right"] }], bar: [{ key: "c", desc: "Calendar" }], words: words })
  readonly property var calendar: [{ key: ["Left", "Right"], desc: "Day" }, { key: ["Up", "Down"], desc: "Week" }, { key: ["Ctrl+Up", "Ctrl+Down"], desc: "Year" }, { key: "t" }, { key: "Return" }]
  readonly property var viewLevel: Keymap.rest({ islands: [{ name: "body", items: [{ key: "Right", desc: "Shadowed" }, { key: "n", desc: "New" }], view: calendar, focused: true }], words: words })

  function to(bindings, name) {
    const hit = Keymap.route(bindings, name);
    return hit ? hit.island + ":" + hit.what : "";
  }

  function test_isDigit() {
    verify(Keymap.isDigit("0") && Keymap.isDigit("9"));
    verify(!Keymap.isDigit("a") && !Keymap.isDigit("10") && !Keymap.isDigit("Alt+1") && !Keymap.isDigit(undefined));
  }

  function test_owner_routes_by_owner() {
    compare(to(owner, "2"), "t:row");
    compare(Keymap.route(owner, "2").item.desc, "Task 2");
    compare(to(owner, "a"), "body:row");
    compare(to(owner, "s"), "");
    compare(to(owner, "t"), "body:dock");
    compare(to(owner, "0"), "");
    compare(to(owner, "/"), "t:filter");
    compare(to(owner, "Ctrl+x"), "bar:bar");
    compare(to(owner, "Ctrl+Alt+1"), "bar:itemMenu");
    compare(to(owner, "Up"), "body:cursor");
    compare(to(owner, "Tab"), ":tab");
    compare(to(owner, "4"), "");
    compare(to(owner, "Escape"), ":back");
    compare(to(owner, ""), "");
    compare(Keymap.overlaps(owner), []);
  }

  // A docked level's letters act while it has the cursor, on its bar too, and before the top level's, which take a letter it leaves; its digits act from anywhere.
  function test_docked_letters() {
    const at = (cursor, more = []) => Keymap.rest({
      islands: [
        { name: "t", items: tasks.concat(more), docked: true, onBar: true, focused: cursor === "t", barShows: cursor !== "body" },
        { name: "body", items: letters.concat([{ key: "s", desc: "Search" }]), docks: [{ key: "t", desc: "Tasks" }], focused: cursor === "body" }
      ],
      words: words
    });
    const shift = [{ key: "N", desc: "Newer" }];
    compare(to(at("body"), "s"), "body:row");
    compare(to(at("body"), "c"), "");
    compare(to(at("body", shift), "N"), "");
    compare(to(at("body"), "2"), "t:row");
    compare(to(at("body"), "t"), "body:dock");
    compare(to(at("t"), "s"), "t:row");
    compare(to(at("bar"), "s"), "t:row");
    compare(to(at("t", shift), "N"), "t:row");
    compare(to(at("t"), "a"), "body:row");
    compare(to(at("t"), "2"), "t:row");
    compare(to(at("t"), "t"), "body:dock");
    const newTask = [{ key: "t", desc: "New task" }];
    compare(to(at("t", newTask), "t"), "t:row");
    compare(Keymap.route(at("t", newTask), "t").item.desc, "New task");
    compare(to(at("body", newTask), "t"), "body:dock");
  }

  // A key path never presses the cursor's keys: they say so.
  function test_cursor_keys() {
    compare(owner.filter(binding => binding.cursor).map(binding => binding.key), ["Up", "Down", "Left", "Right", "Return"]);
    compare(Keymap.route(owner, "Return").item, null);
  }

  // Return runs the cursor's row, a capital's too: Shift guards the letter alone.
  function test_return_runs_capital() {
    const capital = Keymap.rest({ islands: [{ name: "body", items: letters, focused: true, free: ["Up", "Down"], cursorItem: letters[1] }], words: words });
    compare(Keymap.route(capital, "Return").item.key, "A");
  }

  function test_starter() {
    compare(to(starter, "A"), "body:row");
    compare(to(starter, "1"), "");
    compare(to(starter, "Tab"), "");
    compare(to(starter, "Ctrl+c"), "bar:bar");
    compare(Keymap.overlaps(starter), []);
  }

  // Precedence is the table's order: a view's keys, then rows, then the cursor.
  function test_precedence() {
    compare(to(viewLevel, "Right"), "body:view");
    compare(to(viewLevel, "Return"), "body:view");
    compare(to(viewLevel, "n"), "body:row");
    const order = what => owner.findIndex(binding => binding.what === what);
    verify(order("row") < order("bar") && order("bar") < order("cursor"));
  }

  // A view's arrows and Return are its cursor: only while its island has it.
  function test_view_cursor() {
    const docked = Keymap.rest({ islands: [{ name: "e", view: calendar }, { name: "body", items: letters, focused: true, free: ["Up", "Down"] }] });
    compare(to(docked, "Up"), "body:cursor");
    compare(to(docked, "Ctrl+Up"), "e:view");
    compare(to(docked, "t"), "e:view");
  }

  // The cursor on the bar: the island whose bar it is keeps its actions there, off `?`; the bar takes the arrows and Return, digits and Ctrl keeping their targets.
  function test_cursor_on_bar() {
    const cursorOnBar = Keymap.rest({
      islands: [
        { name: "t", items: tasks, onBar: true, docked: true, barShows: true, free: ["Up", "Down"] },
        { name: "body", items: letters, free: ["Up", "Down", "Left", "Right"] },
        { name: "bar", focused: true, free: ["Up", "Down", "Left", "Right"], cursorItem: { key: "x", desc: "X" } }
      ],
      bar: [{ key: "x", desc: "X" }],
      words: words
    });
    compare(to(cursorOnBar, "Right"), "bar:cursor");
    compare(Keymap.route(cursorOnBar, "Return").item.desc, "X");
    compare(to(cursorOnBar, "2"), "t:row");
    compare(to(cursorOnBar, "s"), "t:row");
    compare(to(cursorOnBar, "Ctrl+x"), "bar:bar");
    verify(!Keymap.help(cursorOnBar).some(entry => entry.desc === "Sort"));
  }

  // An island's actions folded to glyphs on the bar, or off it with the cursor elsewhere, are named on `?` with their value; a docked level's are left out then.
  function test_unshown_actions() {
    const sorted = [{ key: "s", desc: "Sort", detail: "by priority" }, { key: "1", desc: "Task", listed: true }];
    const sort = (islands, folded) => Keymap.help(Keymap.rest({ islands, words: words }), folded).filter(entry => entry.desc === "Sort").map(entry => entry.detail);
    compare(sort([{ name: "body", items: sorted, onBar: true, focused: true }]), []);
    compare(sort([{ name: "body", items: sorted, onBar: true, focused: true }], "body"), ["by priority"]);
    compare(sort([{ name: "t", items: sorted, onBar: true }, { name: "body", items: letters, focused: true }]), ["by priority"]);
    compare(sort([{ name: "t", items: sorted, onBar: true, docked: true }, { name: "body", items: letters, focused: true }]), []);
    // Only one whose actions sit on the bar: a top level's entries are rows of their own.
    compare(sort([{ name: "body", items: sorted, focused: true }], "body"), []);
  }

  // A row's ←→ pair yields to the bar's cursor while it stands there, and only then.
  function test_bar_takes_arrows_from_a_pair() {
    const pair = [{ key: ["Left", "Right"], desc: "Volume" }];
    const at = cursorOnBar => Keymap.rest({ islands: [{ name: "body", items: pair, focused: !cursorOnBar, free: ["Up", "Down"] }, { name: "bar", focused: cursorOnBar, free: ["Left", "Right"], takes: ["Left", "Right"] }], words: words });
    compare(to(at(true), "Right"), "bar:cursor");
    compare(Keymap.help(at(true)).find(entry => entry.desc === "Move").key.join(), "Left,Right");
    compare(to(at(false), "Right"), "body:row");
  }

  // Typing, a letter, a digit or an arrow reaches nothing and yields; Escape and Tab still act. Filtering, its island's digits act and others' yield.
  function test_yields() {
    const typing = Keymap.typing({ tab: true, bar: [{ key: "x", desc: "X" }], words: words });
    verify(Keymap.yields(typing, "a", "body"));
    verify(Keymap.yields(typing, "2", "t"));
    verify(Keymap.yields(typing, ["Left", "Right"], "body"));
    verify(!Keymap.yields(typing, "Escape", "body"));
    verify(!Keymap.yields(typing, "Tab", "body"));
    verify(!Keymap.yields(typing, "", "body"));
    const filtering = Keymap.filtering({ island: "body", rows: [{ id: "a" }], item: null, size: 9, bar: [] });
    verify(!Keymap.yields(filtering, "1", "body"));
    verify(Keymap.yields(filtering, "1", "t"));
    verify(Keymap.yields(filtering, "a", "body"));
  }

  // A pair whose action takes a step steps by 1 on its keys with Ctrl, listed on `?`; a command pair has none, and the check refuses a row on one.
  function test_fine_step() {
    const fineWords = Object.assign({ fine: desc => desc + ", fine" }, words);
    const rows = [{ key: ["Left", "Right"], desc: "Volume", paired: true, fine: true }, { key: ["Down", "Up"], desc: "Cmd", paired: true }];
    const level = Keymap.rest({ islands: [{ name: "body", items: rows, focused: true }], words: fineWords });
    compare(to(level, "Ctrl+Right"), "body:fine");
    compare(Keymap.route(level, "Ctrl+Right").name, "Right");
    compare(to(level, "Right"), "body:row");
    compare(to(level, "Ctrl+Up"), "");
    compare(Keymap.help(level).map(entry => [].concat(entry.key).join() + " " + entry.desc), ["Ctrl+Left,Ctrl+Right Volume, fine", "Escape Back"]);
    const clash = Keymap.overlaps(Keymap.ofLevel({ entries: [{ key: ["Left", "Right"], desc: "Volume", action: "sinkVolume" }, { key: "Ctrl+Left", desc: "Back", cmd: "true" }] }, {}, { sinkVolume: { fine: true } }, fineWords));
    compare(clash.map(overlap => overlap.key + ":" + overlap.held.map(binding => binding.label).join("+")), ["Ctrl+Left:Back+Volume, fine"]);
  }

  function test_filter_typing_help_modes() {
    const filtering = Keymap.filtering({ island: "t", rows: [{ id: "a" }], item: { id: "a" }, size: 9 });
    compare(to(filtering, "1"), "t:choose");
    compare(to(filtering, "5"), "t:choose");
    compare(to(filtering, "a"), "");
    compare(to(filtering, "Page_Down"), "t:page");
    const typing = Keymap.typing({ tab: true, words });
    compare(to(typing, "a"), "");
    compare(to(typing, "Backtab"), ":tab");
    compare(to(typing, "Ctrl+r"), "");
    // Ctrl reaches the bar wherever the keys are: typing, or filtering.
    compare(to(Keymap.typing({ tab: true, bar: [{ key: "x", desc: "X" }] }), "Ctrl+x"), "bar:bar");
    compare(to(Keymap.filtering({ island: "t", rows: [], size: 9, bar: [{ key: "x", desc: "X" }] }), "Ctrl+x"), "bar:bar");
    compare(to(Keymap.helping(), "x"), ":closeHelp");
    compare(to(Keymap.helping(), ""), "");
  }

  // `?` lists each described key once, keys sharing a description as one, in the table's order.
  function test_help() {
    const listed = bindings => Keymap.help(bindings).map(entry => [].concat(entry.key).join() + " " + entry.desc);
    compare(listed(viewLevel), ["Left,Right Day", "Up,Down Week", "Ctrl+Up,Ctrl+Down Year", "Escape Back"]);
    // Tasks' actions, which act only with its cursor, are left out while the body has it.
    compare(listed(owner), ["Ctrl+ Bar", "t Tasks", "Ctrl+Alt+1 Bar menu", "Up,Down,Left,Right Move", "Return Run", "/ Filter", "Tab Tab", "Escape Back"]);
    compare(Keymap.help(owner)[3].paired, true);
    compare(listed(Keymap.typing({ tab: true, words })), ["Tab Tab", "Ctrl+Shift+Return Send", "Escape Back"]);
    // ESC says Clear only while there is text to clear.
    compare(listed(Keymap.typing({ tab: true, clears: true, words })).pop(), "Escape Clear");
  }

  // The check: two docked lists, a bar key the body binds with Ctrl, a view's key on a docked level.
  function test_overlaps() {
    const clash = Keymap.overlaps(Keymap.ofLevel({
      entries: [
        { key: "c", desc: "Calendar" },
        { key: "Ctrl+x", desc: "Cut" },
        { key: "t", desc: "Tasks", list: "tasks", limit: 3, submenu: [{ key: "c", desc: "Done" }] },
        { key: "n", desc: "Notes", list: "notes", limit: 2 }
      ],
      docked: ["t", "n"],
      bar: [{ key: "x", desc: "X" }]
    }, {}));
    compare(clash.map(overlap => overlap.key + ":" + overlap.held.map(binding => binding.island + " " + binding.label).join("+")),
      ["Ctrl+x:body Cut+bar X", "1:t Tasks+n Notes", "2:t Tasks+n Notes"]);
    const viewed = Keymap.overlaps(Keymap.ofLevel({ entries: [{ key: "t", desc: "Tasks", list: "tasks" }], docked: ["t"], view: "calendar" }, { calendar: { keys: calendar } }));
    compare(viewed.map(overlap => overlap.key + ":" + overlap.held.map(binding => binding.label).join("+")), ["t:the calendar view+Tasks"]);
    // A docked list on a level whose body lists too.
    const lists = Keymap.overlaps(Keymap.ofLevel({ entries: [{ key: "e", desc: "Events", list: "events", limit: 2 }], docked: ["e"], list: "wifi" }, {}));
    compare(lists.map(overlap => overlap.key + ":" + overlap.held.map(binding => binding.island).join("+")), ["1:body+e", "2:body+e"]);
    // A second entry on a docked key stays a row of the body.
    const twice = Keymap.overlaps(Keymap.ofLevel({ entries: [{ key: "t", desc: "Tasks", list: "tasks" }, { key: "t", desc: "Tea", cmd: "true" }], docked: ["t"] }, {}));
    compare(twice.map(overlap => overlap.key + ":" + overlap.held.map(binding => binding.what + " " + binding.label).join("+")), ["t:row Tea+dock Tasks"]);
  }

  // A docked level's letters meet neither the body's nor its own key: they act only with its cursor.
  function test_owner_layout_passes() {
    const level = Keymap.ofLevel({ entries: letters.concat([{ key: "t", desc: "Tasks", list: "tasks", limit: 3, submenu: [{ key: "s" }, { key: "c" }, { key: "y" }, { key: "t" }, { key: "a" }, { key: "N" }] }]), docked: ["t"], bar: [{ key: "x" }] }, {});
    compare(Keymap.overlaps(level), []);
    compare(to(level, "2"), "t:row");
    compare(to(level, "t"), "body:dock");
  }
}
