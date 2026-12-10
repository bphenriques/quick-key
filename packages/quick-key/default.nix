{
  lib,
  stdenvNoCC,
  quickshell,
}:
stdenvNoCC.mkDerivation {
  name = "quick-key";
  src = lib.fileset.toSource {
    root = ./.;
    fileset = lib.fileset.unions [
      ./shell.qml
      ./Config.qml
      ./ThemeFile.qml
      ./Validation.qml
      ./contract.js
      ./check.qml
      ./schema.qml
      ./schema.js
      ./builtins
      ./menu.json
      ./Plugin.qml
      ./PluginSettings.qml
      ./services
      ./ui
      ./widgets
      ./plugins
      ./themes
    ];
  };
  nativeBuildInputs = [ quickshell ];
  # The shell, run headless on a copy, writes config.json's schema from the tables its check reads.
  buildPhase = ''
    runHook preBuild
    export HOME=$TMPDIR XDG_CONFIG_HOME=$TMPDIR XDG_RUNTIME_DIR=$TMPDIR QT_QPA_PLATFORM=offscreen LC_ALL=C.UTF-8
    cp -r . $TMPDIR/shell
    OUT=$PWD/config.schema.json timeout 60 qs -p $TMPDIR/shell/schema.qml
    runHook postBuild
  '';
  doCheck = true;
  checkPhase = "bash -euo pipefail ${./check.sh}";
  installPhase = ''
    mkdir -p $out/share/quick-key
    cp -r . $out/share/quick-key
  '';
  meta.platforms = lib.platforms.linux;
}
