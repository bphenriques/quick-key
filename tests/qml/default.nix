# The shell's logic in a real Quickshell, headless, a check per folder: its shell.qml replaces the shipped one and runs its cases through Suite.qml.
# A TypeError, ReferenceError or use before declaration fails it too, as does a view not created for any reason but its window, which needs a session.
# The menu's folder holds several suites instead, each a check of its own on the folder's config and its Fixture.qml.
{ pkgs, self }:
let
  # This suite runs on a session bus of its own: music played by mpv over MPRIS.
  bus = name: name == "music";
  # The folder is the shell's config, state and data at once, so its files are found by name.
  run =
    name: folder: suite:
    pkgs.runCommand "quick-key-qml-${name}"
      {
        nativeBuildInputs = [
          pkgs.quickshell
          self.packages.${pkgs.stdenv.hostPlatform.system}.quick-key-send
          # The stand-in ACP agent, in every suite's config.
          (pkgs.python3.withPackages (ps: [ ps.agent-client-protocol ]))
        ]
        ++ pkgs.lib.optionals (name == "ask") [
          # Ask's default image command, its clipboard an image in $XDG_RUNTIME_DIR/clip while the suite puts one there.
          pkgs.imagemagick
          (pkgs.writeShellScriptBin "wl-paste" ''
            if [ "$1" = --list-types ]; then [ -e "$XDG_RUNTIME_DIR/clip" ] && echo image/png || echo text/plain; else cat "$XDG_RUNTIME_DIR/clip"; fi
          '')
        ]
        ++ pkgs.lib.optionals (bus name) [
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
        cp ${./agent.py} $TMPDIR/home/quick-key/agent.py
        cp -r ${self.packages.${pkgs.stdenv.hostPlatform.system}.quick-key}/share/quick-key shell
        chmod -R u+w shell
        cp ${./Suite.qml} shell/Suite.qml
        ${pkgs.lib.optionalString (folder == "menu") "cp ${./menu/Fixture.qml} shell/Fixture.qml"}
        cp ${./. + "/${folder}/${suite}.qml"} shell/shell.qml
        ${pkgs.lib.optionalString (bus name) "dbus-run-session --config-file=${pkgs.dbus}/share/dbus-1/session.conf -- "}timeout 60 qs -p shell 2>&1 | tee log
        grep -q '# done' log
        if grep -qE 'not ok|TypeError|ReferenceError|usedbeforedeclared' log || grep 'not created' log | grep -vq 'unavailable$'; then exit 1; fi
        touch $out
      '';
in
pkgs.lib.genAttrs' [
  "plugins"
  "calendar"
  "ask"
  "markup"
  "check"
  "load"
  "music"
] (name: pkgs.lib.nameValuePair "qml-${name}" (run name name "shell"))
// pkgs.lib.genAttrs' [
  "keys"
  "bar"
  "input"
  "layout"
  "rest"
] (suite: pkgs.lib.nameValuePair "qml-menu-${suite}" (run "menu-${suite}" "menu" suite))
