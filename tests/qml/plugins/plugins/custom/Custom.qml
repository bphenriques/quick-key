import qs

Plugin {
  id: root
  // Its `pick` action's choices, c1 to c<count>.
  property int count: 3
  property string picked: "c1"

  text: "from the user's folder"
  actions: ({
      pick: {
        icon: () => "",
        detail: () => root.picked,
        available: () => true,
        choices: () => Array.from({ length: root.count }, (_, i) => ({ id: "c" + (i + 1), active: "c" + (i + 1) === root.picked })),
        choose: id => root.picked = id
      }
    })
}
