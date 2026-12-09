import QtQuick
import QtTest
import "scheme.js" as Scheme

TestCase {
  name: "scheme"

  // As gsettings gets it, as its monitor reports a change, as a command of one's own may print it; nothing, nothing.
  function test_of() {
    compare(Scheme.of("'prefer-dark'"), "prefer-dark");
    compare(Scheme.of("color-scheme: 'default'"), "default");
    compare(Scheme.of("prefer-light\n"), "prefer-light");
    compare(Scheme.of(undefined), "");
  }

  // Dark goes light; light, the default or nothing yet goes dark.
  function test_toggled() {
    compare(Scheme.toggled("prefer-dark"), "default");
    compare(Scheme.toggled("default"), "prefer-dark");
    compare(Scheme.toggled("prefer-light"), "prefer-dark");
    compare(Scheme.toggled(""), "prefer-dark");
  }
}
