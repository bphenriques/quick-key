pragma Singleton

import QtQuick
import Quickshell
// By name, not as the folder, so tools see Config as the singleton it is.
import qs
import qs.builtins
import qs.ui
import "services/clock.js" as ClockLib
import "ui/colours.js" as Colours
import "services/stateline.js" as Line
import "contract.js" as Contract

// The shell logs it as it starts, and check.qml fails on it (docs/src/configuration.md); the menu's checks are MenuValidation's.
Singleton {
  id: root

  // Checked once each time config.json is read, not in a binding, as the check makes the plugins' settings to read them.
  readonly property var problems: internal.problems

  function validate() {
    if (Config.written === null) return;
    // A check that throws still ends with a verdict: check.qml waits for one, and a build for check.qml.
    try {
      internal.problems = Config.invalid ? [Config.invalid] : check(Config.written);
    } catch (error) {
      internal.problems = ["the check failed on a value of an unexpected kind: " + error];
    }
    for (const problem of internal.problems) console.warn("config.json:", problem);
  }

  Component.onCompleted: validate()

  Connections {
    target: Config

    // Config sets invalid just before written, so this sees both.
    function onWrittenChanged() {
      Qt.callLater(root.validate);
    }
  }

  QtObject {
    id: internal
    property var problems: null
  }

  // Checks after the kinds read a value of another kind as unset.
  function check(json) {
    const kinds = Config.undeclared(json);
    const removed = mistyped(json);
    json = without(json, removed);
    const values = kinds.concat(settingProblems(json, removed), colourProblems(json.theme ?? {}), operatorProblems(json));
    const plugins = Object.keys(json.plugins ?? {});
    return values.concat(pluginProblems(json.plugins ?? {}), glyphProblems(json.glyphs ?? {}), patternProblems(json.music?.titleMatch ?? ""), clockProblems(json.clock?.format ?? ""),
      // Anything else would sit armed on nothing.
      (json.popups?.show ?? []).filter(name => !(name in Statuses.builtin) && !plugins.includes(name)).map(name => "popups.show: '" + name + "' " + MenuValidation.noStatus()),
      MenuValidation.check(json, plugins));
  }

  function settingProblems(json, removed) {
    const found = [];
    for (const [group, kinds] of Object.entries(Config.declaredKinds))
      if (typeof kinds === "object") for (const [name, kind] of Object.entries(kinds))
        if (Config.kind(json[group]?.[name]) === kind) found.push(...Contract.valueProblems(group + "." + name + " is ", json[group][name], Contract.settingRule(group + "." + name, kind)));
    const [low, critical] = [json.battery?.low ?? Config.battery.low, json.battery?.critical ?? Config.battery.critical];
    // A threshold of another kind reads as unset, and its default is no order the config chose.
    const set = !removed.some(path => /^battery(\.low|\.critical)?$/.test(path));
    if (set && critical >= low) found.push("battery.critical is " + critical + ", not below battery.low (" + low + ")");
    return found;
  }

  readonly property string colourForms: "#rgb, #rrggbb or #rrggbbaa"

  // Any other text would draw black (colours.js); its names are Config.colors'.
  function colourProblems(theme) {
    return Object.keys(Config.colors).filter(name => typeof theme[name] === "string" && theme[name] !== "" && !Colours.valid(theme[name]))
      .map(name => "theme." + name + ": '" + theme[name] + "' is no colour (" + colourForms + ")");
  }

  // Any text setting may be a command; a plugin's are checked with its settings.
  function operatorProblems(json) {
    const found = [];
    for (const [group, kinds] of Object.entries(Config.declaredKinds))
      if (typeof kinds === "object") for (const name of Object.keys(kinds)) found.push(...Contract.endsInOperator(group + "." + name, json[group]?.[name]));
    return found;
  }

  // A group given a value included.
  function mistyped(json, kinds = Config.declaredKinds, path = "") {
    return Object.keys(json).filter(key => key in kinds).reduce((paths, key) => {
      const [value, declared] = [json[key], kinds[key]];
      if (typeof declared === "object") return paths.concat(Config.kind(value) === "map" ? mistyped(value, declared, path + key + ".") : [path + key]);
      return paths.concat(declared !== "object" && Config.kind(value) !== declared ? [path + key] : []);
    }, []);
  }

  function without(json, paths) {
    const copy = JSON.parse(JSON.stringify(json));
    for (const path of paths) {
      const parent = path.includes(".") ? at(copy, path.slice(0, path.lastIndexOf("."))) : copy;
      if (Config.kind(parent) === "map") delete parent[path.slice(path.lastIndexOf(".") + 1)];
    }
    return copy;
  }

  function at(json, path) {
    return path.split(".").reduce((value, key) => value?.[key], json);
  }

  function patternProblems(titleMatch) {
    try {
      new RegExp(titleMatch);
      return [];
    } catch (error) {
      return ["music.titleMatch: '" + titleMatch + "' is no regular expression: " + error.message];
    }
  }

  // A code the clock does not take would draw as written; %S would need a tick a second.
  function clockProblems(format) {
    const waybar = format.match(/^\{:(.*)\}$/);
    if (waybar) return ["clock.format: '" + format + "' is written as Waybar's: write " + waybar[1]];
    const untaken = ClockLib.untaken(format);
    return untaken.length ? ["clock.format takes " + untaken.join(", ") + ", which the clock does not: it takes "
      + ClockLib.taken.split("").map(code => "%" + code).join(" ") + ", and %-d for a day unpadded"] : [];
  }

  // Of the same kind as its default: a glyph, a list, or a map (audioDevices); objectName is what Glyphs inherits as a QObject.
  function glyphProblems(glyphs) {
    const kind = name => typeof Glyphs[name] === "string" ? "glyph" : Array.isArray(Glyphs[name]) ? "list of glyphs" : "map of glyphs";
    return Object.keys(glyphs).map(name => !(name in Glyphs) || name === "objectName" || typeof Glyphs[name] === "function" ? "glyphs." + name + " is not a glyph"
      : Config.kind(glyphs[name]) !== Config.kind(Glyphs[name]) ? "glyphs." + name + " takes a " + kind(name) : "").filter(problem => problem);
  }

  function pluginProblems(plugins) {
    // The names the shell takes itself: Menu's IPC target, the inputs' kept drafts, a bar's spacer.
    const builtin = [Statuses, Lists, States].reduce((names, table) => names.concat(Object.keys(table.builtin)), ["menu", "drafts", "spacer"]);
    const found = [];
    for (const [name, plugin] of Object.entries(plugins)) {
      const at = "plugins." + name;
      if (Config.kind(plugin) !== "map") {
        found.push(at + " takes a map of settings");
        continue;
      }
      if (plugin.type != null && typeof plugin.type !== "string") {
        found.push(at + ".type takes a plugin's name or path");
        continue;
      }
      if (builtin.includes(name)) found.push(at + " takes a built-in name");
      if (["watch", "read", "file"].filter(source => plugin[source] != null).length > 1) found.push(at + " sets more than one of watch, read and file");
      // As Plugin.compose reads them: a look by value, an item matched by its id as the source's value, a string.
      if (Config.kind(plugin.show) === "map")
        found.push(...Object.keys(plugin.show).filter(value => Config.kind(plugin.show[value]) !== "map").map(value => at + ".show." + value + " takes a map: icon, text, detail, active, class"));
      const items = Config.kind(plugin.items) === "list" ? Array.from(plugin.items) : [];
      items.forEach((item, i) => {
        if (Config.kind(item) !== "map" || typeof item.id !== "string") found.push(at + ".items[" + i + "] takes a map with a string id");
      });
      // `show` is open to a plugin's own fields, so only its class is checked: any other draws as normal.
      const looks = Config.kind(plugin.show) === "map" ? Object.keys(plugin.show).map(value => [".show." + value, plugin.show[value]]) : [];
      for (const [where, look] of looks.concat(items.map((item, i) => [".items[" + i + "]", item]))) {
        if (Config.kind(look) !== "map") continue;
        for (const word of [].concat(look.class ?? []).filter(word => word !== "")) found.push(...Contract.valueProblems(at + where + ".class is ", word, { choices: Line.classes }));
      }
      let settings = null;
      for (const url of Config.pluginUrls(name, plugin)) {
        const component = Qt.createComponent(Config.pluginSettingsUrl(url));
        if (component.status === Component.Ready) {
          settings = component;
          break;
        }
      }
      // The module copies a user's plugins beside the config it checks, so one not found is one the shell will not find either.
      if (!settings) {
        found.push(at + " names type '" + (plugin.type ?? name) + "', which is neither shipped nor in " + Config.configDir + "/plugins"
          + (plugin.type == null ? "; for a command plugin, set type = \"command\"" : ""));
        continue;
      }
      // Kinds from defaults, then problems() from an object made with the values given: one written after being read would loop this binding.
      const defaults = settings.createObject(null);
      // Settings that fail to instantiate name themselves; they do not hang the check.
      if (!defaults) {
        found.push(at + " Settings.qml does not instantiate");
        continue;
      }
      const given = Config.pluginSettings(defaults, plugin);
      found.push(...given.unknown.map(key => at + "." + key + " is not a setting"));
      found.push(...given.mistyped.map(problem => at + "." + problem));
      for (const key of Object.keys(given.values)) found.push(...Contract.endsInOperator(at + "." + key, plugin[key]));
      defaults.destroy();
      // So every problem shows at once, not one build at a time.
      const object = settings.createObject(null, given.values);
      for (const [key, range] of Object.entries(object.ranges ?? {})) found.push(...Contract.valueProblems(at + "." + key + " is ", object[key], { range }));
      for (const [key, choices] of Object.entries(object.choices ?? {})) found.push(...Contract.valueProblems(at + "." + key + " is ", object[key], { choices }));
      found.push(...object.problems().map(problem => at + " " + problem));
      object.destroy();
    }
    return found;
  }
}
