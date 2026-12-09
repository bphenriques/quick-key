pragma Singleton

import QtQuick
import Quickshell
import qs.services
import qs.ui
import "../services/stateline.js" as Line

// Built-in lists by name; no prototype, as in Statuses.qml.
Singleton {
  id: root

  // Wi-Fi scans while an island of the surface on top lists its networks, so those coming into range show.
  readonly property bool scanning: Array.from(Panels.top?.lists ?? []).includes("wifi")
  onScanningChanged: Network.scan(scanning)

  // Each: items() as { id, desc, select, closes, detail, meter, adjust(up) for the wheel, ... }, the icon a pin shows while absent, why it is empty, extra keys.
  readonly property var builtin: Object.assign(Object.create(null), {
    // The tray's apps but those its entry hides; a digit activates one, with Alt its own menu.
    tray: {
      icon: Glyphs.tray,
      empty: () => Words.emptyTray,
      legend: [{ key: "Alt+digit", what: Words.menu }],
      items: hide => Tray.shown(hide).map(app => ({ id: app.id, desc: app.title || app.id, image: app.icon, app, closes: true, select: () => app.activate() }))
    },
    // The known Wi-Fi networks in range, the connected one lit; a digit connects or disconnects one.
    wifi: {
      icon: Glyphs.wifi,
      empty: () => Network.wifiEnabled ? Words.emptyNetworks : Words.wifiOff,
      items: () => Network.known.map(network => ({
        id: network.name, desc: network.name, icon: Glyphs.wifi, active: network.connected, busy: network.stateChanging, select: () => root.toggle(network)
      }))
    },
    // The paired devices, the connected ones lit with their battery; a digit connects or disconnects one.
    bluetooth: {
      icon: Glyphs.bluetooth,
      empty: () => !Bluez.present ? Words.emptyNoAdapter : Bluez.enabled ? Words.emptyNoPaired : Words.emptyBluetoothOff,
      items: () => !Bluez.enabled ? [] : Bluez.paired.map(device => ({
        id: device.address,
        desc: device.name,
        icon: Glyphs.bluetooth,
        active: device.connected,
        busy: Bluez.changing(device),
        detail: device.connected && device.batteryAvailable ? Math.round(device.battery * 100) + "%" : "",
        select: () => root.toggle(device)
      })).sort((a, b) => a.desc.localeCompare(b.desc))
    },
    // The power profiles its daemon offers, the one in use lit; a digit switches to one.
    powerProfiles: {
      icon: Glyphs.powerProfiles.balanced,
      empty: () => Words.noPowerProfiles,
      items: () => Actions.builtin.powerProfile.choices().map(choice => Object.assign({ select: () => Power.setProfile(choice.id) }, choice))
    },
    // The audio outputs, the default lit, each with its volume; a digit makes one the default, the wheel sets its volume.
    sinks: {
      icon: Glyphs.audioDevice("external"),
      empty: () => Words.emptyOutputs,
      items: () => root.audio(Audio.sinks, Audio.sink?.name)
    },
    // The audio inputs, as sinks lists the outputs.
    sources: {
      icon: Glyphs.microphone,
      empty: () => Words.emptyInputs,
      items: () => root.audio(Audio.sources, Audio.source?.name)
    },
    // The calendars the events file lists, each with its colour; a digit shows or hides its events everywhere, reminders included.
    calendars: {
      icon: Glyphs.calendar,
      empty: () => Words.emptyCalendars,
      items: () => Calendar.calendars.map(calendar => ({
        id: calendar.name, desc: calendar.name, icon: Glyphs.checkboxOf(!calendar.hidden), dot: calendar.color, select: () => Calendar.toggle(calendar.name)
      }))
    },
    // What apps play: a digit picks the one the stream actions change.
    streams: {
      icon: Glyphs.volume,
      empty: () => Words.emptyStreams,
      items: () => Audio.streams.map(node => root.stream(node, Audio.stream))
    }
  })

  // A plugin's item's fields that take a default, each when it sets none (docs/src/plugins.md).
  readonly property var itemDefaults: ({ icon: "", detail: "", active: false, enabled: true, done: false, hidden: false, busy: false, swatch: "", dot: "", verb: "", closes: false })

  // `id` is what pins match, `select` what its digit runs, `actions` its own menu; `hide`, the ids its entry leaves out (the tray's).
  function items(list, hide) {
    if (!list) return [];
    if (builtin[list]) return builtin[list].items(Array.from(hide ?? []));
    const plugin = Plugins.get(list);
    return Array.from(plugin?.items ?? []).map(item => Object.assign(fields(item), {
      select: () => plugin.select(item.id),
      actions: Array.from(item.actions ?? []).map(action => ({
        key: action.key, desc: action.desc ?? action.key, icon: action.icon ?? "", closes: action.closes ?? false, select: () => plugin.run(item.id, action.key)
      }))
    }));
  }

  // A plugin's item, or an action's choice, with what it shows, each field it leaves unset at its default.
  function fields(item) {
    return Object.keys(itemDefaults).reduce((found, key) => Object.assign(found, { [key]: item[key] ?? itemDefaults[key] }), {
      id: item.id, desc: item.desc ?? item.id, meter: item.meter, glyphs: Array.from(item.glyphs ?? []), tone: Line.tone(item)
    });
  }

  // A list's own reason, else the one word every list without one shares, so no empty level draws blank.
  function empty(list) {
    return (builtin[list] ? builtin[list].empty() : Plugins.get(list)?.empty) || Words.emptyList;
  }

  // The wheel over a device changes its own volume.
  function audio(devices, current) {
    return devices.map(device => {
      return {
        id: device.name,
        desc: device.label,
        icon: Glyphs.audioDevice(device.type),
        active: device.name === current,
        detail: Audio.level(device.node),
        meter: Audio.meter(device.node),
        adjust: up => Audio.adjust(device.node, up),
        select: () => Audio.select(device)
      };
    });
  }

  // Its own, else its app's desktop entry's, found by its binary.
  function appIcon(properties) {
    // Read so a list over it follows the entries, which load after the first lookup.
    const loaded = DesktopEntries.applications.values.length > 0;
    return properties["application.icon-name"] ?? (loaded ? DesktopEntries.heuristicLookup(properties["application.process.binary"] ?? "")?.icon : null) ?? "";
  }

  // By its name and icon (else the volume's glyph), as a device is.
  function stream(node, picked) {
    return {
      id: String(node.id),
      desc: node.properties["application.name"],
      image: Quickshell.iconPath(appIcon(node.properties), true),
      icon: Glyphs.volume,
      active: node === picked,
      detail: Audio.level(node),
      meter: Audio.meter(node),
      adjust: up => Audio.adjust(node, up),
      select: () => Audio.pick(node)
    };
  }

  // Connects a device or network, or disconnects it when connected.
  function toggle(target) {
    if (target.connected) target.disconnect();
    else target.connect();
  }
}
