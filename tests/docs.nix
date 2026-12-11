# AGENTS.md's docs rule: a guide chapter keeps its word budget; an edge rule goes to Menu in detail, a test-owned one nowhere.
{ pkgs, self }:
let
  budgets = {
    "menu.md" = 2600;
    "menu-detail.md" = 2800;
    "plugins.md" = 2450;
    "tasks.md" = 1450;
    "calendar.md" = 1200;
    "configuration.md" = 1250;
    "getting-started.md" = 750;
  };
in
pkgs.runCommand "quick-key-docs-budget" { } ''
  cd ${self}/docs/src
  status=0
  ${pkgs.lib.concatStrings (
    pkgs.lib.mapAttrsToList (file: budget: ''
      words=$(wc -w < ${file})
      if [ "$words" -gt ${toString budget} ]; then
        echo "docs/src/${file}: $words words, over its budget of ${toString budget}: cut, or move an edge rule to menu-detail.md"
        status=1
      fi
    '') budgets
  )}
  if [ $status -ne 0 ]; then exit 1; fi
  touch $out
''
