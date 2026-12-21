# Each nix block of the recipes and tasks.md over the starter, through the shell's check, so a block passes as pasted.
{
  pkgs,
  self,
  packages,
}:
let
  inherit (pkgs) lib;
  starter = (lib.importJSON "${self}/packages/quick-key/menu.json").menu;
  blocks =
    lib.concatMap
      (
        page: lib.filter lib.isList (builtins.split "```nix\n(([^`]|`[^`])*)```" (builtins.readFile "${self}/docs/src/${page}"))
      )
      [
        "recipes.md"
        "tasks.md"
      ];
  # Stands in for the home-manager config tasks.md's block reads.
  config.programs.quick-key.calendarSync = {
    tasksFile = "tasks.json";
    exec = lib.genAttrs [ "done" "reopen" "add" "sync" ] lib.id;
  };
  # A bare entry joins the entries and one naming the starter sets them; a module (Extend the starter, a timer) is no recipe.
  recipe =
    text:
    let
      s = import (builtins.toFile "recipe.nix" "starter: config: { ${
        if lib.hasPrefix "{" text then "menu.entries = [ ${text} ];" else text
      } }") starter config;
    in
    lib.recursiveUpdate s {
      menu.entries = lib.optionals (!lib.hasInfix "starter" text) starter.entries ++ s.menu.entries or [ ];
      menu.bar.right = starter.bar.right ++ s.menu.bar.right or [ ];
    };
  recipes = map recipe (
    lib.filter (text: !lib.hasSuffix "}:" (lib.head (lib.splitString "\n" text))) (map lib.head blocks)
  );
in
pkgs.runCommand "quick-key-recipes"
  {
    nativeBuildInputs = [
      packages.quick-key-check
    ];
  }
  ''
    ${lib.concatImapStrings (i: settings: ''
      echo "recipe ${toString i}"
      quick-key-check ${(pkgs.formats.json { }).generate "recipe-${toString i}.json" settings}
    '') recipes}
    touch $out
  ''
