# Install and first boot

## Requirements

- NixOS with the `nix-command` and `flakes` experimental features enabled.
- `git` on `PATH`.
- `x86_64-linux`.
- A fork or clone of this repository for the target machine.
- At least one server-modules flake input. The default is
  `github:ojuny-project/ojuny-server-modules`.

## Prepare the host

Fork or clone the repository, then run the interactive setup:

```console
nix run .#setup
```

The setup wrapper clones the fork, generates the hardware and bootloader
modules, writes the primary account and records the host name. The individual
apps are available when a step must be repeated:

```console
nix run .#prepare-repo -- --root <path> --username <name> --hostname <name>
nix run .#regenerate-hardware -- --root <path>
nix run .#generate-user -- --force
nix run .#create-new-system -- --hostname=<name>
nix run .#check
```

`prepare-repo` writes the user, host name, state version, time zone, locale and
keymap into the modules that declare them. `regenerate-hardware` writes the
hardware and bootloader modules and the facter report. `check` validates the
required modules, the host, Nix evaluation and the absence of the temporary
Ojuny SSH test key.

## Generated files

- `modules/01-users/00-user.nix`: the primary account.
- `modules/09-server/00-hardware.nix`: the hardware and bootloader modules.
- `modules/09-server/00-host.nix`: the `nixosConfigurations.ojuny` host.
- `modules/02-core/01-configuration.nix`: host name, locale and repository
  path.

## First boot

1. Review the generated user, hardware and configuration files.
2. Rebuild with `sudo nixos-rebuild boot --flake <path>#ojuny`.
3. Sign in with the primary account.
4. Open the panel at the panel subdomain or at the panel port.

The running system projects the flake path to `/etc/ojuny/flake-path` and sets
`OJUNY_REPO_PATH` and `OJUNY_FLAKE` for the tools that need the installed flake.

## Panel login

The panel uses PAM. Only the groups listed in `ojuny.webui.allowedGroups` may
sign in. The default is `wheel`. A user outside those groups is rejected.

The panel flake path defaults to `ojuny.repoPath`, which defaults to
`repos/nix-flake` under the primary user's home. Set `ojuny.webui.flakePath` to
override it.

## Next

- [Services](services.md)
- [Network](network.md)
- [Module integration](module-integration.md)
