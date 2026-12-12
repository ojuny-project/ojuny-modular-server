# 04 - Release handoff

This file records the branches and commits that must be merged or pushed to
complete the integration. It is a handoff aid, not a new contract.

## Branches

| Repository | Branch | Current commit | Purpose |
| --- | --- | --- | --- |
| `ojuny-modular-server` | `main` | current `main` | Base server, engine wiring, static checks, CLI package, nix-cve import, integration fixture and release handoff. |
| `ojuny-modular-server` | `work/base-core` | `2834c8d` | Local feature branch, merged into `main`. |
| `ojuny-modular-server` | `work/integration` | `bfd27b5` | Integration fixture, merged into `main`. |
| `ojuny-server-modules` | `main` | `1826694` | Contract foundation, engine, manifest, CLI, reference modules, nginx DNS label and contract checks. |
| `ojuny-server-modules` | `work/catalogue-cli` | `9e8743c` | CLI feature branch, merged into `main`. |
| `ojuny-server-modules` | `work/reference-modules` | `0aefbad` | Reference modules, merged into `main`. |
| `nix-settings-gui` | `main` | `22e4910` | GTK `server-modules` widget. |
| `nix-settings-gui` | `work/server-modules-widget` | `22e4910` | Merged into `main`. |
| `nix-web-gui` | `main` | `4b6e8db` | Web `server-modules` widget, the GTK pin update and the corrected Cargo output hash. |
| `nix-web-gui` | `work/server-modules-widget` | `4b6e8db` | Merged into `main`. |

The base `main` has no remote branch yet. The module repository and the GUI
repositories have `origin/main`, but their local `main` branches are ahead and
have not been pushed. The integration fixture passes against the local module
repository.

## Push order

The local merges are complete. Push in this order:

1. `nix-settings-gui` `main` is already on `origin` at `22e4910`; the Cargo
   revision is available.
2. Push `ojuny-server-modules` `main` (`1826694`).
3. Push `nix-web-gui` `main` (`4b6e8db`).
4. Push `ojuny-modular-server` current `main`. This creates the remote `main`
   branch.
5. Generate `ojuny-modular-server/flake.lock` against the pushed module
   repository and web GUI commits.
6. Run the full gate matrix.

No push has been made from this workspace.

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
