# The shell's logic in a real Quickshell, headless, a check per folder: its shell.qml replaces the shipped one and runs its cases through Suite.qml.
# A TypeError, ReferenceError, use before declaration or binding loop fails it, as does a view not created for any reason but its window, which needs a session.
# A folder with a Fixture.qml holds several suites instead, each a check of its own on the folder's config and its Fixture.qml.
{ pkgs, packages }:
let
  inherit (pkgs) lib;
  # This suite runs on a session bus of its own: music played by mpv over MPRIS.
  bus = name: name == "music";
  # This suite's clock starts at noon on 12 November 2026, as the preview's does given PREVIEW_TIME, so its cases dated from now stay on one day.
  pinned = name: name == "calendar";
  # The menu suites' list of ten thousand items.
  python = folder: folder == "menu";
  fixture = folder: builtins.pathExists (./. + "/${folder}/Fixture.qml");
  # The folder is the shell's config, state and data at once, so its files are found by name.
  run =
    name: folder: suite:
    pkgs.runCommand "quick-key-qml-${name}"
      {
        nativeBuildInputs = [
          pkgs.quickshell
          packages.quick-key-send
        ]
        ++ lib.optionals (python folder) [ pkgs.python3 ]
        ++ lib.optionals (bus name) [
          pkgs.dbus
          (pkgs.mpv.override { scripts = [ pkgs.mpvScripts.mpris ]; })
        ];
      }
      ''
        export HOME=$TMPDIR XDG_RUNTIME_DIR=$TMPDIR/run XDG_CONFIG_HOME=$TMPDIR/home XDG_STATE_HOME=$TMPDIR/home XDG_DATA_HOME=$TMPDIR/home/quick-key
        export QT_QPA_PLATFORM=offscreen NO_COLOR=1 LC_ALL=C.UTF-8
        mkdir -p $XDG_RUNTIME_DIR $TMPDIR/home
        cp -r ${./. + "/${folder}"} $TMPDIR/home/quick-key
        chmod u+w $TMPDIR/home/quick-key
        cp -r ${packages.quick-key}/share/quick-key shell
        chmod -R u+w shell
        cp ${./Suite.qml} shell/Suite.qml
        ${lib.optionalString (fixture folder) "cp ${./. + "/${folder}/Fixture.qml"} shell/Fixture.qml"}
        cp ${./. + "/${folder}/${suite}.qml"} shell/shell.qml
        ${lib.optionalString (pinned name) ''
          export LD_PRELOAD=${packages.quick-key-preview.clock}/lib/clock.so
          export PREVIEW_EPOCH=$(date -d "2026-11-12 12:00" +%s)
        ''}
        ${lib.optionalString (bus name) "dbus-run-session --config-file=${pkgs.dbus}/share/dbus-1/session.conf -- "}timeout 60 qs -p shell 2>&1 | tee log
        # Every case declared reported once, so a case skipped or a suite cut short fails.
        declared=$(sed -n 's/.*# done \([0-9]*\)$/\1/p' log)
        reported=$(grep -cE ' (not )?ok [0-9]+ - ' log || true)
        [ -n "$declared" ] && [ "$declared" -gt 0 ] && [ "$reported" = "$declared" ] || { echo "$reported of ''${declared:-?} cases reported"; exit 1; }
        if grep -qE 'not ok|TypeError|ReferenceError|usedbeforedeclared|Binding loop' log || grep 'not created' log | grep -vq 'unavailable$'; then exit 1; fi
        touch $out
      '';
  suites =
    folder:
    if fixture folder then
      map (lib.removeSuffix ".qml") (
        lib.filter (file: lib.hasSuffix ".qml" file && file != "Fixture.qml") (
          lib.attrNames (builtins.readDir (./. + "/${folder}"))
        )
      )
    else
      [ "shell" ];
  checks =
    folder:
    map (
      suite:
      let
        name = if fixture folder then "${folder}-${suite}" else folder;
      in
      lib.nameValuePair "qml-${name}" (run name folder suite)
    ) (suites folder);
in
lib.listToAttrs (
  lib.concatMap checks (lib.attrNames (lib.filterAttrs (_: type: type == "directory") (builtins.readDir ./.)))
)
