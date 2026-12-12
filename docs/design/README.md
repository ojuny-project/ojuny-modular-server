# Design documents

This directory expands `DRAFT.md` into the design contracts used by the
implementation plan.

## Reading order

1. `01-base-server.md`
2. `02-module-system.md`
3. `03-module-authoring.md`
4. `04-catalogue-cli.md`
5. `05-settings-widget.md`
6. `06-lifecycle-security.md`
7. `07-testing-gates.md`
8. `08-documentation.md`

## Document map

| Document | Covers |
| --- | --- |
| `01-base-server.md` | Base repository layout, core modules, defaults, network, Docker, storage, template apps and installed page area. |
| `02-module-system.md` | Canonical engine, repository self-registration, configuration, duplicate policy, manifest, meta-modules, reusable modules and versioning. |
| `03-module-authoring.md` | Module repository layout, metadata schema, page templates, factory contract, templates, catalogue generator and publishing gates. |
| `04-catalogue-cli.md` | Manifest schema, CLI commands, JSON output, install pipeline, path safety, staging and exit codes. |
| `05-settings-widget.md` | `server-modules` widget in `nix-settings-gui` and `nix-web-gui`, binding, data flow, preview, install flow and tests. |
| `06-lifecycle-security.md` | Trust boundary, repository lifecycle, installed page lifecycle, version drift, orphaned pages and audit data. |
| `07-testing-gates.md` | Test layers, fixtures, VM checks, cross-repository integration and CI gates. |
| `08-documentation.md` | Documentation ownership, authoritative module contract, release notes and review gates. |

## Authority

- `DRAFT.md` is the overview and the entry point.
- The design documents in this directory are normative for implementation.
- The module repository carries the author-facing copy of the module contract.
  When the author-facing copy and this design set disagree, report the conflict
  before changing code.
- The definitions in `02-module-system.md`, `03-module-authoring.md` and
  `04-catalogue-cli.md` are shared contracts. Change them in one change set,
  not in separate workstreams.

## Conventions

- `ojuny.servermodules` is the Nix option path, exactly as written.
- `serverModules` is the flake output path.
- `serverModules.repository.<name>` is the repository registration output.
- `modules/server/` holds installed frontend pages.
- `modules/backend/` holds core option declarations and derived wiring.
- A service page is a thin frontend file. A backend factory lives in the module
  repository.
- Annotated assignments stay in a plain attribute set. They are never placed
  inside `lib.mkMerge`, a list literal, `map`, `forEach`,
  `lib.optionalAttrs` or a function body.
- `must` marks a required behaviour. `should` marks a recommended behaviour.
- File paths are relative to the repository named in the surrounding section.

## Change control

A change to any shared contract requires:

1. an update to the design document that owns the contract;
2. an update to the implementation plan task that produces or consumes it;
3. a matching gate in `07-testing-gates.md`;
4. a note in the module repository catalogue or the base documentation when the
   change is visible to users.
