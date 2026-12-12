# 01 - Implementation plan

## Execution rules

1. Freeze the shared contracts in phase 0.
2. Assign one workstream to one subagent.
3. Keep each subagent inside its owned repository and paths.
4. Run the gates named for a task before marking it complete.
5. Report a contract deviation before changing code.
6. Send every task handoff to the integration workstream.
7. Update the owning design document when a contract changes.
8. Do not copy a backend into the base repository.
9. Do not add a backup option or backup path.
10. Do not mark a task complete while its gate fails.

## Phase 0 - Contracts and repository foundation

| Task | Owner | Depends on | Output | Gate |
| --- | --- | --- | --- | --- |
| 0.1 Create base repository files | B | none | `.gitignore` with the `ojuny-server-modules` entries plus `changes.log`, GPLv3 `LICENSE`, `README.md` matching the repository conventions | Files match the module repository conventions; `changes.log` is ignored; no build artefacts are tracked |
| 0.2 Freeze shared contracts | A | 0.1 | Reviewed `docs/design/` set and a recorded contract-freeze checklist | Every shared contract in `docs/design/README.md` has an owner and a gate |
| 0.3 Create fixture foundation | G | 0.2 | Fixture base flake, fixture module repository with two repositories, fixture manifest and fixture CLI wrapper | Fixture evaluates and the fixture manifest parses |
| 0.4 Create gate entry points | A, G | 0.2 | `checks` outputs for module schema, catalogue, tokens, factory, CLI and fixture flows | Each gate runs and fails on a known bad fixture |
| 0.5 Create CI workstream wiring | H | 0.2 | CI job map and command list for all repositories | Every gate in `07-testing-gates.md` has a command |

### Contract-freeze checklist

- Repository output shape.
- Repository name and URL rules.
- Metadata schema and field types.
- Page token list.
- Page header format.
- Factory signature and option-path rules.
- Manifest schema.
- CLI command set and JSON output.
- Widget binding and descriptor fields.
- Lifecycle and orphaned-page rules.
- Version rules.
- Test gate list.

## Phase 1 - Module repository foundation

Owner: A.

| Task | Depends on | Output | Gate |
| --- | --- | --- | --- |
| 1.1 Create `flake.nix` and repository outputs | 0.2 | Flake with `serverModules.repository.<name>`, `lib.mkRepository`, factory exports and checks | `nix flake check` |
| 1.2 Implement `lib/mkRepository` | 1.1 | Validation helper for name, URL, API version, module IDs, page paths, factories, dependencies and required repositories | Unit tests for every rejection and acceptance case |
| 1.3 Implement metadata parsing | 1.1 | JSON parser and schema validation for service, reusable and meta modules | Metadata schema tests |
| 1.4 Create the three templates | 1.3 | `templates/service`, `templates/reusable`, `templates/meta` with metadata, README, page and factory as applicable | Template check renders and evaluates each template |
| 1.5 Implement the catalogue generator | 1.3 | `scripts/gen-catalogue.py` and `CATALOGUE.md` | Catalogue freshness gate |
| 1.6 Implement module repository checks | 1.1 to 1.5 | `checks` for schema, catalogue, annotations, tokens, factory signature, option paths, no backup, duplicates, dependencies and page paths | Every check passes; a known bad fixture fails each check |
| 1.7 Write author documentation | 1.2 to 1.6 | `docs/module-contract.md`, `docs/publishing.md`, `docs/versioning.md` | Documentation matches the design set and the checks |
| 1.8 Implement build-time manifest generation | 1.1 to 1.6 | `serverModulesEngine` manifest output at `/etc/ojuny/server-modules/inputs.json` | Manifest schema test; store paths remain in the system closure |

## Phase 2 - Base server core

Owner: B.

| Task | Depends on | Output | Gate |
| --- | --- | --- | --- |
| 2.1 Create base flake and inputs | 0.2, 1.1 | `flake.nix`, `flake.lock`, flake-parts, import-tree, template apps, `nixosConfigurations` and checks | `nix flake check` evaluates the base |
| 2.2 Copy and adapt template apps and scripts | 2.1 | `prepare-repo`, `regenerate-hardware`, `generate-hw`, `generate-user`, `create-new-system`, `setup`, `check` | Each app runs with `--help`; `check` passes on the base |
| 2.3 Copy users, identity, service accounts and LDAP | 2.1 | User pages and backends, loopback LDAP | Evaluation and LDAP wiring tests |
| 2.4 Copy configuration, panel, dashboard, manual, theme, packages, nix-connect and password helper | 2.1 | Core pages and backends | Panel and dashboard VM check; theme file exists; helper commands exist |
| 2.5 Copy network, firewall, VPN, DNS and proxy | 2.1 | Core network pages and backends | DNS, Caddy, firewall and VPN VM checks |
| 2.6 Add the Docker engine | 2.1 | System-mode Docker backend, no page, no container editor | Docker daemon starts; no Docker page exists |
| 2.7 Copy storage and cache discovery | 2.1 | Mounts, shares and cache pages and backends | Evaluation; mounts and shares are disabled by default; cache starts when enabled |
| 2.8 Implement the service registry | 2.1 | `ojuny.services` backend and derived DNS, proxy, firewall, dashboard and health wiring | Registry eval tests and integration fixture |
| 2.9 Import the engine and create the page | 1.1, 1.8, 2.1 | Engine import, `host-imports` entry, `modules/server/00-page.nix`; the CLI package entry is added when Subagent C hands it off | Page appears in the panel; global switch controls the manifest and catalogue |
| 2.10 Remove backup and extra-daemons scope | 2.1 to 2.9 | No `ojuny.backup`, no backup page, no extra-daemons page | Gate rejects `ojuny.backup`; page inventory matches the design |
| 2.11 Write base integration documentation | 2.1 to 2.10 | `docs/install.md`, `docs/network.md`, `docs/services.md`, `docs/module-integration.md`, `docs/security.md`, `docs/recovery.md` | Documentation matches defaults and lifecycle |

