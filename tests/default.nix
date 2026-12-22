# Flake checks beyond the builds: what the module writes and rejects, and the shell's logic run headless.
{
  pkgs,
  self,
  home-manager,
}:
let
  packages = self.packages.${pkgs.stdenv.hostPlatform.system};
  # Without the check that throws on a failed assertion, so tests can read config.assertions.
  hmLib = import "${home-manager}/modules/lib/stdlib-extended.nix" pkgs.lib;
  evalHome =
    module:
    (hmLib.evalModules {
      class = "homeManager";
      specialArgs.modulesPath = "${home-manager}/modules";
      modules =
        import "${home-manager}/modules/modules.nix" {
          inherit pkgs;
          lib = hmLib;
        }
        ++ [
          self.homeModules.default
          {
            home = {
              username = "test";
              homeDirectory = "/home/test";
              stateVersion = "25.11";
            };
            programs.quick-key.enable = true;
          }
          module
        ];
    }).config;
in
{
  module-eval = import ./module.nix { inherit pkgs evalHome; };
  comments = import ./comments.nix { inherit pkgs self; };
  docs-budget = import ./docs.nix { inherit pkgs self; };
  lint = import ./lint.nix { inherit pkgs packages; };
  recipes = import ./recipes.nix { inherit pkgs self packages; };
  unit = import ./unit.nix { inherit pkgs packages; };
  calendar-sync = import ./calendar-sync { inherit pkgs packages; };
  calendar-sync-server = import ./calendar-sync-server { inherit pkgs packages; };
}
// import ./qml { inherit pkgs packages; }
