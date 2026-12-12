# 04 - Release handoff

This file records the branches and commits that must be merged or pushed to
complete the integration. It is a handoff aid, not a new contract.

## Branches

| Repository | Branch | Current commit | Purpose |
| --- | --- | --- | --- |
| `ojuny-modular-server` | `work/base-core` | `8292771` | Base server, engine wiring, static checks, CLI package, nix-cve import and release handoff. |
| `ojuny-modular-server` | `work/integration` | pending | Integration fixture and gates. |
| `ojuny-server-modules` | `work/module-contract` | `ba8b785` | Contract foundation, engine, manifest, CLI, reference modules, nginx DNS label and contract checks. |
| `ojuny-server-modules` | `work/reference-modules` | `0aefbad` | Reference service, media and nginx modules, merged into `work/module-contract`. |
| `nix-settings-gui` | `work/server-modules-widget` | `22e4910` | GTK `server-modules` widget. |
| `nix-web-gui` | `work/server-modules-widget` | pending | Web `server-modules` widget. |

`work/module-contract` currently contains the merge of `work/catalogue-cli`.
The CLI is also available on `work/catalogue-cli` in the
`/home/den/repos/ojuny-server-modules-cli` worktree.

## Push and merge order

1. Push and merge `nix-settings-gui` `work/server-modules-widget` into `main`.
2. Push and merge `ojuny-server-modules` `work/module-contract` into `main`.
3. Push and merge `ojuny-server-modules` `work/reference-modules` into `main`.
4. Push and merge `nix-web-gui` `work/server-modules-widget` into `main` and
   update its `nix-settings-gui` Cargo revision to the merged GTK commit.
5. Merge `ojuny-modular-server` `work/base-core` into `main`.
6. Merge `ojuny-modular-server` `work/integration` into `main`.
7. Generate `ojuny-modular-server/flake.lock` against the pushed module
   repository and web GUI commits.
8. Run the full gate matrix.

## Local evaluation overrides

Until the module repository is pushed, the base evaluates with:

```console
nix flake check --no-write-lock-file \
  --override-input ojuny-server-modules path:/home/den/repos/ojuny-server-modules
```

Until the web GUI is pushed, add:

```console
  --override-input nix-web-gui path:/home/den/repos/ojuny-future-repos/nix-web-gui
```

The web engine’s `nix-settings-gui` Cargo revision must point at the merged GTK
commit for the widget descriptor fields to be visible. A local file URL or path
dependency is acceptable only for local verification and must not be committed
as the final dependency.

## Verification

After the pushes and lock:

```console
nix flake check
nix run .#check
nix build .#nixosConfigurations.ojuny.config.system.build.toplevel
```

Then run the integration fixture and the VM checks recorded in
`docs/design/07-testing-gates.md`.

## GitHub note

The worktrees under `/home/den/repos/ojuny-server-modules-cli`,
`/home/den/repos/ojuny-server-modules-reference` and
`/home/den/repos/ojuny-modular-server-integration` are local Git worktrees.
They are not new GitHub repositories. Only `ojuny-modular-server` is a new
repository, and its remote is already configured as
`github.com/ojuny-project/ojuny-modular-server`.
