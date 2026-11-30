{ lib, pkgs }:
(pkgs.writers.writeNuBin "quick-key-calendar-sync" {
  makeWrapperArgs = [
    "--prefix"
    "PATH"
    ":"
    (lib.makeBinPath [
      pkgs.nushell # the script re-runs itself under flock
      pkgs.vdirsyncer
      pkgs.khal
      pkgs.todoman
      pkgs.util-linux
      pkgs.coreutils
    ])
    # todoman loads its config as Python: no __pycache__ beside it.
    "--set"
    "PYTHONDONTWRITEBYTECODE"
    "1"
  ];
} ./script.nu).overrideAttrs
  (old: {
    # Where the list starts from: its format, with an example commented out.
    passthru = old.passthru or { } // {
      sample = ./calendars.yaml;
    };
    meta = old.meta // {
      platforms = lib.platforms.linux;
    };
  })
