# The tools a hand-written config is checked with: the starter, pointing at the schema, passes both; a field where it does nothing fails both.
{ pkgs, self }:
let
  checks = self.packages.${pkgs.stdenv.hostPlatform.system}.quick-key-check;
  json = pkgs.formats.json { };
  starter = json.generate "starter.json" (
    { "$schema" = "./config.schema.json"; } // pkgs.lib.importJSON "${self}/packages/quick-key/menu.json"
  );
  keyless = json.generate "keyless.json" {
    menu.bar.right = [
      {
        desc = "Tray";
        list = "tray";
        icon = "x";
      }
    ];
  };
in
pkgs.runCommand "quick-key-schema" { nativeBuildInputs = [ checks ]; } ''
  export HOME=$TMPDIR
  quick-key-check-schema ${starter}
  quick-key-check ${starter}
  if quick-key-check-schema ${keyless}; then echo "the schema took a keyless list's icon"; exit 1; fi
  if quick-key-check ${keyless} > problems; then echo "the check took a keyless list's icon"; exit 1; fi
  grep -q "sets icon, which does nothing on a keyless list in a bar" problems
  touch $out
''
