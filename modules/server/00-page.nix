/*
  @menu
  displayname = "Server modules";
  icon = "package-x-generic-symbolic";
  order = 10;
  description = "Module repositories and installed service pages";
  category = "06-Modules";
*/

{ ... }:

{
  flake.modules.nixos.servermodules-page =
    { ... }:
    {
      config = {
        # @option widget = "server-modules"; label = "Server modules"; group = "Modules";
        ojuny.servermodules = {
          enable = true;
          repositories.ojuny-server-modules.enable = true;
        };
      };
    };
}
