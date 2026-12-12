# Recovery

## Panel recovery

If the panel does not start, check the service and the build:

```console
systemctl status nix-web-gui
journalctl -u nix-web-gui
sudo nixos-rebuild switch --flake <path>#ojuny
```

The panel listens on port 8787 by default. Confirm the listen address, the
allowed group of the account and the flake path on the Web panel page.

## Failed module page

A page installed under `modules/server/` can fail evaluation after a module
update or a local edit.

1. Disable the service on its page and rebuild.
2. Run `server-modules check` to see the page state.
3. Reinstall a stale page with `server-modules reinstall <repo>:<id>`.
4. Remove a page that is no longer wanted with `server-modules remove`.
5. Rebuild again.

If a page source input is missing, evaluation fails with the orphaned page
assertion. Remove the page or restore the input.

## Removing a module repository input

1. Remove every installed page from the repository.
2. Remove the flake input.
3. Run `nix flake lock`.
4. Rebuild.

If a page remains, evaluation fails and lists the file and removal command.

## Rolling back a generation

Every system generation is available from the boot menu. A running system can
also roll back:

```console
sudo nixos-rebuild switch --rollback
```

After a rollback, check `server-modules check` before installing or updating
modules again.

## Repository path

The running system projects the installed flake path to
`/etc/ojuny/flake-path` and sets `OJUNY_REPO_PATH` and `OJUNY_FLAKE`. If the
tools cannot find the flake, confirm those values and the
`ojuny.repoPath` setting.
