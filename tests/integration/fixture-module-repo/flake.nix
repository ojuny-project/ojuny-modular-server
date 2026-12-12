{
  description = "Integration fixture module repository for ojuny-modular-server";

  inputs = {
    flake-parts.url = "github:hercules-ci/flake-parts";
    ojuny-server-modules.url = "github:ojuny-project/ojuny-server-modules";
  };

  outputs =
    inputs@{ self, flake-parts, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } (
      { lib, ... }:
      let
        moduleIds = [
          "fixture-api"
          "fixture-proxy"
          "fixture-suite"
          "fixture-web"
        ];

        readMetadata = id: builtins.fromJSON (builtins.readFile (./modules + "/${id}/metadata.json"));

        modules = builtins.listToAttrs (
          map (
            id:
            let
              metadata = readMetadata id;
            in
            {
              name = id;
              value = metadata // (if metadata.kind == "meta" then { } else { page = ./modules + "/${id}/page.nix"; });
            }
          ) moduleIds
        );
      in
      {
        flake.serverModules.repository.fixture = inputs.ojuny-server-modules.lib.mkRepository {
          name = "fixture";
          url = "path:./fixture-module-repo";
          apiVersion = 1;
          baseContractVersion = 1;
          inherit modules;
        };

        flake.lib = import ./lib/factories.nix { inherit lib; };
      }
    );
}
