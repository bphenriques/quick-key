import QtQuick
import "cursor.js" as Steps

// The row the arrows are on, by id, over rows laid out row-major in `columns`; its owner says what Return runs.
QtObject {
  id: root

  property var ids: []
  property int columns: 1
  // The arrows its owner leaves free.
  property var free: []
  // Where the first arrow moves from (the item in use); unset, it lands on the first row or the last.
  property var from: undefined
  // None until an arrow moves it, or once its row leaves.
  readonly property var current: ids.includes(internal.at) ? internal.at : undefined

  // Whether the key moved it.
  function key(name) {
    const next = Steps.next(ids.length, columns, ids.indexOf(current ?? from), name, free);
    if (next >= 0) internal.at = ids[next];
    return next >= 0;
  }

  function atEdge(name) {
    return Steps.atEdge(ids.length, columns, ids.indexOf(current), name);
  }

  function point(id) {
    internal.at = id;
  }

  readonly property QtObject internal: QtObject {
    property var at: undefined
  }
}
