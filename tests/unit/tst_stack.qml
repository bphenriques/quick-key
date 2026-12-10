import QtQuick
import QtTest
import "stack.js" as Stack

TestCase {
  name: "stack"

  function test_focusMovedElsewhere() {
    verify(Stack.leaves(true, "DP-1", "eDP-1"));
  }

  function test_focusStays() {
    verify(!Stack.leaves(true, "eDP-1", "eDP-1"));
  }

  function test_focusUnknown() {
    verify(!Stack.leaves(true, "", "eDP-1"));
  }

  function test_hidden() {
    verify(!Stack.leaves(false, "DP-1", "eDP-1"));
  }
}
