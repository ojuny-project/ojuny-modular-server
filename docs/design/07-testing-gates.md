# 07 - Testing and gates

## Purpose

This document defines the test layers and CI gates for the base server, the
module repository, the CLI, both GUIs and the integrated system. A gate is
required when it protects a shared contract or a user-visible lifecycle rule.

## Layers

| Layer | Runs in | Purpose |
| --- | --- | --- |
| Static | Every repository | Schema, formatting, annotations, catalogue and documentation checks. |
| Unit | Every code repository | Parser, resolver, renderer, path safety and JSON tests. |
| Fixture | Module repository and base | Install, ensure, reinstall, remove and drift against a writable flake. |
| Evaluation | Base and module repository | Nix evaluation of the core, the engine, modules and two repositories. |
| VM | Base | Panel login, Docker, VPN, DNS, proxy and module page installation. |
| GUI | `nix-settings-gui` and `nix-web-gui` | Widget rendering, CLI calls, error states and browser smoke. |
| Integration | Integration fixture | DNS, Caddy, firewall, dashboard and Docker derived from installed modules. |

## Base repository gates

### Static and evaluation

- `nix flake check`.
- `nix run .#check`.
- `check-template` validates the required modules, the host, the module
  fallbacks and the absence of the temporary Ojuny SSH test key.
- The flake evaluates with the canonical repository and one additional
  repository.
- The `ojuny.servermodules` page exists and the engine option is assigned.
- The `server-modules` CLI is installed and on `PATH`.
- No `ojuny.backup` reference exists in the base.

### VM checks

- The panel starts and accepts a PAM login from an allowed group.
- A login from a disallowed group is rejected.
- The dashboard starts and lists enabled services.
- dnsmasq resolves every enabled service with a DNS record.
- Caddy reaches every enabled service with `expose = "proxy"`.
- The firewall opens only the derived ports and the explicit extra ports.
- Docker starts with the system daemon and no containers.
- The VPN can be enabled with a key file outside the flake.
- The cache can be enabled without starting a second cache.
- A module page installed under `modules/server/` appears after a session
  reload.
- Removing a module page removes its DNS record and proxy route after a
  rebuild.

### Fixture checks

- Install Nextcloud and two nginx instances into a writable fixture flake.
- `ensure` on the media meta-module installs every missing member page.
- A current page is not rewritten by `install` or `ensure`.
- A stale page requires `reinstall`.
- Remove refuses while the page is enabled.
- Remove refuses while another page depends on the module.
- Removing an input with an installed page fails with the orphaned page
  assertion.

## Module repository gates

### Schema and catalogue

- `metadata.json` matches the schema.
- Every ID matches its directory.
- Every description is longer than one word.
- Every kind is `service`, `reusable` or `meta`.
- Every service has a page, factory and option path.
- Every meta-module has at least one member.
- No duplicate ID exists in the repository.
- `CATALOGUE.md` matches the generated output.
- Every module has a `README.md`.

### Annotations and page templates

- No `@option` annotation appears inside a list literal, `lib.mkMerge`, `map`,
  `forEach`, `lib.optionalAttrs` or a function body.
- Every page template contains every required token.
- Every rendered page has the provenance header.
- Every page keeps annotated assignments in a plain attribute set.
- No page contains a `@template` or `@snippet` marker that the scanner would
  treat as a different control.
- The rendered page parses as Nix.

### Factories

- Every factory has the `{ instance ? null, name ? null, optionPath ? null }`
  signature.
- Every option path matches `[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)*`.
- Every factory registers `ojuny.services.<name>`.
- Every factory uses `lib.mkDefault` for user-facing defaults.
- No factory declares `ojuny.backup` or a backup path.
- No factory depends on a Docker page or Docker widget.
- A reusable factory rejects a missing instance.
- A singleton factory rejects an instance.
- A prefixed factory accepts `name` and `optionPath` overrides.

### Repository output

- `lib.mkRepository` rejects an invalid repository name.
- It rejects an unsupported API version.
- It rejects an unsupported base contract version.
- It rejects a module without a page or factory.
- It accepts a store page path and rejects a page path outside both the
  repository and `/nix/store`.
- It rejects a cross-repository dependency with a missing repository.
- It accepts two repositories with distinct names.
- It rejects two repositories with the same declared name.

### Installation fixtures

- Install a service from the canonical repository.
- Install a service from a second repository.
- Install a module whose dependency page is missing and confirm the dependency
  is installed.
- Install a module whose dependency is not in the catalogue and confirm exit
  code 5.
