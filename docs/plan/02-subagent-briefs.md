# 02 - Subagent briefs

Each brief is a complete assignment. Give the subagent the brief, the design
documents, and the repository or worktree path. A subagent must not edit a path
owned by another brief.

## Shared rules for every subagent

- Read `docs/design/README.md` and the documents named in the brief.
- Treat the design documents as normative.
- Do not change a shared contract without reporting it first.
- Do not edit another workstream's repository or paths.
- Do not copy a backend into the base repository.
- Do not add `ojuny.backup` or a backup path.
- Do not mark a task complete while its gate fails.
- Return the handoff format from `01-implementation-plan.md`.
- Report blockers with the exact command, output and file.

## Subagent A - Module contract and registry foundation

### Mission

Build the canonical `ojuny-server-modules` contract layer: the repository
output, `mkRepository`, metadata parsing, templates, catalogue generation and
author checks.

### Governing documents

- `docs/design/02-module-system.md`
- `docs/design/03-module-authoring.md`
- `docs/design/07-testing-gates.md`
- `docs/design/08-documentation.md`

### Owned repository and paths

`ojuny-server-modules`:

- `flake.nix`
- `lib/mk-repository.nix`
- metadata schema and parser files under `lib/` or `engine/`
- manifest generator files under `lib/` or `engine/`
- the import of the CLI flake module after Subagent C hands it off
- `scripts/gen-catalogue.py`
- `templates/service/`
- `templates/reusable/`
- `templates/meta/`
- `templates/*/metadata.json`
- `templates/*/README.md`
- `docs/module-contract.md`
- `docs/publishing.md`
- `docs/versioning.md`
- `.github/` checks for the contract layer

Do not edit `cli/`, `factories/` for reference modules, the reference module
directories, the base repository or either GUI repository.

### Tasks

- 0.2 Freeze shared contracts.
- 0.4 Contract gate entry points.
- 1.1 Flake and repository outputs.
- 1.2 `lib.mkRepository`.
- 1.3 Metadata parsing and schema.
- 1.4 Service, reusable and meta templates.
- 1.5 Catalogue generator.
- 1.6 Repository checks.
- 1.7 Author documentation.
- 1.8 Build-time manifest generation.

### Inputs

- The design set.
- The metadata schema in `03-module-authoring.md`.
- The repository output in `02-module-system.md`.
- The test gates in `07-testing-gates.md`.

### Outputs

- A repository output accepted by the engine.
- A metadata parser and schema.
- Three templates.
- A generated `CATALOGUE.md`.
- The build-time manifest generator.
- Checks for schema, catalogue, annotations, tokens, factory signature, option
  names, no backup, duplicate IDs, dependencies and page paths.
- Author documentation.

### Gates

- `nix flake check` in `ojuny-server-modules`.
- `python3 scripts/gen-catalogue.py` produces no diff.
- A known bad metadata file fails the metadata check.
- A known bad page fails the token check.
- A known bad factory fails the signature check.
- A known `ojuny.backup` reference fails the backup check.
- `lib.mkRepository` accepts a valid repository and rejects every invalid case
  in `07-testing-gates.md`.

### Handoff

Return the branch or commit, changed files, commands and results, contract
deviations and the next task that can start.

### Forbidden

- Editing the base core.
- Editing either GUI.
- Adding a module factory for a reference module.
- Accepting an invalid repository shape to make a fixture pass.
- Adding a backup field.

## Subagent B - Base server core

### Mission

Build `ojuny-modular-server`: the flake, template apps, core modules, network,
Docker engine, storage, cache, service registry and engine integration.

### Governing documents

- `docs/design/01-base-server.md`
- `docs/design/02-module-system.md`
- `docs/design/06-lifecycle-security.md`
- `docs/design/07-testing-gates.md`

### Owned repository and paths

`ojuny-modular-server`:

- `flake.nix`, `flake.lock`
- `modules/01-users/`
- `modules/02-core/`
- `modules/04-storage/`
- `modules/05-network/`
- `modules/07-build/`
- `modules/09-server/`
- `modules/server/00-page.nix`
- `modules/backend/`
- `scripts/`
- `docs/install.md`
- `docs/network.md`
- `docs/services.md`
- `docs/module-integration.md`
- `docs/security.md`
- `docs/recovery.md`
- `.gitignore`, `LICENSE`, `README.md`
- `.github/` checks for the base repository

Do not edit `ojuny-server-modules`, `nix-settings-gui` or `nix-web-gui`.

### Tasks

- 0.1 Base repository files. Copy the module repository `.gitignore` and add
  `changes.log` because that file is local.
