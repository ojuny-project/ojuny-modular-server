# 06 - Lifecycle and security

## Purpose

This document defines the trust boundary and the lifecycle rules for module
repositories, installed pages and backend updates. It covers the states a page
and a repository can enter and the checks that keep the flake evaluable.

## Trust boundary

The flake input is the trust boundary. A module repository is added by editing
the base `flake.nix` or by using the GUI Flake Inputs page, then running
`nix flake lock` and rebuilding.

The widget does not accept an arbitrary git URL. It displays:

- the declared repository URL;
- the locked URL from `flake.lock`;
- the locked revision;
- the flake input name.

A declared URL that differs from the locked URL produces a warning. The locked
store path is the install source. The declared URL is informational.

The page and backend evaluate with full configuration privileges. A module can
set any NixOS option, add packages and enable services. The preview never
executes module code. The user reviews the page and the source repository
before installing.

## Repository states

| State | Meaning |
| --- | --- |
| Discovered | The input exposes `serverModules.repository.<name>`. |
| Enabled | `ojuny.servermodules.repositories.<name>.enable = true`. |
| Disabled | Present and locked, but excluded from catalogue resolution. |
| Missing | The input is absent. |
| Incompatible | The API or base contract version is not supported. |
| Duplicate | The service ID collides with another repository. |
| Winner | The duplicate resolves to this repository under priority mode. |
| Prefixed | The duplicate is exposed as `<repo>_<id>` under prefix mode. |

Disabled repositories are hidden from the catalogue and blocked for new
installs in the widget. Installed pages from a disabled repository continue to
evaluate. `server-modules check` reports them.

A missing input with installed pages fails evaluation with the orphaned page
assertion. An incompatible repository fails evaluation before any page is
installed.

## Page states

| State | Meaning |
| --- | --- |
| Missing | No page exists for the resolved module. |
| Current | The page header backend version matches the locked module. |
| Stale | The page header backend version is behind the locked module. |
| Disabled source | The page source repository is disabled. |
| Orphaned | The page source input or repository is absent. |
| Policy drift | The page source is no longer the resolved provider. |
| Local edit | The page differs from the rendered template. |

A current page is never rewritten by `install` or `ensure`. A stale page is
reported and requires `reinstall`. An orphaned page fails evaluation. Policy
drift is a warning. A local edit is preserved until an explicit reinstall.

## Adding a repository

1. Add the input to `flake.nix`.
2. Run `nix flake lock`.
3. Rebuild. The engine discovers the repository and writes the manifest.
4. Enable the repository in the widget unless it is the canonical registry.
5. Install modules.

## Installing a module

1. Resolve the repository, module, dependencies and required repositories.
2. Validate that the input is present and locked.
3. Confirm the source revision, backend version and files to be written.
4. Render the page from the locked template.
5. Write the page under `modules/server/`.
6. Stage with `git add`.
7. Reload the settings session.
8. Enable the service and rebuild.

Installing a page does not enable the service and does not rebuild the system.

## Updating a repository

1. Run `nix flake update <input>`.
2. Rebuild.
3. Run `server-modules check`.
4. Reinstall pages reported as stale.
5. Rebuild again.

A backend option change bumps `backendVersion`. A page behind the locked
version is a warning during build and a failing `check`. The page is not
rewritten automatically.

## Disabling a repository

- The repository leaves the catalogue.
- New installs from the widget are blocked.
- Installed pages remain in the flake and continue to evaluate.
- `check` reports the disabled source.
- The user can re-enable the repository or remove its pages.

## Removing a page

1. Disable the service on its page.
2. Rebuild.
3. Run `server-modules remove`.
4. Rebuild again.

Removal is refused while the page enable assignment is true when the page has
one. It is refused while another installed page depends on the module. The CLI
stages the removal with `git add -u`.

## Removing a repository

1. Remove every installed page from the repository.
2. Remove the flake input.
3. Run `nix flake lock`.
4. Rebuild.

If a page remains, evaluation fails with an assertion that lists the orphaned
file, its source input and the removal command.

## Priority and policy changes

Installed pages are authoritative. A priority change or a change from
`priority` to `prefix` never rewrites a page.

- `check` reports a page whose source is no longer the resolved provider.
- The page keeps its current import and option path.
- The user decides whether to remove and reinstall it.
- A new install uses the new policy.

This prevents a policy edit from silently changing a running service.

## Version drift

Three checks apply:

- `apiVersion`: a repository schema mismatch fails evaluation.
- `baseContractVersion`: a repository that requires a newer base contract
  fails evaluation.
- `backendVersion`: an installed page behind the locked module produces a
  warning and a failing `check`.

The build continues for backend drift until an option change makes evaluation
fail. The page header records the version that produced the page.

## Audit data

Every installed page header records:

```nix
# @server-module repo=<repo> input=<input> id=<id> rev=<rev> backendVersion=<n>
```

The install confirmation shows the same data before writing. `check` reads it
to detect drift, orphaned pages and policy changes.

The page body is user-editable after install. Reinstall overwrites it after a
confirmation that lists the overwrite.

## Path safety

The CLI accepts absolute page store paths from the locked manifest. It rejects:

- page paths that are neither under the registered repository nor under
  `/nix/store`;
- `..` path segments;
- symlinks in the source or target;
- non-`.nix` page files;
- writes outside `modules/server/`;
- file names that do not match the resolved service ID;
- page headers that name a different input or repository.

The CLI never writes to `/nix/store`, a flake input path or a backend path.

## Secrets

A page template must not contain a secret. Module metadata and page source are
copied and displayed. A backend that needs a secret uses an environment file, a
systemd `EnvironmentFile` or a generated secret service. The page exposes only
non-secret settings.

## Command execution

The GUIs run `server-modules` as the signed-in user. They pass an argument
vector, not a shell string. The CLI refuses root. No preview action executes
module code. No install action evaluates the module.

## Limits

- No signature verification.
- No automatic page migration.
- No silent deletion.
- No repository clone cache.
- No arbitrary URL entry.
- No backend copy into the base.
- No backup integration.
- No root execution.
- No secret in a page or metadata file.