- Resolve a duplicate by priority.
- Resolve a duplicate by prefix.
- Resolve a prefixed duplicate with a dotted option path and confirm the root
  is distinct.
- Reject an equal-priority duplicate.
- Install two nginx instances.
- Ensure the media meta-module.
- Reject remove and reinstall for a meta-module.
- Remove a member page and confirm the staged removal.
- Reinstall a stale page and confirm the new header.
- Reject a path traversal page.
- Reject a page header for a different input.
- Reject a missing required repository.
- Install a missing dependency page automatically.
- Reject a dependency that is not in the catalogue.
- Reject a dependency cycle.

### Version checks

- A repository with an unsupported `apiVersion` fails evaluation.
- A repository with a higher `baseContractVersion` fails evaluation.
- A page behind `backendVersion` produces a warning and a failing `check`.
- An installed page with a missing dependency page fails `check`.
- A current page passes `check`.
- A policy change produces a policy drift warning, not a rewrite.

## CLI gates

- `list`, `show`, `render`, `install`, `ensure`, `reinstall`, `remove`,
  `check` and `new` have unit tests.
- Every read command supports `--json` and the output matches the design
  schema.
- Missing manifest returns exit code 10.
- Missing dependency returns exit code 5.
- Unsafe path returns exit code 6.
- Existing page with a different backend version returns exit code 9 unless
  `--reinstall` is passed.
- Git failure returns exit code 7.
- Root execution is refused.
- The CLI never writes outside `modules/server/`.
- The CLI never writes to a store path.
- The CLI stages additions and removals with `git add`.

## GUI gates

### nix-settings-gui

- `WidgetKind::ServerModules` parses `server-modules`.
- The widget renders the configuration and writes the attrset.
- Repository enable, priority and duplicate policy round-trip.
- The available module list matches the fixture manifest.
- The preview tabs show page source and rendered page.
- A meta-module shows one tab per member.
- A reusable module requires an instance.
- Install and remove dialogs show the confirmation data.
- Remove is refused while the page is enabled.
- A missing CLI shows the warning and disables actions.
- A non-zero CLI exit is displayed unchanged.
- Malformed JSON is reported as a parse error.

### nix-web-gui

- The frontend widget name appears in the type union and the control
  dispatcher.
- The RPC methods return the CLI JSON.
- The widget works in the minimal build.
- The `engine` boundary check passes.
- The UI boundary check passes.
- The browser smoke test covers list, preview, install and remove.
- A missing CLI produces the warning state.
- The worker runs the CLI as the signed-in user.
- The root parent does not run the CLI.

## Integration fixture

The integration fixture contains:

- `ojuny-modular-server`;
- `ojuny-server-modules`;
- a second module repository with one service and one duplicate of a canonical
  service;
- a writable flake root;
- a fixture manifest generated by the engine;
- a fixture CLI wrapper.

Checks:

- Install Nextcloud from the canonical repository.
- Install two nginx instances.
- Install the media meta-module with `ensure`.
- Assert `ojuny.services` entries for each installed service.
- Assert dnsmasq records.
- Assert Caddy virtual hosts.
- Assert firewall ports.
- Assert Docker containers declared by modules.
- Assert the dashboard lists the services.
- Remove one module and confirm the route and DNS record disappear.
- Change priority and confirm the catalogue resolves the new provider without
  rewriting installed pages.
- Disable a repository and confirm `check` reports its pages.
- Remove the input and confirm the orphaned page assertion.

## Version matrix

The integration fixture runs against:

- the locked canonical engine;
- one repository with an unsupported API version;
- one repository with a higher base contract version;
- one page with a stale backend version.

The expected results are:

| Case | Result |
| --- | --- |
| Same API and base contract | Build and check pass. |
| Unsupported API version | Evaluation fails with a clear assertion. |
| Higher base contract version | Evaluation fails with a clear assertion. |
| Stale page backend version | Build warns; check fails; reinstall fixes. |

## CI wiring

- Each repository has a `checks` output for its own gates.
- The base `checks` includes the fixture and VM tests.
- The module repository `checks` includes the schema, catalogue, template and
  fixture tests.
- The GUI repositories include the widget, CLI JSON and smoke tests.
- The integration fixture is run by the integration workstream before a
  release.
- A failed gate blocks the merge.

## Acceptance

The implementation is accepted when:

- every base, module, CLI, GUI and integration gate passes;
- the two-repository fixture resolves duplicates in both modes;
- two nginx instances coexist with distinct pages, option paths and service
  entries;
- the media meta-module ensures its member pages;
- the orphaned page assertion fires;
- the panel warning path works without the CLI;
- `nix flake check` passes in every repository.
