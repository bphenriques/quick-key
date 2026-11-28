import QtQuick

// A MouseArea that turns the wheel into steps, one per notch, up or down: touchpads send many small deltas.
MouseArea {
  id: root

  property int delta: 0

  signal stepped(bool up)

  // What part of a notch is left as its surface closes counts toward none.
  onVisibleChanged: delta = 0

  onWheel: wheel => {
    delta += wheel.angleDelta.y;
    while (Math.abs(delta) >= 120) {
      root.stepped(delta > 0);
      delta -= Math.sign(delta) * 120;
    }
  }
}
