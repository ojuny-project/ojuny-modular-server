{
  description = "Integration fixture for ojuny-modular-server";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";
    import-tree.url = "github:vic/import-tree";

    stylix = {
      url = "github:nix-community/stylix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-web-gui = {
      url = "github:ojuny-project/nix-web-gui";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-connect = {
      url = "github:ojuny-project/nix-connect";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-cache-discovery = {
      url = "github:ojuny-project/nix-cache-discovery";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-cve = {
      url = "github:ojuny-project/nix-cve";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    ojuny-cli = {
      url = "github:ojuny-project/ojuny-cli";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    ojuny-manual = {
      url = "github:ojuny-project/ojuny-manual";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    ojuny-server-modules = {
      url = "github:ojuny-project/ojuny-server-modules";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    fixture-modules = {
      url = "path:./fixture-module-repo";
      inputs.flake-parts.follows = "flake-parts";
      inputs.ojuny-server-modules.follows = "ojuny-server-modules";
    };
  };

  outputs =
    inputs@{ self, ... }:
    inputs.flake-parts.lib.mkFlake { inherit inputs; } {
      imports = [
        (inputs.import-tree ./base/modules)
        ./fixture
        inputs.flake-parts.flakeModules.modules
        inputs.ojuny-server-modules.flakeModules.serverModulesEngine
      ] ++ builtins.filter (module: module != null) [
        (if builtins.pathExists ./modules then inputs.import-tree ./modules else null)
      ];

      systems = [ "x86_64-linux" ];
    };
}
