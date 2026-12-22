# calendar-sync against a CalDAV server: each case in cases/ (its README.md) on a radicale served on loopback.
{ pkgs, packages }:
let
  server = {
    PORT = "5499";
    USERNAME = "quick-key";
    PASSWORD = "quick-key-test-pass";
  };
  radicale = pkgs.writeShellApplication {
    name = "quick-key-radicale";
    runtimeInputs = [ pkgs.radicale ];
    runtimeEnv = server;
    text = builtins.readFile ./radicale.sh;
  };
  cases = pkgs.writeShellApplication {
    name = "quick-key-server-cases";
    runtimeInputs = [
      packages.quick-key-calendar-sync
      radicale
      pkgs.curl
      pkgs.jq
      pkgs.gawk
      pkgs.gnused
      pkgs.gnugrep
      pkgs.diffutils
      pkgs.coreutils
    ];
    runtimeEnv = server;
    text = builtins.readFile ./run.sh;
  };
in
pkgs.runCommand "quick-key-calendar-sync-server"
  {
    nativeBuildInputs = [ cases ];
    TZDIR = "${pkgs.tzdata}/share/zoneinfo";
  }
  ''
    export HOME=$TMPDIR TZ=Europe/Lisbon
    quick-key-server-cases ${./cases}
    touch $out
  ''
