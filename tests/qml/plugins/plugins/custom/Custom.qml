import qs

Plugin {
  id: root
  // Its `pick` action's choices, c1 to c<count>, the first with a dot.
  property int count: 3
  property string picked: "c1"
  // Its `toggle` action's: t1 to t3, those listed on.
  property var on: ["t1"]
  // What its `peek` action is told, in order: each preview and choice of p1 to p3, p1 in use.
  property var peeks: []

  text: "from the user's folder"
  actions: ({
      pick: {
        icon: () => "",
        detail: () => root.picked,
        available: () => true,
        choices: () => Array.from({ length: root.count }, (_, i) => ({ id: "c" + (i + 1), active: "c" + (i + 1) === root.picked, dot: i === 0 ? "#33b679" : "" })),
        choose: id => root.picked = id
      },
      toggle: {
        icon: () => "",
        available: () => true,
        multiple: true,
        choices: () => ["t1", "t2", "t3"].map((id, i) => ({ id, active: root.on.includes(id), dot: i === 1 ? "#33b679" : "" })),
        choose: id => root.on = root.on.includes(id) ? root.on.filter(other => other !== id) : root.on.concat([id])
      },
      peek: {
        icon: () => "",
        available: () => true,
        choices: () => ["p1", "p2", "p3"].map(id => ({ id, active: id === "p1" })),
        preview: id => root.peeks = root.peeks.concat(["preview " + id]),
        choose: id => root.peeks = root.peeks.concat(["choose " + id])
      }
    })
}
