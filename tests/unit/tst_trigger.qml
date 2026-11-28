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
        echo: argument => argument,
        keys: () => "- `a` Audio",
        broken: () => {
          throw new Error("no menu");
        }
      }
    })

  function test_answer() {
    compare(Trigger.answer("menu toggle", targets), "");
    compare(Trigger.answer("menu press a 2", targets), "true");
    compare(Trigger.answer("menu press a 3", targets), "false");
    compare(Trigger.answer("  menu echo a  2 \r", targets), "a  2");
    compare(Trigger.answer("menu echo c\n", targets), "c");
    compare(Trigger.answer("menu keys", targets), "- `a` Audio");
    compare(Trigger.answer("menu missing", targets), "error: no such call: menu missing");
    compare(Trigger.answer("other toggle", targets), "error: no such call: other toggle");
    // Only the table's own calls, never what every object has.
    compare(Trigger.answer("menu toString", targets), "error: no such call: menu toString");
    compare(Trigger.answer("menu", targets), "error: no such call: menu");
    compare(Trigger.answer("", targets), "error: no such call: ");
    compare(Trigger.answer("menu broken", targets), "error: no menu");
  }
}
