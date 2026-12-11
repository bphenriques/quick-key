import QtQuick
import QtTest
import "keys.js" as Keys

TestCase {
  name: "keys"

  function test_label() {
    compare(Keys.label("Ctrl+x"), "C-x");
    compare(Keys.label("Ctrl+Shift+Return"), "C-S-RET");
    compare(Keys.label("Ctrl+Shift+x"), "C-X");
    compare(Keys.label("Ctrl+X"), "C-X");
    compare(Keys.label("Mod+N"), "s-n");
    compare(Keys.label("Mod+Shift+n"), "s-N");
    compare(Keys.label(["Left", "Right"], true), "←→");
    compare(Keys.label(["Ctrl+a", "b"], true), "C-ab");
    compare(Keys.label(["Ctrl+v", "Ctrl+V"], true), "C-v/V");
    compare(Keys.label("Mod+n"), "s-n");
  }

  function test_named() {
    for (const name of Object.keys(Keys.named)) verify(Keys.named[name].label && Keys.label(name) === Keys.named[name].label, name);
    compare(Keys.label("Ctrl+Page_Down"), "C-PgDn");
    compare(Keys.named.Up.code, Qt.Key_Up);
  }

  function test_assign() {
    compare(Keys.assign(["Open", "Off", "Other"], ["x"]), ["o", "f", "t"]);
    compare(Keys.assign(["Xylophone"], ["x"]), ["y"]);
    compare(Keys.assign(["!!"], [], ""), [""]);
  }

  function test_glob() {
    verify(Keys.glob("Firefox*", "Firefox Nightly"));
    verify(!Keys.glob("a.b", "aXb"));
  }

  function test_gutter() {
    compare(Keys.gutter(1), 1);
    compare(Keys.gutter(3), 4);
  }
}