## Phase 3 - Catalogue CLI and manifest

Owner: C.

| Task | Depends on | Output | Gate |
| --- | --- | --- | --- |
| 3.1 Integrate manifest consumption | 1.8, 2.1, 2.9 | CLI manifest reader and validation for repositories, modules and store paths | Manifest schema test; a missing manifest returns exit code 10 |
| 3.2 Implement `list`, `show` and `render` | 3.1 | Read commands with stable JSON | CLI unit and fixture tests |
| 3.3 Implement `install` and `ensure` | 3.1 | Dependency auto-install, page rendering, idempotent install and meta-module ensure | Fixture dependency, install and ensure tests |
| 3.4 Implement `reinstall` and `remove` | 3.3 | Explicit overwrite and safe removal | Fixture reinstall and removal tests |
| 3.5 Implement `check` | 3.1 | Orphan, disabled source, policy drift and backend drift reports | Fixture drift tests |
| 3.6 Implement `new` | 1.4 | Template-based module creation in a module repository | Template creation tests |
| 3.7 Implement path safety and git staging | 3.3, 3.4 | Traversal rejection, symlink rejection, `git add` and `git add -u` | Safety tests and git staging tests |
| 3.8 Implement JSON output for every read command | 3.2, 3.5 | JSON schema used by both GUIs | JSON schema tests |
| 3.9 Refuse root and validate the flake root | 3.2 | Root refusal and flake/manifest discovery | Exit-code tests |
| 3.10 Write CLI documentation | 3.1 to 3.9 | `docs/catalogue-cli.md` in the module repository | Documentation matches the command set and exit codes |

## Phase 4 - Reference modules

Owner: D.

| Task | Depends on | Output | Gate |
| --- | --- | --- | --- |
| 4.1 Add `nextcloud`, `office` and `databases` | 1.4, 3.3 | Pages, factories, metadata, README and catalogue entries | Factory eval; dependency resolution; Nextcloud and Office install |
| 4.2 Add `pihole`, `monitoring` and `cve` | 1.4, 3.3 | Pages, factories, metadata and README | Factory eval; DNS and proxy registry assertions |
| 4.3 Add the media pages and the media meta-module | 1.4, 3.3 | `media-downloads`, `media-stack`, `media-movies`, `media-shows`, `media-music`, `media-jellyfin`, `media-rescan`, `media` | Meta ensure installs all members; media registry assertions |
| 4.4 Add `hydra` | 1.4, 3.3 | Page, factory, metadata and README | Factory eval; cache interaction test |
| 4.5 Add the reusable `nginx` module | 1.4, 3.3 | Reusable page, factory, metadata and README | Two instances install with distinct pages, options and services |
| 4.6 Add module tests | 4.1 to 4.5 | Unit, eval and fixture tests for every module | Every module check passes |

## Phase 5 - GTK settings widget

Owner: E.

| Task | Depends on | Output | Gate |
| --- | --- | --- | --- |
| 5.1 Add `WidgetKind::ServerModules` and `OptionSpec` fields | 3.8 | Parser, spec fields and serialization | Parser and serializer tests |
| 5.2 Implement the CLI client | 3.8 | Argument-vector runner, JSON parser and error mapping | Unit tests with a fixture CLI |
| 5.3 Implement the configuration panel | 5.1, 5.2 | Repository rows, enable, priority, policy and global switch | Widget round-trip tests |
| 5.4 Implement the catalogue and preview panel | 5.2, 5.3 | Available modules, metadata, page source and rendered-page tabs | Widget rendering tests |
| 5.5 Implement install, ensure, reinstall and remove dialogs | 5.4 | Confirmation data, instance field and error display | Action flow tests |
| 5.6 Implement the missing-CLI and failure states | 5.2 | Warning banner and disabled actions | Failure-state tests |
| 5.7 Update GUI documentation | 5.1 to 5.6 | `OPTIONS.md` and widget documentation | Documentation gate |

## Phase 6 - Web settings widget

Owner: F.

