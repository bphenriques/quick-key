import qs

Plugin {
  id: root
  // Its `pick` action's choices, c1 to c<count>, the first with a dot.
  property int count: 3
  property string picked: "c1"
  property bool pickable: true
  // Its `toggle` action's: t1 to t3, those listed on.
  property var on: ["t1"]

  text: "from the user's folder"
  actions: ({
      pick: {
        icon: () => "",
        detail: () => root.picked,
        available: () => root.pickable,
        choices: () => Array.from({ length: root.count }, (_, i) => ({ id: "c" + (i + 1), active: "c" + (i + 1) === root.picked, dot: i === 0 ? "#33b679" : "" })),
        choose: id => root.picked = id
      },
      toggle: {
        icon: () => "",
        available: () => true,
        multiple: true,
        choices: () => ["t1", "t2", "t3"].map((id, i) => ({ id, active: root.on.includes(id), dot: i === 1 ? "#33b679" : "" })),
        choose: id => root.on = root.on.includes(id) ? root.on.filter(other => other !== id) : root.on.concat([id])
      }
    })
}
