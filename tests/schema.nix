# The tools a hand-written config is checked with: the starter, pointing at the schema, passes both; a field where it does nothing fails both.
{ pkgs, self }:
let
  system = pkgs.stdenv.hostPlatform.system;
  schema = self.packages.${system}.docs.schema;
  json = pkgs.formats.json { };
  starter = json.generate "starter.json" (
    {
      "$schema" = "https://bphenriques.github.io/quick-key/config.schema.json";
    }
    // pkgs.lib.importJSON "${self}/packages/quick-key/menu.json"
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
pkgs.runCommand "quick-key-schema"
  {
    nativeBuildInputs = [
      self.packages.${system}.quick-key-check
      pkgs.check-jsonschema
    ];
  }
  ''
    export HOME=$TMPDIR
    check-jsonschema --schemafile ${schema} ${starter}
    quick-key-check ${starter}
    if check-jsonschema --schemafile ${schema} ${keyless}; then echo "the schema took a keyless list's icon"; exit 1; fi
    if quick-key-check ${keyless} > problems; then echo "the check took a keyless list's icon"; exit 1; fi
    grep -q "sets icon, which does nothing on a keyless list in a bar" problems
    touch $out
  ''
