{
  lib,
  stdenvNoCC,
  shellcheck,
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
      ./MenuValidation.qml
      ./contract.js
      ./check.qml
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
  nativeCheckInputs = [ shellcheck ];
  doCheck = true;
  checkPhase = "bash -euo pipefail ${./check.sh}";
  installPhase = ''
    mkdir -p $out/share/quick-key
    cp -r . $out/share/quick-key
  '';
  meta.platforms = lib.platforms.linux;
}
