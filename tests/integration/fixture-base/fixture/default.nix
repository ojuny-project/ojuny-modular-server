{
  self,
  inputs,
  ...
}:

{
  flake.nixosConfigurations.fixture-manifest = inputs.nixpkgs.lib.nixosSystem {
    system = "x86_64-linux";
    modules = [
      self.modules.nixos.host-imports
      self.modules.nixos.fixture-repositories
    ];
  };

  flake.nixosConfigurations.fixture-all = inputs.nixpkgs.lib.nixosSystem {
    system = "x86_64-linux";
    modules = [
      self.modules.nixos.host-imports
      self.modules.nixos.fixture-repositories
      self.modules.nixos.fixture-services-all
    ];
  };

  flake.nixosConfigurations.fixture-without-api = inputs.nixpkgs.lib.nixosSystem {
    system = "x86_64-linux";
    modules = [
      self.modules.nixos.host-imports
      self.modules.nixos.fixture-repositories
      self.modules.nixos.fixture-services-without-api
    ];
  };

  flake.nixosConfigurations.fixture-modules-off = inputs.nixpkgs.lib.nixosSystem {
    system = "x86_64-linux";
    modules = [
      self.modules.nixos.host-imports
      self.modules.nixos.fixture-repositories
      self.modules.nixos.fixture-modules-off
    ];
  };

  flake.modules.nixos.fixture-modules-off =
    { lib, ... }:
    {
      config.ojuny.servermodules.enable = lib.mkForce false;
    };

  flake.modules.nixos.fixture-repositories = {
    config.ojuny.servermodules.repositories.fixture.enable = true;
  };

  flake.modules.nixos.fixture-services-all =
    { lib, ... }:
    {
      config = {
        ojuny.fixture.web.enable = lib.mkForce true;
        ojuny.fixture.api.enable = lib.mkForce true;
        ojuny.fixture.proxy.alpha.enable = lib.mkForce true;
        ojuny.fixture.proxy.beta.enable = lib.mkForce true;
      };
    };

  flake.modules.nixos.fixture-services-without-api =
    { lib, ... }:
    {
      config = {
        ojuny.fixture.web.enable = lib.mkForce true;
        ojuny.fixture.proxy.alpha.enable = lib.mkForce true;
        ojuny.fixture.proxy.beta.enable = lib.mkForce true;
      };
    };
}
