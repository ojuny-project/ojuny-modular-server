{
  description = "Integration fixture module repository without a repository registration";

  inputs = {
    flake-parts.url = "github:hercules-ci/flake-parts";
    ojuny-server-modules.url = "github:ojuny-project/ojuny-server-modules";
  };

  outputs =
    inputs@{ self, flake-parts, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } (
      { lib, ... }:
      {
        flake.lib = import ./lib/factories.nix { inherit lib; };
      }
    );
}
