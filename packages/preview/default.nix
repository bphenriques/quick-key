{
  lib,
  writeShellApplication,
  runCommandCC,
  coreutils,
  niri,
  quickshell,
  wtype,
  wlrctl,
  grim,
  jq,
}:
let
  clock = runCommandCC "quick-key-preview-clock" { } ''
    mkdir -p $out/lib
    $CC -shared -fPIC -O2 -Wall -Werror -o $out/lib/clock.so ${./clock.c}
  '';
in
writeShellApplication {
  name = "quick-key-preview";
  runtimeInputs = [
    coreutils
    niri
    quickshell
    wtype
    wlrctl
    grim
    jq
  ];
  runtimeEnv = {
    PREVIEW_NIRI_CONFIG = ./niri.kdl;
    PREVIEW_CLOCK = "${clock}/lib/clock.so";
  };
  text = builtins.readFile ./script.sh;
  passthru = { inherit clock; };
  meta.platforms = lib.platforms.linux;
}
