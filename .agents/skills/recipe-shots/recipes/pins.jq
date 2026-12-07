# docs/src/recipes.md#keep-a-device-on-its-digit, on the starter's Audio output; the preview has no PipeWire, so both pins show absent.
.menu.entries += [{
  key: "a", desc: "Audio output", status: "sink", list: "sinks", width: 720, columns: 1,
  pins: [{ match: "alsa_output.pci-*", label: "Speakers" }, { match: "bluez_output.*", label: "Headphones" }],
  submenu: [{ key: ["Left", "Right"], desc: "Volume", action: "sinkVolume" }, { key: "m", desc: "Mute", action: "sinkMute" }]
}]
