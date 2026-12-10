# The mdBook in docs/, its reference (the settings and names the shell declares, then the module's options) generated over its placeholder.
{ pkgs, self }:
let
  inherit (pkgs) lib;
  repo = "https://github.com/bphenriques/quick-key";
  shell = self.packages.${pkgs.stdenv.hostPlatform.system}.quick-key;

  # Only the options are read, so the module's home-manager config targets can stay undeclared.
  eval = lib.evalModules {
    modules = [
      self.homeModules.default
      { _module.check = false; }
    ];
    specialArgs = { inherit pkgs; };
  };

  optionsDoc = pkgs.nixosOptionsDoc {
    options = eval.options.programs.quick-key;
    warningsAreErrors = false;
    transformOptions =
      opt:
      opt
      // {
        declarations = map (
          decl:
          let
            rel = lib.removePrefix "${toString self}/" (toString decl);
          in
          {
            name = rel;
            url = "${repo}/blob/main/${rel}";
          }
        ) opt.declarations;
      };
  };

  # config.json's JSON Schema, from the tables the check reads, published beside the book; the tests check configs against it.
  schema = pkgs.runCommand "quick-key-config.schema.json" { nativeBuildInputs = [ pkgs.quickshell ]; } ''
    export HOME=$TMPDIR XDG_CONFIG_HOME=$TMPDIR XDG_RUNTIME_DIR=$TMPDIR QT_QPA_PLATFORM=offscreen LC_ALL=C.UTF-8
    cp -r --no-preserve=mode ${shell}/share/quick-key shell
    cp ${./docs/schema.qml} shell/schema.qml
    cp ${./docs/schema.js} shell/schema.js
    OUT=$PWD/schema.json timeout 60 qs -p shell/schema.qml
    mv schema.json $out
  '';
in
pkgs.runCommand "quick-key-docs"
  {
    nativeBuildInputs = [
      pkgs.mdbook
      pkgs.quickshell
    ];
    passthru = { inherit schema; };
  }
  ''
    cp -r --no-preserve=mode ${./docs} book
    # The shell, run headless, writes what it declares; the XDG folders stay unexpanded, so a default under them reads as written.
    export HOME=$TMPDIR XDG_RUNTIME_DIR=$TMPDIR/run XDG_CONFIG_HOME='$XDG_CONFIG_HOME' XDG_STATE_HOME='$XDG_STATE_HOME' QT_QPA_PLATFORM=offscreen LC_ALL=C.UTF-8
    mkdir -p $XDG_RUNTIME_DIR
    cp -r --no-preserve=mode ${shell}/share/quick-key shell
    cp ${./docs/reference.qml} shell/reference.qml
    # The files declaring IPC targets, the menu first.
    IPC=$(cd shell && grep -rlE --include="*.qml" "^\s*IpcHandler \{$" . | sed "s|^\./||" | sort -r) \
      OUT=$PWD/book/src/options.md SOURCE=${repo}/blob/main/packages/quick-key/ timeout 60 qs -p shell/reference.qml
    {
      echo "## Module options"; echo
      cat ${optionsDoc.optionsCommonMark}
    } >> book/src/options.md
    mdbook build book -d $out
    cp ${schema} $out/config.schema.json
  ''