| Task | Depends on | Output | Gate |
| --- | --- | --- | --- |
| 6.1 Add the engine module | 3.8 | `engine/src/server_modules.rs` with CLI calls and JSON parsing | Engine unit tests |
| 6.2 Add the RPC methods | 6.1 | `servermodules.list`, `show`, `render`, `install`, `ensure`, `reinstall`, `remove`, `check` | RPC tests |
| 6.3 Add the frontend component | 6.2 | `ServerModules.svelte` with configuration, catalogue, preview and installed pages | Component tests |
| 6.4 Add descriptor fields and dispatch | 6.2, 6.3 | `manifestPath`, `command`, control dispatch | Descriptor and dispatch tests |
| 6.5 Add the missing-CLI and error states | 6.3 | Warning banner, error banner and disabled actions | State tests |
| 6.6 Update web GUI documentation | 6.1 to 6.5 | `widgets.md`, `api.md`, `parity.md` | Documentation gate |
| 6.7 Add browser smoke coverage | 6.3 | Install, preview and remove flow | UI smoke test |

## Phase 7 - Integration and verification

Owner: G.

| Task | Depends on | Output | Gate |
| --- | --- | --- | --- |
| 7.1 Complete the fixture base | 0.3, 2.11 | Fixture base with the canonical and second module repository | Fixture evaluates |
| 7.2 Exercise install, ensure, reinstall and remove | 3.10, 4.6 | Fixture transcripts and assertions | Every lifecycle flow passes |
| 7.3 Assert DNS, Caddy, firewall, dashboard and Docker | 7.1, 7.2 | Integration assertions | All derived records and routes match |
| 7.4 Run the base VM checks | 2.5, 2.6, 2.11 | Panel, Docker, VPN, DNS and proxy VM results | VM suite passes |
| 7.5 Run the GUI smoke checks | 5.7, 6.7 | GTK widget and browser results | Both widget suites pass |
| 7.6 Run the cross-repository gates | 7.1 to 7.5 | Full gate report | Every gate in `07-testing-gates.md` passes |
| 7.7 Record the integration evidence | 7.6 | Command list, results and known warnings | Evidence is attached to the handoff |

## Phase 8 - Documentation and release readiness

Owner: H.

| Task | Depends on | Output | Gate |
| --- | --- | --- | --- |
| 8.1 Finalise base user documentation | 2.11, 7.7 | Install, network, services, module integration, security and recovery pages | Docs match the implemented defaults |
| 8.2 Finalise module repository documentation | 1.7, 4.6 | Author contract, publishing and versioning pages | Docs match the checks |
| 8.3 Finalise GUI documentation | 5.7, 6.6 | GTK and web widget documentation | Docs match the widget states |
| 8.4 Update the overview and design set | 7.7 | `DRAFT.md`, `docs/design/` and `docs/plan/` reflect the final contracts | No stale contract remains |
| 8.5 Write release notes | 8.1 to 8.4 | `changes.log` entries and release notes | Every user-visible change is listed |
| 8.6 Run the final documentation gate | 8.1 to 8.5 | Cross-repository documentation report | Every documented command, flag, field and state exists |

## Dependency graph

```text
0.1 -> 0.2 -> 0.3 -> 0.4 -> 0.5
          |
          +-> 1.1 -> 1.2 -> 1.3 -> 1.4 -> 1.5 -> 1.6 -> 1.7 -> 1.8
          |
          +-> 2.1 -> 2.2 -> 2.3 -> 2.4 -> 2.5 -> 2.6 -> 2.7 -> 2.8 -> 2.9 -> 2.10 -> 2.11
          |
          +-> 3.1 -> 3.2 -> 3.3 -> 3.4 -> 3.5 -> 3.6 -> 3.7 -> 3.8 -> 3.9 -> 3.10
          |
          +-> 4.1 -> 4.2 -> 4.3 -> 4.4 -> 4.5 -> 4.6
          |
          +-> 5.1 -> 5.2 -> 5.3 -> 5.4 -> 5.5 -> 5.6 -> 5.7
          |
          +-> 6.1 -> 6.2 -> 6.3 -> 6.4 -> 6.5 -> 6.6 -> 6.7
          |
          +-> 7.1 -> 7.2 -> 7.3 -> 7.4 -> 7.5 -> 7.6 -> 7.7
          |
          +-> 8.1 -> 8.2 -> 8.3 -> 8.4 -> 8.5 -> 8.6
```

Lanes 1, 2, 3, 5 and 6 can run in parallel after phase 0 and the freeze. Lane 2
task 2.9 depends on lane 1 task 1.8. Lane 3 task 3.1 depends on lane 1 task 1.8
and lane 2 task 2.9. Lane 4 depends on lane 1 and the install path from lane 3.
Lane 7 depends on lanes 2, 3, 4, 5 and 6. Lane 8 runs alongside the work and
closes after lane 7.

## Handoff format

Every subagent handoff contains:

- workstream and task IDs;
- repository and branch or worktree;
- changed file list;
- contracts touched;
- commands run and results;
- gates passed and failed;
- known warnings;
- blockers and decisions needed;
- next task that can start.

## Acceptance

The plan is complete when every task in phases 0 through 8 is complete and
every gate in `07-testing-gates.md` passes. A task is not complete because code
exists. It is complete when the named gate passes and the handoff is recorded.
