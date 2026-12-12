{ ... }:

{
  flake.modules.nixos.system-docker-engine =
    { ... }:
    {
      virtualisation.docker = {
        enable = true;
        enableOnBoot = true;
        daemon.settings = {
          log-driver = "journald";
          live-restore = true;
        };
      };

      virtualisation.oci-containers.backend = "docker";
    };
}