- 2.1 Flake and inputs.
- 2.2 Template apps and scripts.
- 2.3 Users, identity, service accounts and LDAP.
- 2.4 Configuration, panel, dashboard, manual, theme, packages, nix-connect
  and password helper.
- 2.5 Network, firewall, VPN, DNS and proxy.
- 2.6 Docker engine.
- 2.7 Storage and cache discovery.
- 2.8 Service registry.
- 2.9 Engine import, `host-imports` entry, page and CLI package.
- 2.10 Remove backup and extra-daemons scope.
- 2.11 Base integration documentation.

### Inputs

- The design set.
- The engine from Subagent A.
- The CLI package from Subagent C, once available.
- The home-server template checkout.

### Outputs

- A base flake that evaluates.
- The core pages and backends.
- The engine-integrated module page.
- The documented defaults.

### Gates

- `nix flake check`.
- `nix run .#check`.
- The base starts the panel.
- DNS, Caddy, firewall, Docker and VPN VM checks.
- The Docker page is absent.
- No `ojuny.backup` reference exists.
- The page appears after a session reload.
- The global switch controls the manifest and catalogue. Installed pages remain
  imported, and each page owns its service enable switch.

### Handoff

Return the base branch or commit, the core page inventory, the default table,
the VM results and any engine or CLI dependency.

### Forbidden

- Editing the module repository or either GUI.
- Adding a Docker page or container editor.
- Adding extra daemons.
- Copying a backend from the module repository.
- Adding backup paths.
- Changing the page shape to work around the scanner.

## Subagent C - Catalogue CLI and manifest

### Mission

Implement the `server-modules` CLI and manifest consumption. The CLI is the
single implementation used by both GUIs. Subagent A produces the manifest.

### Governing documents

- `docs/design/02-module-system.md`
- `docs/design/03-module-authoring.md`
- `docs/design/04-catalogue-cli.md`
- `docs/design/06-lifecycle-security.md`
- `docs/design/07-testing-gates.md`

### Owned repository and paths

`ojuny-server-modules`:

- `cli/`, including `cli/flake-module.nix`
- CLI manifest reader and validation under `cli/`
- CLI tests under `tests/cli/`
- `docs/catalogue-cli.md`

Subagent A adds the `cli/flake-module.nix` import to the repository flake after
the CLI module is handed off.

Do not edit the metadata schema, templates, catalogue generator, reference
module factories, the base core or either GUI.

### Tasks

- 3.1 Manifest consumption and validation. Subagent A produces the manifest.
- 3.2 `list`, `show`, `render`.
- 3.3 `install`, `ensure`, including missing dependency pages.
- 3.4 `reinstall`, `remove`.
- 3.5 `check`.
- 3.6 `new`.
- 3.7 Path safety and git staging.
- 3.8 JSON output.
- 3.9 Root refusal and flake discovery.
- 3.10 CLI documentation.

### Inputs

- The repository output, metadata parser and manifest from Subagent A.
- The base flake and engine integration from Subagent B.
- The manifest and CLI contracts in the design set.
- The fixture from Subagent G.

### Outputs

- The CLI package and app.
- The CLI manifest reader and validation.
- The JSON output used by both GUIs.
- CLI tests and documentation.

### Gates

- Every command in `04-catalogue-cli.md` has a test.
- `list`, `show`, `render` and `check` support `--json`.
- Missing manifest returns exit code 10.
- Missing dependency returns exit code 5.
- Unsafe path returns exit code 6.
- Stale page returns exit code 9.
- Git failure returns exit code 7.
- Root execution is refused.
- The CLI writes only under `modules/server/`.
- The CLI stages additions and removals.
- The fixture install and ensure flows pass.

### Handoff

Return the CLI version, command list, JSON schema, test results and the manifest
sample.

### Forbidden

- Adding `repo add`, `repo remove` or `sync`.
- Cloning a repository.
- Committing to git.
- Writing a backend.
- Running as root.
- Renaming a contract field without updating the design set.

## Subagent D - Reference modules

### Mission

Implement the initial service, media and reusable modules in
`ojuny-server-modules`.

### Governing documents

- `docs/design/03-module-authoring.md`
- `docs/design/07-testing-gates.md`
- `docs/design/01-base-server.md`
- `docs/design/02-module-system.md`

### Owned repository and paths

`ojuny-server-modules`:

