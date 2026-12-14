# ojuny-modular-server

A headless NixOS server configured by modules from `ojuny-server-modules`.
The base provides the machine, the web panel, the dashboard, the manual, the
theme, local DNS, the reverse proxy, an access VPN, Docker as an engine,
mounts, shares and cache discovery. Optional services are installed as pages
from one or more server-modules repositories.

## Requirements

- NixOS with the `nix-command` and `flakes` experimental features enabled.
- `git` on `PATH`.
- `x86_64-linux`.
- A fork or clone of this repository for the target machine.
- At least one server-modules flake input. The default is
  `github:ojuny-project/ojuny-server-modules`.

## Install

Fork or clone the repository, then prepare the host:

```console
nix run .#setup
```

Setup asks for the Git URL of your fork, prints the branches of that fork and
asks `Branch of your fork [repository default]: `. Press Enter to clone the
repository default branch, or enter one of the listed branches. Free text is
accepted when the branch list is unavailable. Pass `--branch` or set
`OJUNY_BRANCH` to skip the prompt:

```console
nix run .#setup -- --branch my-branch
OJUNY_BRANCH=my-branch nix run .#setup
```

The preparation apps write the user, host, hardware, bootloader and import
modules. The running system projects the flake path to
`/etc/ojuny/flake-path`, sets `OJUNY_REPO_PATH` and `OJUNY_FLAKE`, and installs
the `server-modules` CLI.

Provisioning a blank machine is handled by the Ojuny ISO or `nix-connect`.
This repository provides the flake and the preparation apps those routes use.

## Configure

Edit the page that owns the setting. Every file with an `@menu` header becomes
one menu in the settings GUI. The `@option` comments on assignments decide
which controls appear. Apply a change with:

```console
sudo nixos-rebuild boot --flake ~/repos/nix-flake#ojuny
```

The base enables Docker as an engine, DNS, the reverse proxy, the dashboard,
`nix-connect` and LDAP. The VPN, mounts, shares and cache discovery are present
and disabled by default.

## Modules

A server-modules repository is a flake input. It exposes
`serverModules.repository.<name>` and provides backend factories. The base
discovers every input with that output. No separate repository URL list is
used.

Enable a discovered repository on the **Server modules** page, then install a
service page. Installation writes only the thin page under
`modules/server/<name>.nix` and stages it with `git add`. The backend stays in
the module repository and is imported from the locked input.

The catalogue is generated from locked store paths, so browsing and install do
not need network access. Add a repository by adding the input, running
`nix flake lock` and rebuilding. Update it with `nix flake update`.

The module contract is documented in
[`ojuny-server-modules/docs/module-contract.md`](https://github.com/ojuny-project/ojuny-server-modules/blob/main/docs/module-contract.md).
The design of this repository is in [`docs/design/`](docs/design/) and the
implementation plan is in [`docs/plan/`](docs/plan/).

## Limits

- One server. No high-availability cluster.
- No backup modules and no `ojuny.backup` option.
- No Docker settings page or Docker container editor. A module owns its own
  container configuration.
- No arbitrary module URL entry. The flake input is the registration.
- No repository clone cache. The catalogue reads locked store paths.
- No signature verification.
- No automatic port forwarding for the VPN.
- No silent page rewrite after a priority or policy change.
- No module code execution during preview.
- No backend copy into this repository.
- No public multi-tenant hosting.

## Documentation

- [`docs/design/README.md`](docs/design/README.md): design document index.
- [`docs/plan/README.md`](docs/plan/README.md): implementation plan.
- `docs/install.md`: install and first boot.
- `docs/network.md`: DNS, proxy, VPN and firewall.
- `docs/services.md`: core services and the initial module set.
- `docs/module-integration.md`: add, enable, install and remove modules.
- `docs/security.md`: trust boundary and module review.
- `docs/recovery.md`: panel, module and generation recovery.

## Contributing

Report defects in the repository issue tracker. A change to a shared contract
updates the owning design document, the implementation plan task and the
matching gate. A change to a module page or factory also updates the module
catalogue.

## License

GNU General Public License version 3. See `LICENSE`.
