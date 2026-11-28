import QtQuick
import QtTest
import "osd.js" as Osd

// The output a pop-up shows on, as a showing starts.
TestCase {
  name: "osd"

  readonly property var screens: ["HDMI-A-1", "eDP-1"]

  function test_output() {
    // Brightness shows on its panel's output, wherever the focus is.
    compare(Osd.output("eDP-1", screens, "HDMI-A-1"), "eDP-1");
    // A status concerning no output, the volume, shows on the focused one.
    compare(Osd.output("", screens, "HDMI-A-1"), "HDMI-A-1");
    // An output that is no screen (named by make, model and serial, or gone) leaves it to the focus.
    compare(Osd.output("DP-3", screens, "HDMI-A-1"), "HDMI-A-1");
  }
}
