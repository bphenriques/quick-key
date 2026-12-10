import QtQuick
import Quickshell
import Quickshell.Io
import qs
import "schema.js" as Schema

// config.json's JSON Schema to $OUT, from the tables the check reads; docs.nix runs it in the shell's root (docs/src/configuration.md).
ShellRoot {
  id: root

  FileView {
    id: out
    path: Quickshell.env("OUT")
    printErrors: false
    onSaved: Qt.quit()
    onSaveFailed: Qt.exit(1)
  }

  function generate() {
    try {
      out.setText(JSON.stringify(Schema.build({ fields: Validation.fields, kinds: Config.declaredKinds, rule: Validation.rule, islands: Validation.islands, slots: Validation.barSlots }), null, 2) + "\n");
    } catch (error) {
      console.error("schema:", error, error.stack);
      Qt.exit(1);
    }
  }

  // After Config has read its kinds.
  Component.onCompleted: Qt.callLater(generate)
}
