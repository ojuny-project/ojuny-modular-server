# Module integration

## Add a repository

A module repository is a flake input. Add it to `flake.nix`, lock the flake and
rebuild:

```console
nix flake lock
sudo nixos-rebuild switch --flake <path>#ojuny
```

The engine discovers every input that exposes
`serverModules.repository.<name>`. An input without that output is ignored.

The canonical repository `ojuny-server-modules` is enabled by default on the
Server modules page. Additional repositories default to disabled.

## Enable a repository

Open the Server modules page and enable the repository. Disabled repositories
do not participate in catalogue resolution and cannot be used for new installs.
Installed pages from a disabled repository continue to evaluate, and
`server-modules check` reports them.

## Install a module

Installing a module writes only the thin page under
`modules/server/<name>.nix` and stages it with `git add`. The backend stays in
the module repository and is imported from the locked input.

Install a page from the widget or the CLI:

```console
server-modules install <repo>:<id>
```

Installation does not enable the service and does not rebuild the system. After
the page exists, enable the service on its page and rebuild.

## Dependencies and meta-modules

A dependency is a local module ID or `<repo>:<id>`. The install operation
installs missing dependency pages in dependency order. A dependency that is not
in the resolved catalogue is an error.

A meta-module has no page. `ensure` installs every missing member page and its
missing dependencies:

```console
server-modules ensure <repo>:<meta-id>
```

`reinstall` and `remove` operate on member pages individually.

## Reinstall

A current page is never rewritten by install or ensure. A page behind the
locked `backendVersion` is reported and requires an explicit reinstall:

```console
server-modules reinstall <repo>:<id>
```

Reinstall overwrites local edits after a confirmation that lists the overwrite.

## Remove

Disable the service on its page, rebuild, then remove the page:

```console
server-modules remove <repo>:<id>
sudo nixos-rebuild switch --flake <path>#ojuny
```

Removal is refused while the page enable assignment is true. It is refused while
another installed page depends on the module. The CLI stages the removal with
`git add -u`.

## Duplicate IDs

`ojuny.servermodules.duplicatePolicy` is `priority` or `prefix`.

- `priority` keeps the module from the repository with the higher `prio`. The
  default priority is `0`. An equal priority on a duplicate fails.
- `prefix` renames only colliding IDs to `<repo>_<id>` and prefixes the option
  path root to match.

Installed pages are authoritative. A priority or policy change never rewrites a
page. `server-modules check` reports a page whose source is no longer the
resolved provider.

## Orphaned pages

Every installed page records its repository, input, module ID, revision and
backend version in a provenance header.

If an input or repository is removed while pages from it remain, evaluation
fails with an assertion that lists each orphaned file and the removal command.
Silent deletion does not happen.

## Repository updates

1. Run `nix flake update <input>`.
2. Rebuild.
3. Run `server-modules check`.
4. Reinstall pages reported as stale.
5. Rebuild again.
