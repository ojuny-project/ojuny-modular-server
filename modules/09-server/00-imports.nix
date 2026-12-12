{ self, inputs, ... }:

{
  flake.modules.nixos.host-imports = {
    imports = [
      inputs.nix-cve.nixosModules.default
      self.modules.nixos.system-configuration
      self.modules.nixos.system-networking
      self.modules.nixos.system-firewall
      self.modules.nixos.system-vpn
      self.modules.nixos.system-dns
      self.modules.nixos.system-proxy
      self.modules.nixos.system-hardware
      self.modules.nixos.system-bootloader
      self.modules.nixos.system-hardware-quirks
      self.modules.nixos.users
      self.modules.nixos.users-backend
      self.modules.nixos.users-service-accounts
      self.modules.nixos.users-ldap
      self.modules.nixos.system-webui
      self.modules.nixos.system-dashboard
      self.modules.nixos.system-manual
      self.modules.nixos.system-packages
      self.modules.nixos.system-nixconnect
      self.modules.nixos.system-theme
      self.modules.nixos.system-services-registry
      self.modules.nixos.system-mounts
      self.modules.nixos.system-shares
      self.modules.nixos.system-docker-engine
      self.modules.nixos.system-cache
      self.modules.nixos.system-ojuny-server
      self.nixosModules.server-modules-engine
      self.modules.nixos.servermodules-page
    ];
  };
}
