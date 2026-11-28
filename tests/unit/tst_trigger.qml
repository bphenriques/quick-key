import QtQuick
import QtTest
import "trigger.js" as Trigger

// The socket's lines, pure: what each asks and what it answers.
TestCase {
  name: "trigger"

  readonly property var targets: ({
      menu: {
        toggle: () => undefined,
        press: path => path === "a 2",
        keys: () => "- `a` Audio",
        broken: () => {
          throw new Error("no menu");
        }
      }
    })

  function test_path() {
    compare(Trigger.path("/run/user/1000", "wayland-1"), "/run/user/1000/quick-key-wayland-1.sock");
    compare(Trigger.path("", ""), "/tmp/quick-key-wayland-0.sock");
  }

  function test_parse() {
    compare(Trigger.parse("menu toggle"), { target: "menu", call: "toggle", argument: "" });
    compare(Trigger.parse("  menu press a  2 \r"), { target: "menu", call: "press", argument: "a  2" });
    compare(Trigger.parse("menu toggleEntry c\n"), { target: "menu", call: "toggleEntry", argument: "c" });
    compare(Trigger.parse("menu"), null);
    compare(Trigger.parse(""), null);
  }

  function test_answer() {
    compare(Trigger.answer("menu toggle", targets), "");
    compare(Trigger.answer("menu press a 2", targets), "true");
    compare(Trigger.answer("menu press a 3", targets), "false");
    compare(Trigger.answer("menu keys", targets), "- `a` Audio");
    compare(Trigger.answer("menu missing", targets), "error: no such call: menu missing");
    compare(Trigger.answer("other toggle", targets), "error: no such call: other toggle");
    // Only the table's own calls, never what every object has.
    compare(Trigger.answer("menu toString", targets), "error: no such call: menu toString");
    compare(Trigger.answer("menu", targets), "error: no such call: menu");
    compare(Trigger.answer("menu broken", targets), "error: no menu");
  }
}
