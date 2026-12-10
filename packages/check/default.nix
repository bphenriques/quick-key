# A config.json checked off the session by the shell's own check (docs/src/configuration.md).
{
  lib,
  writeShellApplication,
  quickshell,
  quick-key,
}:
writeShellApplication {
  name = "quick-key-check";
  runtimeInputs = [ quickshell ];
  text = ''
    config=''${1:?usage: quick-key-check path/to/config.json}
    dir=$(mktemp -d)
    trap 'rm -rf "$dir"' EXIT
    mkdir -p "$dir/quick-key"
    cp "$config" "$dir/quick-key/config.json"
    # Its plugins and themes beside it, where the shell would find them.
    for sub in plugins themes; do
      if [ -d "$(dirname "$config")/$sub" ]; then cp -rL "$(dirname "$config")/$sub" "$dir/quick-key/"; fi
    done
    status=0
    HOME=$dir XDG_CONFIG_HOME=$dir XDG_STATE_HOME=$dir XDG_RUNTIME_DIR=$dir QT_QPA_PLATFORM=offscreen NO_COLOR=1 LC_ALL=C.UTF-8 \
      timeout 60 qs -p ${quick-key}/share/quick-key/check.qml > "$dir/log" 2>&1 || status=$?
    sed -n 's/.*WARN qml: config\.json: //p' "$dir/log"
    if [ "$status" -ne 0 ] && ! grep -q 'WARN qml: config\.json: ' "$dir/log"; then cat "$dir/log" >&2; fi
    exit "$status"
  '';
  meta.platforms = lib.platforms.linux;
}
