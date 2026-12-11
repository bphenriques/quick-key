pragma Singleton

import QtQuick
import Quickshell
import qs.services
import qs.ui

// Built-in actions by name, run in place of an entry's `cmd`; no prototype, as in Statuses.qml.
Singleton {
  // Each: run(second, list, menu, by), told whether a pair's second key was pressed, given its level's list and the menu; detail(list), a value beside it;
  // available(list); icon(), showing its state where it has one; the state lighting it; pair; fine, a pair whose run takes `by`, the percent its Ctrl
  // form steps (1), else its setting's step.
  // In place of run: choices() and choose(id), as a plugin action's, multiple, so each toggles, and cycle, so a press steps to the next rather than opening them.
  readonly property var builtin: Object.assign(Object.create(null), {
    // Turns the default output down, then up, by audio.step, or 1 with Ctrl on its keys.
    sinkVolume: { pair: true, fine: true, icon: () => Glyphs.volume, available: () => Audio.sink !== null, run: (up, list, menu, by) => Audio.adjust(Audio.sink, up, by) },
    // Mutes or unmutes the default output.
    sinkMute: { icon: () => Glyphs.volumeOff, state: "sinkMuted", available: () => Audio.sink !== null, run: () => Audio.toggleMute(Audio.sink) },
    // Turns the microphone down, then up, by audio.step, or 1 with Ctrl on its keys.
    sourceVolume: { pair: true, fine: true, icon: () => Glyphs.microphone, available: () => Audio.source !== null, run: (up, list, menu, by) => Audio.adjust(Audio.source, up, by) },
    // Dims, then brightens, the backlight by brightness.step, or 1 with Ctrl on its keys.
    brightness: { pair: true, fine: true, icon: () => Glyphs.brightnessLevels[1], available: () => Brightness.lit, run: (up, list, menu, by) => Brightness.adjust(up, by) },
    // Mutes or unmutes the microphone.
    sourceMute: { icon: () => Glyphs.microphoneOff, state: "sourceMuted", available: () => Audio.source !== null, run: () => Audio.toggleMute(Audio.source) },
    // Turns the app picked on the streams list down, then up, by audio.step, or 1 with Ctrl on its keys.
    streamVolume: { pair: true, fine: true, icon: () => Glyphs.volume, available: () => Audio.stream !== null, run: (up, list, menu, by) => Audio.adjust(Audio.stream, up, by) },
    // Mutes or unmutes the app picked on the streams list.
    streamMute: { icon: () => Glyphs.volumeOff, state: "streamMuted", available: () => Audio.stream !== null, run: () => Audio.toggleMute(Audio.stream) },
    // Turns Wi-Fi on or off; dims while a hardware switch blocks the radio.
    wifi: { icon: () => Network.wifiEnabled ? Glyphs.wifi : Glyphs.disconnected, state: "wifi", available: () => Network.wifiPresent && !Network.wifiBlocked, run: () => Network.toggleWifi() },
    // Turns Bluetooth on or off.
    bluetooth: { icon: () => Bluez.enabled ? Glyphs.bluetooth : Glyphs.bluetoothOff, state: "bluetooth", available: () => Bluez.present, run: () => Bluez.toggle() },
    // Plays or pauses the player the music status shows.
    playPause: { icon: () => Glyphs.playPause, available: () => Music.canPlay, run: () => Music.togglePlaying() },
    // The previous track, then the next.
    track: { pair: true, icon: () => Glyphs.track, available: () => Music.canSkip, run: forward => Music.skip(forward) },
    // Turns the player's repeat on or off.
    repeat: { icon: () => Glyphs.repeat, state: "repeat", available: () => Music.canRepeat, run: () => Music.toggleRepeat() },
    // Turns the player's shuffle on or off.
    shuffle: { icon: () => Glyphs.shuffle, state: "shuffle", available: () => Music.canShuffle, run: () => Music.toggleShuffle() },
    // Keeps the screen awake, or lets it sleep again.
    keepAwake: { icon: () => Glyphs.keepAwake, state: "keepAwake", available: () => true, run: () => KeepAwake.toggle() },
    // Steps to the next power profile, the one in use beside it; with cycle false, opens them as choices.
    powerProfile: {
      icon: () => Glyphs.powerProfiles[Power.profile] ?? Glyphs.powerProfiles.balanced,
      detail: () => Power.profile ? Words.powerProfiles[Power.profile].toLowerCase() : "",
      available: () => Power.profilesPresent,
      cycle: true,
      choices: () => Power.profiles.map(name => ({ id: name, desc: Words.powerProfiles[name], icon: Glyphs.powerProfiles[name], active: name === Power.profile })),
      choose: name => Power.setProfile(name)
    },
    // Shows or hides each calendar the events file names, with its colour, everywhere, reminders included; beside it how many show while some are hidden.
    calendars: {
      icon: () => Glyphs.calendar,
      detail: () => Words.shownOf(Calendar.calendars.filter(calendar => !calendar.hidden).length, Calendar.calendars.length),
      available: () => true,
      multiple: true,
      choices: () => Calendar.calendars.map(calendar => ({ id: calendar.name, desc: calendar.name, dot: calendar.color, active: !calendar.hidden })),
      choose: name => Calendar.toggle(name)
    },
    // Switches to the next keyboard layout, with cycle false opening them as choices; with one, it dims.
    keyboardLayout: {
      icon: () => KeyboardLayout.names.length > 1 ? Glyphs.keyboard : "",
      available: () => KeyboardLayout.names.length > 1,
      cycle: true,
      choices: () => KeyboardLayout.names.map((name, i) => ({ id: name, desc: name, active: i === KeyboardLayout.index })),
      choose: name => KeyboardLayout.set(name)
    }
  })
}