- `modules/nextcloud/`
- `modules/office/`
- `modules/databases/`
- `modules/pihole/`
- `modules/monitoring/`
- `modules/cve/`
- `modules/hydra/`
- `modules/nginx/`
- `modules/media-*/`
- `modules/media/`
- `factories/nextcloud.nix`
- `factories/office.nix`
- `factories/databases.nix`
- `factories/pihole.nix`
- `factories/monitoring.nix`
- `factories/cve.nix`
- `factories/hydra.nix`
- `factories/nginx.nix`
- `factories/media-*.nix`
- Reference module tests

Do not edit the contract layer, CLI, base core or GUIs.

### Tasks

- 4.1 Nextcloud, Office and databases.
- 4.2 Pi-hole, monitoring and CVE.
- 4.3 Media pages and the media meta-module.
- 4.4 Hydra.
- 4.5 Reusable nginx.
- 4.6 Module tests.

### Inputs

- The templates and contract from Subagent A.
- The CLI install path from Subagent C.
- The core registry and network from Subagent B.
- The home-server service pages as source material.

### Outputs

- Pages, factories, metadata and README for every reference module.
- The media meta-module.
- Two nginx instances in the fixture.
- Module tests.

### Gates

- Every factory evaluates.
- Every module installs through the CLI.
- Every module registers `ojuny.services`.
- Nextcloud depends on databases.
- Office depends on Nextcloud.
- Media pages depend on media-stack. Jellyfin also depends on movies and
  shows. Rescan also depends on movies, shows and music.
- The media meta-module ensures every member.
- Two nginx instances coexist with distinct pages, option paths and services.
- No module references `ojuny.backup`.
- No module depends on a Docker page.

### Handoff

Return the module list, factory list, dependency map, test results and the
nginx instance evidence.

### Forbidden

- Editing the contract layer or CLI.
- Adding a backup field.
- Adding a Docker page dependency.
- Adding a module not in the initial set.
- Using a quoted option attribute path.

## Subagent E - GTK settings widget

### Mission

Implement the `server-modules` widget in `nix-settings-gui`.

### Governing documents

- `docs/design/05-settings-widget.md`
- `docs/design/04-catalogue-cli.md`
- `docs/design/07-testing-gates.md`

### Owned repository and paths

`nix-settings-gui`:

- `src/dsl.rs`
- `src/widgets/dispatch.rs`
- `src/widgets/nix.rs`
- `src/widgets/server_modules.rs`
- scanner and descriptor tests for the new widget
- `OPTIONS.md`
- widget documentation and tests
- `.github/` checks for the GTK repository

Do not edit `nix-web-gui`, the base repository or the module repository.

### Tasks

- 5.1 `WidgetKind::ServerModules` and `OptionSpec` fields.
- 5.2 CLI client.
- 5.3 Configuration panel.
- 5.4 Catalogue and preview panel.
- 5.5 Install, ensure, reinstall and remove dialogs.
- 5.6 Missing-CLI and failure states.
- 5.7 Documentation.

### Inputs

- The CLI JSON contract.
- The widget binding and state model.
- The fixture manifest and fixture CLI.

### Outputs

- The widget kind and spec fields.
- The GTK panel.
- The CLI client.
- Tests and documentation.

### Gates

- Parse and serialize `server-modules`.
- Round-trip repository enable, priority and policy.
- Render the fixture catalogue.
- Preview page source and rendered page.
- Show one tab per meta member.
- Require an instance for a reusable module.
- Show the missing-CLI warning.
- Display a non-zero exit unchanged.
- Refuse remove while enabled.

### Handoff

Return the widget files, test results, screenshots or widget-tree evidence and
any CLI contract issue.

### Forbidden

- Editing the web GUI.
- Reimplementing the registry in Rust.
- Running the CLI as root.
- Building a shell string.
- Writing a Nix file directly for install or remove.

## Subagent F - Web settings widget

### Mission

Implement the `server-modules` widget in `nix-web-gui`.

### Governing documents

- `docs/design/05-settings-widget.md`
- `docs/design/04-catalogue-cli.md`
- `docs/design/07-testing-gates.md`

### Owned repository and paths

`nix-web-gui`:

- `engine/src/server_modules.rs`
- `engine/src/lib.rs`
- `server/src/rpc.rs`
- `server/src/http.rs` when dispatch requires it
- `frontend/packages/ui/src/lib/types.ts`
- `frontend/packages/ui/src/lib/components/Control.svelte`
- `frontend/packages/ui/src/lib/controls/ServerModules.svelte`
- `docs/widgets.md`
- `docs/api.md`
- `docs/parity.md`
- widget tests and UI smoke coverage
- `.github/` checks for the web repository

Do not edit `nix-settings-gui`, the base repository or the module repository.

### Tasks

