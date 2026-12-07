import QtQuick
import QtTest
import "colours.js" as Colours

// Colours written as CSS writes them, read in Qt's order.
TestCase {
  name: "colours"

  function test_qt() {
    compare(Colours.qt("#abc"), "#abc");
    compare(Colours.qt("#1d1f21"), "#1d1f21");
    compare(Colours.qt("#1d1f2180"), "#801d1f21");
    compare(Colours.qt("transparent"), "transparent");
    compare(Colours.qt(""), "");
  }

  function test_qtReadsAlphaLast() {
    const colour = Qt.color(Colours.qt("#ff000080"));
    verify(colour.r === 1 && colour.g === 0 && colour.b === 0 && Math.abs(colour.a - 128 / 255) < 0.001);
  }

  function test_valid() {
    verify(Colours.valid("#abc") && Colours.valid("#AABBCC") && Colours.valid("#aabbcc80"));
    verify(!Colours.valid("#abcd") && !Colours.valid("aabbcc") && !Colours.valid("rgba(255,0,0,0.5)") && !Colours.valid(5));
  }
}
