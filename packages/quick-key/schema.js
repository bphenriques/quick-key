.pragma library

// config.json's JSON Schema (draft 2020-12), for editors and other packagers: its structure only, from the tables the check reads; the check is the complete one.

// Given a level's entry, as Contract.placeOf tells one.
const opensLevel = { anyOf: [{ required: ["submenu"] }, { required: ["list"] }, { required: ["view"] }] };

// The fields `fields` lets one of `places` take.
function namesOn(fields, places) {
  return { propertyNames: { enum: Object.keys(fields).filter(field => places.some(place => fields[field].on.includes(place))) } };
}

// By its rule: a range, a whole number, choices.
function valueOf(rule, kind) {
  if (kind === "number") {
    const schema = { type: rule.whole ? "integer" : "number" };
    if (rule.range) schema.minimum = rule.range[0];
    if (rule.range && rule.range[1] !== undefined && rule.range[1] !== Infinity) schema.maximum = rule.range[1];
    return schema;
  }
  if (kind === "string") return rule.choices ? { type: "string", enum: rule.choices } : { type: "string" };
  return { boolean: { type: "boolean" }, list: { type: "array" }, map: { type: "object" } }[kind] ?? {};
}

// A field's value: one taking entries, a bar or an input points at its definition.
function fieldOf(name, rule) {
  const strings = { type: "array", items: { type: "string" } };
  const own = {
    key: { anyOf: [{ type: "string" }, strings] },
    cmd: { anyOf: [{ type: "string" }, strings] },
    submenu: { type: "array", items: { $ref: "#/$defs/entry" } },
    bar: { $ref: "#/$defs/bar" },
    input: { $ref: "#/$defs/input" },
    layout: { $ref: "#/$defs/layout" },
    pins: { type: "array", maxItems: 9, items: { type: "object", properties: { match: { type: "string" }, desc: { type: "string" }, icon: { type: "string" } }, required: ["match", "desc"], additionalProperties: false } },
    hide: strings,
    legend: strings
  };
  return own[name] ?? valueOf(rule, [].concat(rule.kind)[0]);
}

// Given { fields, kinds, rule, islands, slots }: Validation's fields, Config.declaredKinds, Validation.rule, the islands and the bar's slots.
function build(given) {
  const fields = given.fields;
  const properties = {};
  for (const name of Object.keys(fields)) properties[name] = fieldOf(name, fields[name]);
  const special = {
    "menu.entries": { type: "array", items: { $ref: "#/$defs/entry" } },
    "menu.input": { $ref: "#/$defs/input" },
    "menu.layout": { $ref: "#/$defs/layout" },
    "menu.height": valueOf(fields.height, "number"),
    plugins: { type: "object", additionalProperties: { type: "object", properties: { type: { type: "string" } } } }
  };
  for (const slot of given.slots) special["menu.bar." + slot] = { type: "array", items: { $ref: "#/$defs/barPart" } };
  const group = (kinds, prefix) => {
    const schema = { type: "object", properties: {}, additionalProperties: false };
    for (const key of Object.keys(kinds)) {
      const path = prefix + key;
      schema.properties[key] = special[path] ?? (typeof kinds[key] === "object" ? group(kinds[key], path + ".") : valueOf(given.rule(path, kinds[key]), kinds[key]));
    }
    return schema;
  };
  const top = group(given.kinds, "");
  top.properties = Object.assign({ $schema: { type: "string" } }, top.properties);
  // A pinned level is known only from a layout, so a row opening a level takes what one pinned would.
  return Object.assign({ $schema: "https://json-schema.org/draft/2020-12/schema", title: "quick-key config.json" }, top, {
    $defs: {
      entry: { type: "object", properties, unevaluatedProperties: false, if: opensLevel, then: namesOn(fields, ["level", "pinned"]), else: namesOn(fields, ["row"]) },
      barPart: { anyOf: [{ type: "string" }, { $ref: "#/$defs/barEntry" }] },
      barEntry: {
        type: "object", properties, unevaluatedProperties: false,
        allOf: [{ if: { required: ["spacer"] }, then: { propertyNames: { enum: ["spacer"] } } },
          { if: { required: ["list"], not: { required: ["key"] } }, then: namesOn(fields, ["barList"]), else: { if: opensLevel, then: namesOn(fields, ["barLevel"]), else: namesOn(fields, ["bar"]) } }]
      },
      bar: { type: "object", properties: given.slots.reduce((slots, slot) => Object.assign(slots, { [slot]: special["menu.bar." + slot] }), {}), additionalProperties: false },
      input: { type: "object", properties: { desc: { type: "string" }, cmd: { type: "string" }, plugin: { type: "string" }, context: { type: "string" }, after: { type: "string" } },
        required: ["desc"], additionalProperties: false },
      layout: { type: "array", items: { anyOf: [{ enum: given.islands }, { type: "object", properties: { level: { type: "string" } }, required: ["level"], additionalProperties: false }] } }
    }
  });
}
