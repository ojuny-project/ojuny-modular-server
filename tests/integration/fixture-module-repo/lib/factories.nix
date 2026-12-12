{ lib }:
let
  mkFixtureService =
    {
      id,
      displayName,
      description,
      defaultOptionPath,
      defaultPort,
      expose,
    }:
    { instance ? null, name ? null, optionPath ? null }:
    { config, lib, ... }:
    let
      resolvedOptionPath = if optionPath != null then optionPath else defaultOptionPath;
      optionSegments = lib.splitString "." resolvedOptionPath;
      fullSegments = if instance != null then optionSegments ++ [ instance ] else optionSegments;
      serviceName =
        if name != null then
          name
        else if instance != null then
          "${id}_${instance}"
        else
          id;
      serviceDisplayName = if instance != null then "${displayName} (${instance})" else displayName;
      cfg = lib.attrByPath ([ "ojuny" ] ++ fullSegments) {
        enable = false;
        port = defaultPort;
      } config;
    in
    {
      options = lib.setAttrByPath ([ "ojuny" ] ++ fullSegments) {
        enable = lib.mkEnableOption description;

        port = lib.mkOption {
          type = lib.types.port;
          default = defaultPort;
          description = "Port for ${serviceDisplayName}.";
        };
      };

      config = lib.mkIf cfg.enable {
        ojuny.services.${serviceName} = {
          enable = true;
          displayName = serviceDisplayName;
          inherit description;
          port = cfg.port;
          protocol = "http";
          hostName = lib.replaceStrings [ "_" ] [ "-" ] serviceName;
          inherit expose;
          dashboard.category = "Fixture";
          health.path = "/health";
        };
      };
    };
in
{
  mkFixtureWeb =
    { instance ? null, name ? null, optionPath ? null }:
    if instance != null then
      throw "fixture-web is not reusable; do not pass an instance"
    else
      mkFixtureService {
        id = "fixture-web";
        displayName = "Fixture Web";
        description = "Fixture web service for integration tests.";
        defaultOptionPath = "fixture.web";
        defaultPort = 18080;
        expose = "proxy";
      } { inherit instance name optionPath; };

  mkFixtureApi =
    { instance ? null, name ? null, optionPath ? null }:
    if instance != null then
      throw "fixture-api is not reusable; do not pass an instance"
    else
      mkFixtureService {
        id = "fixture-api";
        displayName = "Fixture API";
        description = "Fixture direct-API service for integration tests.";
        defaultOptionPath = "fixture.api";
        defaultPort = 18081;
        expose = "direct";
      } { inherit instance name optionPath; };

  mkFixtureProxy =
    { instance ? null, name ? null, optionPath ? null }:
    if instance == null then
      throw "fixture-proxy is reusable; pass an instance"
    else
      mkFixtureService {
        id = "fixture-proxy";
        displayName = "Fixture Proxy";
        description = "Fixture reusable proxy service for integration tests.";
        defaultOptionPath = "fixture.proxy";
        defaultPort = 18090;
        expose = "proxy";
      } { inherit instance name optionPath; };
}
