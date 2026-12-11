_: {
  projectRootFile = "flake.nix";
  programs = {
    nixfmt.enable = true;
    nixfmt.width = 120;

    deadnix.enable = true;
    deadnix.no-lambda-pattern-names = true; # Skip NixOS module args (e.g., { pkgs, lib, ... })
    deadnix.priority = 1;
    statix.enable = true;
    statix.priority = 2;
  };

  # No nushell formatter: nufmt (pre-1.0) rewrites valid scripts into broken ones; `pkgs.writers.writeNu` nu-checks at build.
}
