import QtQuick

// One step per notch: touchpads send many small deltas.
MouseArea {
  id: root

  property int delta: 0

  signal stepped(bool up)

  // A part notch left as its surface closes counts toward none.
  onVisibleChanged: delta = 0

  onWheel: wheel => {
    delta += wheel.angleDelta.y;
    while (Math.abs(delta) >= 120) {
      root.stepped(delta > 0);
      delta -= Math.sign(delta) * 120;
    }
  }
}
