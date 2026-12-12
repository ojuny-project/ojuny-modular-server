# 03 - Contract freeze

Phase 0 freezes the shared contracts before parallel implementation. A contract
change updates this file, the owning design document and the matching gate.

| Contract | Owner | Design reference | Gate |
| --- | --- | --- | --- |
| Repository output shape | A | `docs/design/02-module-system.md` | `lib.mkRepository` acceptance and rejection tests |
| Repository name and URL rules | A | `docs/design/02-module-system.md` | `lib.mkRepository` tests |
| Metadata schema | A | `docs/design/03-module-authoring.md` | Metadata schema checks |
| Page token list | A | `docs/design/03-module-authoring.md` | Template token checks |
| Page header format | A | `docs/design/03-module-authoring.md` | Rendered page header checks |
| Factory signature | A | `docs/design/03-module-authoring.md` | Factory signature checks |
| Manifest schema | A | `docs/design/02-module-system.md`, `docs/design/04-catalogue-cli.md` | Manifest schema tests |
| CLI commands and JSON | C | `docs/design/04-catalogue-cli.md` | CLI schema and command tests |
| Widget binding and descriptor | E, F | `docs/design/05-settings-widget.md` | Widget descriptor tests |
| Lifecycle and orphaned pages | B, G | `docs/design/06-lifecycle-security.md` | Fixture lifecycle tests |
| Version rules | A, C | `docs/design/02-module-system.md`, `docs/design/03-module-authoring.md` | Version matrix tests |
| Test gate list | G | `docs/design/07-testing-gates.md` | Cross-repository gate report |

## Frozen values

- Option path: `ojuny.servermodules`.
- Configuration shape: `enable`, `repositories.<name>.enable`,
  `repositories.<name>.prio`, `duplicatePolicy`.
- Duplicate policies: `priority`, `prefix`.
- Default duplicate policy: `priority`.
- Canonical repository name: `ojuny-server-modules`.
- Manifest path: `/etc/ojuny/server-modules/inputs.json`.
- Module page target: `modules/server/<name>.nix`.
- Installed module name: `server-<name>`.
- Page token names: `@input@`, `@repo@`, `@id@`, `@rev@`,
  `@backendVersion@`, `@factory@`, `@moduleName@`, `@name@`,
  `@optionRoot@`, `@optionPath@`, `@instance@`, `@instanceName@`.
- Factory signature: `{ instance ? null, name ? null, optionPath ? null }`.
- Option path grammar: `[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)*`.
- Repository name grammar: `[a-z][a-z0-9_-]*`.
- Option-path prefix normalization: repository hyphens become underscores.
- Instance name grammar: `[a-z][a-z0-9_]*`.
- Module ID grammar: `[a-z][a-z0-9-]*`.
- Meta-module member syntax: local ID or `<repo>:<id>`.
- Page provenance marker: `@server-module`.
- CLI command set: `list`, `show`, `render`, `install`, `ensure`, `reinstall`,
  `remove`, `check`, `new`.
- CLI exit codes: 0, 2, 3, 4, 5, 6, 7, 8, 9, 10.

## Phase availability

Each value above is available to every workstream from phase 1 onward.

## Change procedure

1. Update the owning design document.
2. Update this file.
3. Update the plan task that produces or consumes the contract.
4. Update the matching gate.
5. Notify every subagent that consumes the contract.
