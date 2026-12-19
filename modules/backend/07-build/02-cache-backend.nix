{ ... }:

{
  flake.modules.nixos.system-cache-backend =
    { config, lib, ... }:
    let
      cfg = config.ojuny.build.cache;
    in
    {
      options.ojuny.build.cache = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Run nix-cache-discovery on this host.";
        };

        port = lib.mkOption {
          type = lib.types.port;
          default = 5055;
          description = "Cache and discovery port.";
        };

        openFirewall = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Open the cache port to the LAN.";
        };

        discovery = {
          auto = lib.mkOption {
            type = lib.types.bool;
            default = true;
            description = "Use the connected subnet for discovery and the client allowlist.";
          };

          ranges = lib.mkOption {
            type = lib.types.listOf lib.types.str;
            default = [ ];
            description = "Explicit discovery ranges when automatic mode is off.";
          };

          interval = lib.mkOption {
            type = lib.types.ints.positive;
            default = 60;
            description = "Seconds between discovery scans.";
          };
        };
      };

      config = {
        services.nix-cache-discovery = lib.mkIf cfg.enable {
          enable = true;
          port = cfg.port;
          openFirewall = cfg.openFirewall;
          exclusive = true;
          priority = 30;
          fallbackSubstituters = [
            "https://cache.nixos.org"
            "https://nix-cache.duxlabs.dev"
          ];
          verifyFallbackSignatures = true;
          discovery = {
            auto = cfg.discovery.auto;
            ranges = cfg.discovery.ranges;
            interval = cfg.discovery.interval;
          };
        };
      };
    };
}
