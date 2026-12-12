# Ojuny Server Manual

This is the manual for the `ojuny-modular-server` flake. It covers the install
contract, the core services, networking, module integration, security and
recovery.

The Ojuny project manual is bundled with this server at `/ojuny/`. The
author-facing module contract lives in `ojuny-server-modules`.

## Start here

- [Install and first boot](install.md)
- [Services](services.md)
- [Network](network.md)
- [Module integration](module-integration.md)
- [Recovery](recovery.md)

## Scope

The base is a forkable NixOS flake for a single headless server. The panel,
dashboard, manual, DNS, reverse proxy, Docker engine and loopback LDAP are
enabled by default. The VPN, mounts, shares and cache discovery are present and
disabled by default. Optional services are installed as pages from one or more
server-modules repositories.
