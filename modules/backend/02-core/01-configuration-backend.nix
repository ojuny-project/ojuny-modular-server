{ self, inputs, ... }:

{
  flake.modules.nixos.system-configuration-backend =
    { config, lib, pkgs, ... }:
    let
      primary = config.users.users.${config.ojuny.primaryUser};
      repoPath =
        if lib.hasPrefix "/" config.ojuny.repoPath then
          config.ojuny.repoPath
        else
          "${primary.home}/${config.ojuny.repoPath}";
    in
    {
      options.ojuny.repoPath = lib.mkOption {
        type = lib.types.str;
        default = "repos/nix-flake";
        description = "Path to the installed flake, relative to the primary user's home or absolute.";
      };

      config = {
        environment.systemPackages = [
          inputs.ojuny-cli.packages.${pkgs.stdenv.hostPlatform.system}.ojuny-cli
        ];

        environment.variables = {
          OJUNY_REPO_PATH = repoPath;
          OJUNY_FLAKE = repoPath;
        };

        environment.etc."ojuny/flake-path".text = repoPath;
        environment.etc."ojuny/flake-source".source = self.outPath;
      };
    };
}
