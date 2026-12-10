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
  wl-clipboard,
  imagemagick,
  xdg-utils,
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
    # Ask's default image and view commands, as the module adds them.
    wl-clipboard
    imagemagick
    xdg-utils
  ];
  runtimeEnv = {
    PREVIEW_NIRI_CONFIG = ./niri.kdl;
    PREVIEW_CLOCK = "${clock}/lib/clock.so";
  };
  text = builtins.readFile ./script.sh;
  meta.platforms = lib.platforms.linux;
}
