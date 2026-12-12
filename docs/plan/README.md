# Implementation plan

This directory turns the design set into an executable plan. Work is split into
workstreams that can run in parallel after the shared contracts are frozen.

## Documents

| Document | Purpose |
| --- | --- |
| `01-implementation-plan.md` | Phases, tasks, dependencies, owners and gates. |
| `02-subagent-briefs.md` | Copy-ready briefs for each subagent. |
| `03-contract-freeze.md` | Frozen shared contracts and frozen values. |
| `04-release-handoff.md` | Branches, push order, lock generation and local overrides. |

## Subagent model

Each workstream is assigned to one subagent. A subagent owns one repository or
one clearly bounded area and does not edit another workstream's files.

| Subagent | Workstream | Owns |
| --- | --- | --- |
| A | Module contract and registry foundation | `ojuny-server-modules` contract, `mkRepository`, metadata, templates, catalogue |
| B | Base server core | `ojuny-modular-server` flake, core modules, apps, base docs |
| C | Catalogue CLI and manifest | `server-modules` CLI and manifest integration |
| D | Reference modules | The initial service, media and nginx modules |
| E | GTK settings widget | `nix-settings-gui` |
| F | Web settings widget | `nix-web-gui` |
| G | Integration and verification | Fixture flake, VM checks, cross-repository gates |
| H | Documentation and release | User docs, release notes, final documentation gates |

A subagent receives:

- the relevant design documents;
- the brief in `02-subagent-briefs.md`;
- the frozen shared contracts;
- the repository path or worktree;
- the files it may edit;
- the gates it must run.

A subagent returns:

- the branch or commit it produced;
- the list of changed files;
- the exact commands it ran and their results;
- any contract deviation;
- any blocker.

## Shared contracts

The following contracts must be frozen before parallel implementation starts:

- repository output shape in `02-module-system.md`;
- metadata schema in `03-module-authoring.md`;
- page tokens and page header in `03-module-authoring.md`;
- factory signature in `03-module-authoring.md`;
- manifest schema in `02-module-system.md` and `04-catalogue-cli.md`;
- CLI commands and JSON output in `04-catalogue-cli.md`;
- widget binding and descriptor fields in `05-settings-widget.md`;
- lifecycle and orphaned page rules in `06-lifecycle-security.md`;
- test gates in `07-testing-gates.md`.

A contract change requires an update to the owning design document, the plan
task, the gates and the subagent briefs before code changes continue.

## Worktrees

- Base work uses the `ojuny-modular-server` checkout.
- Module repository work uses the `ojuny-server-modules` checkout.
- GUI work uses the `nix-settings-gui` and `nix-web-gui` checkouts.
- Integration work uses a fixture directory under the base repository and a
  separate fixture module repository.
- A subagent must not edit a checkout owned by another workstream.

## Parallel lanes

After phase 0:

- Lane A and Lane B run in parallel.
- Lane C starts when the module output, metadata, manifest and CLI contracts
  are frozen and the base flake exists.
- Lane D starts when the module contract, templates and CLI install path exist.
- Lane E and Lane F start when the CLI JSON contract exists.
- Lane G starts its fixtures in phase 0 and its integrated checks after the
  base, modules, CLI and both widgets exist.
- Lane H starts in phase 0 and closes the final documentation gate.

## Definition of done

The implementation is done when:

- every task in `01-implementation-plan.md` is complete;
- every gate in `07-testing-gates.md` passes;
- the two-repository fixture works in priority and prefix mode;
- two nginx instances coexist;
- the media meta-module ensures its members;
- the orphaned page assertion fires;
- the backends are never copied into the base;
- no `ojuny.backup` reference exists;
- the base, module repository and both GUI repositories each pass
  `nix flake check`;
- the user documentation matches the implemented behaviour.