- 6.1 Engine module.
- 6.2 RPC methods.
- 6.3 Frontend component.
- 6.4 Descriptor fields and dispatch.
- 6.5 Missing-CLI and error states.
- 6.6 Documentation.
- 6.7 Browser smoke coverage.

### Inputs

- The CLI JSON contract.
- The widget binding and state model.
- The fixture manifest and fixture CLI.

### Outputs

- Engine module.
- RPC methods.
- Svelte component.
- Descriptor fields.
- Tests and documentation.

### Gates

- Every RPC method returns the CLI JSON.
- The component renders configuration, catalogue, preview and installed pages.
- The widget works in the minimal build.
- The engine and UI boundary checks pass.
- The missing-CLI warning works.
- The browser smoke test covers install, preview and remove.
- The worker runs the CLI as the signed-in user.

### Handoff

Return the engine, RPC and frontend files, test results, smoke evidence and any
CLI contract issue.

### Forbidden

- Editing the GTK GUI.
- Reimplementing the registry in Rust.
- Running the CLI in the root parent.
- Building a shell string.
- Bypassing the worker isolation.

## Subagent G - Integration and verification

### Mission

Build the fixture, run the cross-repository lifecycle and verify the integrated
system.

### Governing documents

- `docs/design/07-testing-gates.md`
- `docs/design/06-lifecycle-security.md`
- `docs/design/01-base-server.md`
- `docs/design/02-module-system.md`

### Owned paths

- A fixture directory under `ojuny-modular-server/tests/integration/`
- A fixture module repository under the same test tree
- Integration scripts and VM test definitions
- A fixture manifest and fixture CLI wrapper

Do not edit product code. Report failures to the owning subagent.

### Tasks

- 0.3 Fixture foundation.
- 0.4 Gate entry points with Subagent A.
- 7.1 Fixture base.
- 7.2 Lifecycle flows.
- 7.3 DNS, Caddy, firewall, dashboard and Docker assertions.
- 7.4 Base VM checks.
- 7.5 GUI smoke checks.
- 7.6 Cross-repository gates.
- 7.7 Integration evidence.

### Inputs

- The base, module contract, CLI and both widgets.
- The design gates.
- The locked inputs.

### Outputs

- A writable fixture flake.
- Two module repositories.
- Lifecycle transcripts.
- VM and GUI evidence.
- A full gate report.

### Gates

- Priority and prefix duplicate modes.
- Two nginx instances.
- Media meta ensure.
- Orphaned page assertion.
- Disabled source report.
- DNS, Caddy, firewall, dashboard and Docker assertions.
- Panel, VPN and proxy VM checks.
- Both widget suites.
- Every gate in `07-testing-gates.md`.

### Handoff

Return the fixture path, commands, results, failures and the owning subagent for
each failure.

### Forbidden

- Editing product code to make a test pass.
- Weakening a gate.
- Deleting a failing test.
- Changing a contract without the owning subagent.

## Subagent H - Documentation and release readiness

### Mission

Finalise the user and author documentation, keep the design set current and
prepare the release notes.

### Governing documents

- `docs/design/08-documentation.md`
- All design documents
- The plan documents

### Owned paths

- `ojuny-modular-server/README.md`, created by Subagent B in 0.1 and
  transferred for finalisation
- `ojuny-modular-server/changes.log`
- `ojuny-modular-server/docs/plan/` final status
- Base user guides after Subagent B hands them off
- Final documentation review across the module and GUI repositories

Do not edit a user guide while its owning subagent is still working. Take
ownership at handoff. Do not edit product code. Report documentation mismatches
to the owning subagent.

### Tasks

- 0.5 CI workstream wiring.
- 8.1 Base user documentation.
- 8.2 Module repository documentation.
- 8.3 GUI documentation.
- 8.4 Overview and design set update.
- 8.5 Release notes.
- 8.6 Final documentation gate.

### Inputs

- The final contracts.
- The implementation handoffs.
- The gate report.

### Outputs

- User guides that match the implementation.
- Author guides that match the checks.
- GUI documentation that matches the widget states.
- Release notes.
- A final documentation report.

### Gates

- Every command, flag, field and state in the documentation exists.
- No stale contract remains in the design set.
- No status claim without a recorded run.
- `changes.log` lists every user-visible change.
- The README matches the repository set and install path.

### Handoff

Return the changed docs, the command and field audit, the release note text and
any remaining documentation mismatch.

### Forbidden

- Documenting an unimplemented feature as present.
- Claiming a tested status without evidence.
- Duplicating the module contract in the base.
- Editing product code.
