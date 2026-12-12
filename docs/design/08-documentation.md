# 08 - Documentation

## Purpose

This document defines which repository owns which documentation and how the
design set, the module contract and the user guides stay consistent.

## Document map

| Location | Audience | Content |
| --- | --- | --- |
| `ojuny-modular-server/DRAFT.md` | Designers and implementers | Overview and entry point. |
| `ojuny-modular-server/docs/design/` | Implementers | Normative design contracts. |
| `ojuny-modular-server/docs/plan/` | Implementers and subagents | Workstreams, tasks, subagent briefs and acceptance gates. |
| `ojuny-modular-server/docs/` | Server users | Install, network, services, module integration, security and recovery. |
| `ojuny-server-modules/docs/module-contract.md` | Module authors | Authoritative repository output, metadata, page and factory contract. |
| `ojuny-server-modules/docs/publishing.md` | Module authors | Module creation, catalogue generation and CI gates. |
| `ojuny-server-modules/docs/versioning.md` | Module authors | API, base contract and backend versions. |
| `nix-settings-gui/OPTIONS.md` | GUI users and developers | Widget metadata and controls. |
| `nix-web-gui/docs/widgets.md` | GUI users and developers | Widget rendering and minimal-build behaviour. |

## Authority

- The module repository owns the author-facing module contract.
- The base repository owns the base integration and the server user guides.
- The GUI repositories own the widget documentation.
- The design set is normative for implementation and must agree with the
  author-facing module contract.
- A conflict is reported, not silently resolved.

## Module repository documentation

`docs/module-contract.md` covers:

- `serverModules.repository.<name>`;
- `lib.mkRepository`;
- metadata fields and types;
- page tokens and required structure;
- factory signature and option paths;
- service registry fields;
- dependencies and required repositories;
- meta-modules and reusable modules;
- page provenance and versioning;
- path safety and staging.

`docs/publishing.md` covers:

- repository layout;
- `server-modules new`;
- catalogue generation;
- CI gates;
- version bumps;
- a complete example module.

`docs/versioning.md` covers:

- `apiVersion`;
- `baseContractVersion`;
- `backendVersion`;
- the reinstall decision table.

## Base documentation

`docs/install.md` covers:

- the template preparation apps;
- the generated files;
- first boot;
- the panel login;
- the flake path projection.

`docs/network.md` covers:

- dnsmasq and generated records;
- Caddy internal and public virtual hosts;
- the WireGuard VPN and the port-forward requirement;
- firewall derivation from `ojuny.services`.

`docs/services.md` covers:

- the core services;
- the initial module set;
- enabling and disabling a service;
- the dashboard.

`docs/module-integration.md` covers:

- adding a module repository as a flake input;
- enabling a repository in the widget;
- installing a module;
- reinstall and remove;
- priority and prefix policy;
- orphaned pages.

`docs/security.md` covers:

- the flake input as the trust boundary;
- the install confirmation;
- no code execution during preview;
- secrets in modules;
- the Docker group warning;
- the no-backup limit.

`docs/recovery.md` covers:

- panel recovery;
- a failed module page;
- removing a module repository input;
- rolling back a generation.

## GUI documentation

`nix-settings-gui/OPTIONS.md` documents:

- the `server-modules` widget;
- the bound option path;
- the `manifestPath` and `command` fields;
- the configuration controls;
- the preview tabs;
- the install and remove flows;
- the missing CLI state.

`nix-web-gui/docs/widgets.md` documents:

- the widget name and renderer;
- the minimal build behaviour;
- the RPC methods;
- the browser error states.

`nix-web-gui/docs/api.md` documents:

- `servermodules.list`;
- `servermodules.show`;
- `servermodules.render`;
- `servermodules.install`;
- `servermodules.ensure`;
- `servermodules.reinstall`;
- `servermodules.remove`;
- `servermodules.check`.

`nix-web-gui/docs/parity.md` records the widget against the desktop widget.

## Release notes

`changes.log` is local and gitignored. Add one user-visible line per change.
Clear it after a release. A release note names:

- the new module repository contract version;
- the new base defaults;
- a required page reinstall;
- a removed option or page;
- a migration command when one exists.

## Review gates

A documentation change is required when:

- a shared contract changes;
- a CLI command, flag or JSON field changes;
- a widget field or state changes;
- a base option or default changes;
- a module lifecycle rule changes;
- a test gate changes.

The implementation plan task that changes code must name the documentation
file it updates.

## Limits

- No documentation claim of tested status without a recorded run.
- No duplicate module contract in the base and the module repository.
- No undocumented CLI flag.
- No undocumented widget state.
- No page template token without a contract entry.
