import qs

// Defaults that name GNOME's setting, which GTK and the desktop portal pass on to apps.
PluginSettings {
  // Prints the scheme (`prefer-dark`, `default` or `prefer-light`, quoted or not), then again on every change.
  watch: "gsettings get org.gnome.desktop.interface color-scheme; gsettings monitor org.gnome.desktop.interface color-scheme"
  // Given `prefer-dark` or `default`, sets the scheme: what a click on it in a bar, or `<name> activate`, runs.
  property string set: "gsettings set org.gnome.desktop.interface color-scheme"
}
