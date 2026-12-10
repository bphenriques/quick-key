import QtQuick
import QtTest
import "contract.js" as Contract
import "schema.js" as Schema

TestCase {
  name: "schema"

  readonly property var fields: Contract.fields({ states: {}, lists: {}, views: { calendar: {} }, statuses: {}, columns: [1, 9], kind: () => "map", legend: () => "" })
  readonly property var schema: Schema.build({ fields, kinds: { menu: { width: "number", columns: "number", entries: "object", bar: { left: "object" } }, theme: { appIcons: "string" } },
    rule: (path, kind) => kind === "number" ? { range: path === "menu.columns" ? [1, 9] : [200], whole: path === "menu.columns" } : { choices: path === "theme.appIcons" ? ["grey", "tint"] : undefined },
    islands: ["input", "body", "bar"], slots: ["left"] })

  function test_settings() {
    compare(schema.properties.menu.properties.columns, { type: "integer", minimum: 1, maximum: 9 });
    compare(schema.properties.menu.properties.width, { type: "number", minimum: 200 });
    compare(schema.properties.theme.properties.appIcons.enum, ["grey", "tint"]);
    compare(schema.properties.menu.properties.entries.items.$ref, "#/$defs/entry");
    compare(schema.properties.$schema.type, "string");
    compare(schema.additionalProperties, false);
  }

  // Each place takes the fields the table lets it, nothing else.
  function test_places() {
    const entry = schema.$defs.entry;
    verify(!entry.else.propertyNames.enum.includes("columns"));
    verify(entry.then.propertyNames.enum.includes("limit"));
    const keyless = schema.$defs.barEntry.allOf[1];
    compare(keyless.then.propertyNames.enum, ["desc", "list", "pins", "hide", "limit"]);
    verify(keyless.else.then.propertyNames.enum.includes("shortcut") && !keyless.else.then.propertyNames.enum.includes("limit"));
    compare(schema.$defs.bar.properties.left.items.$ref, "#/$defs/barPart");
  }
}
