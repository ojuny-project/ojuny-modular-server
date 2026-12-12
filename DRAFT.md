# DRAFT - ojuny-modular-server

## Purpose

`ojuny-modular-server` is a headless NixOS server built from the
`ojuny-home-server-template` core and configured by modules from
`ojuny-server-modules`. The base server provides the machine, the panel, the
network services, Docker as an engine, local DNS, the reverse proxy and the
access VPN. Optional services are installed as modules from one or more
server-modules repositories.

This document describes the intended design. The detailed design is in
`docs/design/`. The implementation plan is in `docs/plan/`.

## Relationship to existing repositories

- `ojuny-home-server-template` is the source of the core modules, the page and
  backend split, the service registry, the template apps and the network
  wiring. The backup modules are not copied.
- `ojuny-server-modules` is the canonical engine and the default module
  registry. It owns the backend factories, the module contract, the catalogue
  generator, the CLI and the templates. Additional module repositories import
  it to expose the same contract.
- `ojuny-patches` is the precedent for copy-in installation, metadata, a
  generated catalogue and `git add` staging. Server modules differ in one
  important way: the backend is never copied. Only the thin settings page is
  copied.
- `nix-settings-gui` and `nix-web-gui` carry the `server-modules` settings
  widget. Both GUIs call the `server-modules` CLI and never reimplement the
  registry or install logic.

## Repository set

| Repository | Responsibility |
| --- | --- |
| `ojuny-modular-server` | Base server, core pages, core backends, installed module pages, template apps and base documentation. |
| `ojuny-server-modules` | Canonical engine, default registry, backend factories, module contract, templates, CLI, catalogue and module documentation. |
| Any additional server-modules repository | Imports `ojuny-server-modules`, exposes `serverModules.repository.<name>` and provides its own modules and factories. |
| `nix-settings-gui` | GTK `server-modules` widget. |
| `nix-web-gui` | Browser `server-modules` widget. |

A server-modules repository is added by adding it as a flake input. There is no
separate repository URL list and no `repo add` command.

## Base server layout

```text
ojuny-modular-server/
  DRAFT.md
  README.md
  flake.nix
  flake.lock
  modules/
    01-users/              primary account, service accounts, identity, LDAP
    02-core/               configuration, panel, dashboard, packages, theme,
                           manual, nix-connect, server-modules page
    04-storage/            mounts and shares
    05-network/            network, firewall, VPN, DNS, proxy
    07-build/              cache discovery
    09-server/             host, imports, hardware, bootloader, quirks,
                           password helper
    server/                installed module pages
    backend/               core option declarations, derived wiring, Docker
  scripts/                 prepare, hardware, user, system, setup, check
  docs/                    install, network, services, module integration,
                           security, recovery
```

The core uses the page and backend split from `ojuny-home-server-template`. A
page file carries the `@menu` header and the user-facing `@option`
assignments. The matching backend declares the options and owns the derived
wiring. Annotated assignments stay in a plain attribute set. They are never
placed inside `lib.mkMerge`, a list literal, `map`, `forEach`,
`lib.optionalAttrs` or a function body.

## Core content

The base copies the minimal home-server core plus LDAP, the manual, the theme,
`nix-connect` and the dashboard:

- primary account, service accounts, identity and the loopback LDAP directory;
- system configuration, state version, Nix settings and the repository path;
- the `nix-web-gui` panel;
- the Glance dashboard;
- the web manual;
- the theme module;
- the packages page and the base command-line tools;
- `nix-connect`;
- network, firewall, VPN, DNS and reverse proxy;
- Docker as an always-on engine;
- mounts and shares;
- `nix-cache-discovery`;
- host, imports, hardware, bootloader, hardware quirks and the password helper.

The base does not copy extra daemons. A module owns its own daemons and its own
page. The backup modules and every `ojuny.backup` reference are excluded.

## Core defaults

| Feature | Default |
| --- | --- |
| Docker engine | Enabled, system mode, no declarative containers, no Docker page |
| VPN | Present, disabled |
| DNS | Enabled, dnsmasq on port 53 |
| Reverse proxy | Enabled, Caddy |
| Dashboard | Enabled |
| `nix-connect` | Enabled |
| LDAP | Enabled on loopback |
| Cache discovery | Present, disabled |
| Mounts | Present, disabled |
| Shares | Present, disabled |
| Manual | Enabled |
| Theme | Enabled |
| Web panel | Enabled |
| Global server-modules switch | Enabled on `ojuny-modular-server` |
| Canonical module registry | Enabled on `ojuny-modular-server` |
| Additional module registries | Disabled until enabled in the widget |

Docker is configured as an engine so modules can build on it. The base does
not expose a Docker settings page or a Docker container editor. Each module
carries its own container configuration and its own page.

## Canonical engine and registry

`ojuny-server-modules` is both the default registry and the canonical engine.
It exposes:

- `serverModules.repository.ojuny-server-modules`, the default catalogue;
- `lib.mkRepository`, the helper that builds a valid repository output;
- `lib.mk<Service>`, the backend factories;
- `serverModulesEngine`, the flake-parts module that discovers repositories,
  imports installed pages and generates the manifest;
- `packages.server-modules` and `apps.server-modules`, the CLI;
- `templates/service`, `templates/reusable` and `templates/meta`;
- the authoritative module documentation.

Additional module repositories import `ojuny-server-modules` and call
`lib.mkRepository`. They do not copy the engine, the gate, the manifest
generator or the CLI.

## Repository output contract

Every module repository exposes exactly this path:

```nix
serverModules.repository.<name> = {
  url = "git+https://example.invalid/acme/server-modules";
  apiVersion = 1;
  baseContractVersion = 1;

  modules = {
    <id> = {
      id = "<id>";
      name = "Display name";
      description = "A description longer than one word.";
      version = 1;
      backendVersion = 1;
      kind = "service";
      factory = "mk<Service>";
      optionPath = "<option_path>";
      page = ./modules/<id>/page.nix;
      dependencies = [ ];
      requiresRepositories = [ ];
      reusable = false;
      defaultInstance = null;
    };
  };
};
```

A meta entry uses `kind = "meta"` and `members` instead of `factory`, `page`,
`reusable` and `defaultInstance`.

The engine checks `serverModules.repository` on every flake input. An input
without that path is not a module repository and is ignored.

`lib.mkRepository` validates the repository name, URL, API version, module
IDs, page paths, factory names, dependency references, required repositories
and metadata. It returns the output shape above.

Repository names are keyed by the declared name. A name must match
`[a-z][a-z0-9_-]*` and must be unique across all inputs. The flake input name,
the locked URL and the declared URL are displayed beside the repository name.
The declared URL is metadata. The locked store path is the install source. A
mismatch between the declared URL and `flake.lock` is a warning, not a build
failure.

## Server-modules configuration

The engine declares the `ojuny.servermodules` option. The base page sets the
global switch and the canonical repository:

```nix
# @option widget = "server-modules"; label = "Server modules"; group = "Modules";
ojuny.servermodules = {
  enable = true;
  repositories.ojuny-server-modules.enable = true;
};
```

The full schema is:

```nix
ojuny.servermodules = {
  enable = false;

  repositories.<name> = {
    enable = false;
    prio = 0;
  };

  duplicatePolicy = "priority";
};
```

`duplicatePolicy` is either `"priority"` or `"prefix"`.

Additional repositories default to disabled. The widget writes
`repositories.<name>.enable = true` when the user enables a discovered
repository. Disabling a repository hides it from the catalogue and blocks new
installs. Pages already installed from it continue to evaluate, and
`server-modules check` reports them. Removing the input triggers the orphaned
page assertion.

## Duplicate service IDs

`priority` mode:

- A higher `prio` number wins. The default is `0`.
- Equal priority on a duplicate is an error that names both repositories.
- Disabled repositories do not participate.
- Only the winning repository exposes the module in the catalogue.

`prefix` mode:

- Only colliding service IDs are renamed. Unique IDs keep their name.
- The prefix is `<repo>_<id>`.
- The option path root is prefixed too, for example `acme_media.movies`, so two
  prefixed duplicates cannot declare the same options.
- The widget shows the resolved service ID, source repository and option path.
- A repository name may contain hyphens. The option-path prefix replaces
  hyphens with underscores, so the result is safe in a Nix attribute path.

Existing installed pages are authoritative. A priority or policy change never
rewrites them. `server-modules check` reports a page whose source repository is
disabled, missing, no longer the resolved provider, or behind on
`backendVersion`.

## Manifest

`serverModulesEngine` generates `/etc/ojuny/server-modules/inputs.json` at
build time. The manifest contains:

- `apiVersion` and `baseContractVersion`;
- every registered repository with its declared name, flake input name,
  declared URL, locked URL, locked revision, store path, enabled state and
  priority;
- every module with its ID, name, description, version, `backendVersion`,
  kind, page path, factory, dependencies, required repositories, reusable flag
  and default instance.

The store path is embedded with Nix path context so the input remains in the
system closure. The manifest is the only catalogue input for the CLI and both
GUIs. Browsing and installation read locked store paths and do not need
network access.

`sync` is replaced by `nix flake lock` and `nix flake update`. Adding a module
repository requires adding the input, locking the flake and rebuilding so the
manifest is regenerated.

## Module metadata

Each module directory contains `metadata.json` and `README.md`. A service
module also contains `page.nix`. Each service factory lives under
`factories/<id>.nix`. A meta-module has no page of its own.

Example service metadata:

```json
{
  "schemaVersion": 1,
  "id": "nextcloud",
  "name": "Nextcloud",
  "description": "Cloud storage, calendar and contacts service.",
  "version": 2,
  "backendVersion": 1,
  "kind": "service",
  "factory": "mkNextcloud",
  "optionPath": "nextcloud",
  "page": "modules/nextcloud/page.nix",
  "dependencies": ["databases"],
  "requiresRepositories": ["ojuny-server-modules"],
  "reusable": false,
  "defaultInstance": null
}
```

Example meta-module metadata:

```json
{
  "schemaVersion": 1,
  "id": "media",
  "name": "Media stack",
  "description": "Bundle of the individual media service pages.",
  "version": 1,
  "backendVersion": 1,
  "kind": "meta",
  "members": [
    "media-downloads",
    "media-stack",
    "media-movies",
    "media-shows",
    "media-music",
    "media-jellyfin",
    "media-rescan"
  ],
  "dependencies": [],
  "requiresRepositories": ["ojuny-server-modules"]
}
```

The repository flake parses the JSON files and exposes the result through
`serverModules.repository.<name>.modules`. The CLI and both GUIs read the
generated manifest, not the raw JSON files.

A meta-module's effective requirement is the union of its own
`requiresRepositories` and every member's requirement. A required repository
must be present and locked. The widget additionally requires it to be enabled
in the current configuration. The GUI disables Install and names the missing,
locked-out or disabled repository. The CLI rejects a missing or unlocked
repository.

## Repository layout

```text
ojuny-server-modules/
  flake.nix
  CATALOGUE.md
  docs/
    module-contract.md
    publishing.md
    versioning.md
  scripts/
    gen-catalogue.py
  lib/
    mk-repository.nix
  factories/
    <id>.nix
  modules/
    <id>/
      metadata.json
      README.md
      page.nix
  templates/
    service/
    reusable/
    meta/
  cli/
```

`CATALOGUE.md` is generated from the metadata files. `server-modules new`
scaffolds a module from the matching template.

## Page generation

The CLI renders the installed page from the repository page template. The
renderer substitutes these tokens and escapes them for Nix strings:

- `@input@`: the flake input name;
- `@repo@`: the declared repository name;
- `@id@`: the module ID;
- `@rev@`: the locked input revision;
- `@backendVersion@`: the module backend version;
- `@factory@`: the factory attribute name;
- `@moduleName@`: the installed flake module name;
- `@name@`: the resolved service ID;
- `@optionRoot@`: the root option path under `ojuny`, without the instance;
- `@optionPath@`: the full option path under `ojuny`, including the instance;
- `@instance@`: the instance name, or `null`, for an unquoted argument;
- `@instanceName@`: the instance name for a quoted string, or an empty string.

A rendered page imports the backend factory directly:

```nix
{ inputs, ... }:
{
  flake.modules.nixos.<moduleName> = {
    imports = [
      (inputs.<input>.lib.<factory> {
        name = "<name>";
        optionPath = "<optionRoot>";
        instance = <instance>;
      })
    ];

    config = {
      # @option ...
      ojuny.@optionPath@.enable = false;
    };
  };
}
```

The page header records provenance:

```nix
# @server-module repo=<repo> input=<input> id=<id> rev=<rev> backendVersion=<n>
```

The scanner ignores the unknown marker. `server-modules check` reads it.

The installed file name is `modules/server/<name>.nix`. The Nix module name is
`server-<name>`. A reusable instance encodes the instance in `name`, so the
file and module name stay unique without a second suffix.

## Backend factory contract

Every backend is exposed as a factory under the flake's `lib` output. Its
source lives in `factories/<id>.nix`.

```nix
mk<Service> = { instance ? null, name ? null, optionPath ? null }:
  { config, lib, ... }:
  {
    options.ojuny.<optionPath> = { ... };
    config = { ... };
  };
```

The factory declares its own option subtree explicitly. A dotted path such as
`media.movies` is written as nested attributes, not as a dynamic attribute path.
The factory `optionPath` parameter and the page token `@optionRoot@` are the
root. The page token `@optionPath@` is the full path including the instance.

- `name` is the service ID used in `ojuny.services`, the page file and the Nix
  module name. It defaults to the module ID for a singleton and
  `<id>_<instance>` for a reusable instance.
- `optionPath` is the dotted Nix attribute path used under `ojuny`. It defaults
  to the module's option path and must match
  `[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)*`.
- `instance` is required for a reusable module and is `null` for a singleton.
- A singleton uses `ojuny.<optionPath>.*`.
- A reusable module uses `ojuny.<optionPath>.<instance>.*`.
- Every backend registers `ojuny.services.<name>`.
- Every backend uses `lib.mkDefault` for user-facing defaults so the installed
  page can override them.

The factory signature is the same for singleton, reusable and prefixed
modules. This keeps duplicate prefixing and reusable instances compatible.

## Installation

`server-modules install`:

1. Reads the manifest.
2. Resolves the repository, module, requirements, duplicate policy and
   dependency graph.
3. Refuses if a required repository is missing or unlocked. The widget also
   refuses a disabled repository.
4. Refuses if the page exists with a different `backendVersion` unless
   `--reinstall` is passed.
5. Installs missing dependency pages in dependency order.
6. Renders the page and writes it under `modules/server/`.
7. Stages the new file with `git add`.
8. Does not enable the service. A single-switch page is set to false. A page
   without one defaults every service off.

`server-modules ensure` is the meta-module operation. It installs missing
member pages and their missing dependencies, and leaves existing pages with a
matching `backendVersion` untouched. It never rewrites a user-edited page
unless the user asks for `reinstall`.

`server-modules reinstall` regenerates the page after confirmation and
overwrites local edits.

`server-modules remove` deletes the page and stages the removal. It refuses
when the page has an enable assignment set to `true`. The user disables the
module and rebuilds first. A page without a single enable assignment requires
`--force`.

No command runs as root. No command commits. No command installs a backend.

## Versioning

Three versions have separate jobs:

- `apiVersion` describes the repository output schema. An incompatible API
  version fails evaluation with a clear assertion.
- `baseContractVersion` describes the base options a repository expects. The
  engine declares the current value. A repository that requires a newer base
  contract fails evaluation.
- `backendVersion` describes a service's option shape. It is recorded in the
  installed page header. `server-modules check` compares it with the locked
  module and reports pages that need regeneration.

A backend option change bumps `backendVersion`. A page with the same version
is never rewritten by install or ensure. A page behind on `backendVersion`
produces a warning during build and a failing `check`, but it does not break
the build until an option change makes evaluation fail.

## Meta-modules

A meta-module is a catalogue bundle. It has no settings page of its own. Its
metadata lists members. Local members are bare IDs. Cross-repository members
use `<repo>:<id>`.

Installing a meta-module uses `ensure`: each member page is installed if
missing, and matching pages are left untouched. `install` on a meta-module runs
the ensure operation. The meta-module has no page, so `reinstall` and `remove`
operate on member pages individually. The preview shows one tab per member page
and one tab for each rendered page. The meta-module's effective required
repositories are the union of its own list and its members' lists.

## Reusable modules

A reusable module declares `reusable: true` and a `defaultInstance`. The
widget requires an instance name. Instance names match
`[a-z][a-z0-9_]*`.

Each instance gets its own page, flake module, option namespace and service
registry entry. The `name` value for an instance defaults to `<id>_<instance>`.
With duplicate prefixing it becomes `<repo>_<id>_<instance>`. The `optionPath`
remains the module's option path. The page file is
`modules/server/<name>.nix` and the Nix module is `server-<name>`.

The proof module is `nginx`:

- `enable`, `serverName`, `listenPort`;
- a `sites` table with `host`, `root` and optional `proxyPass`;
- one `ojuny.services.<name>` entry per instance;
- HTTP only, with public TLS left to Caddy;
- DNS and Caddy generate the route from the registry entry;
- multiple sites per instance;
- separate DNS names require separate instances.

Two instances in one flake are the acceptance case, for example `proxy1` and
`proxy2`.

## Module catalogue CLI

`server-modules` reads the manifest and never clones a repository.

| Command | Purpose |
| --- | --- |
| `list [--repo <name>] [--json]` | List available modules and installed state. |
| `show <repo>:<id> [--json]` | Show metadata, dependencies, requirements and backend version. |
| `render <repo>:<id> [--instance <name>] [--json]` | Print the rendered page without writing it. |
| `install <repo>:<id> [--instance <name>] [--reinstall] [--yes]` | Install a service page. |
| `ensure <repo>:<id>` | Install a meta-module's missing member pages. |
| `reinstall <repo>:<id> [--instance <name>] [--yes]` | Regenerate an installed page. |
| `remove <repo>:<id> [--instance <name>]` | Remove an installed page and stage the removal. |
| `check` | Report orphaned pages, disabled sources, policy drift and backend drift. |
| `new <kind> <id> --repo <path>` | Scaffold a service, reusable or meta module from a template. |

All read commands support `--json`. The CLI refuses to run as root. It writes
inside the flake it was pointed at and stages with `git add`.

## Settings widget

The widget is named `server-modules` and is implemented in both
`nix-settings-gui` and `nix-web-gui`. It is bound to
`ojuny.servermodules = { };` and owns repository configuration, priorities,
duplicate policy and installation.

The widget shows:

- the global enable switch;
- discovered repositories with enable and priority controls;
- the duplicate policy selector;
- available modules grouped by repository;
- metadata, dependencies, required repositories and backend version;
- a large preview area with tabs for each page source and each rendered page;
- installed pages with version state and remove or reinstall actions;
- a warning banner when `server-modules` is not on `PATH`.

Configuration changes use the normal staged save. Install, ensure, reinstall
and remove call the CLI and reload the settings session after the CLI stages
files. A missing CLI disables all actions and shows the installation hint.

The widget descriptor accepts overridable `manifestPath` and `command` fields
for tests. The defaults are `/etc/ojuny/server-modules/inputs.json` and
`server-modules`.

The manifest carries the built repository state. The widget overlays the
current `ojuny.servermodules` values when it lists repositories and resolves a
module, then passes the resolved repository and service ID to the CLI. This
lets an enabled repository be used before the next rebuild. The CLI still
validates that the input is present and locked.

The base page lives in the base repository because the settings scanner only
sees files under the flake root. The option, gate, manifest and CLI come from
the `ojuny-server-modules` input.

## Initial module set

Service modules:

- `nextcloud`
- `office`
- `databases`
- `pihole`
- `monitoring`
- `cve`
- `hydra`
- `nginx`, reusable

Media modules:

- `media-downloads`
- `media-stack`
- `media-movies`
- `media-shows`
- `media-music`
- `media-jellyfin`
- `media-rescan`

Meta-module:

- `media`, bundling the media pages

Dependencies:

- `nextcloud` requires `databases`
- `office` requires `nextcloud`
- `media-downloads`, `media-movies`, `media-shows` and `media-music` require
  `media-stack`
- `media-jellyfin` requires `media-stack`, `media-movies` and `media-shows`
- `media-rescan` requires `media-stack`, `media-movies`, `media-shows` and
  `media-music`
- `media` requires every media page

Every module is disabled by default. Every module registers
`ojuny.services.<name>`. Every module has no `ojuny.backup` reference.

## Trust and security

The flake input is the trust boundary. A module repository cannot be added
through an arbitrary URL field in the widget. The user adds an input, locks the
flake and rebuilds. The widget lists the declared URL, the locked URL and the
locked revision.

Installing a module writes a page file and stages it with `git add`. The page
and backend evaluate with full configuration privileges. The preview never
executes module code. The install confirmation shows:

- the source repository and locked revision;
- the module ID and backend version;
- the dependency and required-repository list;
- the exact files to be written;
- whether an existing page will be overwritten.

The CLI accepts absolute page store paths from the locked manifest and rejects
path traversal, symlinks, non-`.nix` pages, invalid IDs and writes outside
`modules/server/`. It never writes a backend into the base.

## Orphaned pages

If an input is removed while pages installed from it remain, evaluation fails
with an assertion listing each orphaned page and its source input.
`server-modules check` prints the removal commands. Silent deletion is not
allowed.

## Tests and gates

Base repository:

- `nix flake check`;
- `nix run .#check`;
- evaluation with the canonical registry and one additional registry;
- panel authentication;
- Docker engine, VPN, DNS and proxy VM checks;
- install, ensure, reinstall and remove against a writable fixture flake;
- assertion on orphaned pages.

Module repository:

- metadata schema and catalogue freshness;
- `@option` annotations outside list literals;
- page token completeness;
- factory signature and option-path validity;
- duplicate policy and required-repository checks;
- two nginx instances in one fixture;
- install from two repositories;
- version drift checks;
- orphaned page assertion.

GUI repositories:

- widget rendering and configuration save;
- CLI JSON parsing;
- missing-CLI warning;
- preview source and rendered-page tabs;
- install, ensure, reinstall and remove flows;
- minimal build and widget boundary checks;
- browser smoke test for the web widget.

Integration:

- install Nextcloud and two nginx instances;
- assert `ojuny.services`, dnsmasq records, Caddy virtual hosts and firewall
  ports;
- assert Docker containers declared by modules;
- remove a module and confirm the page and route disappear.

## Limits and non-goals

- One server. No high-availability cluster.
- No backup modules and no `ojuny.backup` option.
- No Docker settings page and no Docker container editor in the base.
- No arbitrary module URL entry. The flake input is the registration.
- No repository clone cache. The catalogue reads locked store paths.
- No signature verification.
- No automatic port forwarding for the VPN.
- No silent page rewrites after a priority or policy change.
- No module code execution during preview.
- No module installation without a registered input.
- No backend copying into the base.
- No module option paths that require quoted attribute names.
- No public multi-tenant hosting.
- No automatic migration of installed pages between repositories.

## Documentation

- `ojuny-server-modules/docs/module-contract.md` is authoritative for module
  authors, repository outputs, metadata, factories, page tokens, versions,
  dependencies and meta-modules.
- `ojuny-server-modules/docs/publishing.md` covers the repository layout,
  catalogue generation and CI gates.
- `ojuny-server-modules/docs/versioning.md` covers `apiVersion`,
  `baseContractVersion` and `backendVersion`.
- `ojuny-modular-server/docs/` covers installation, network, services,
  module integration and security.
- `nix-settings-gui` and `nix-web-gui` document the `server-modules` widget.

## Sources

- `ojuny-home-server-template/README.md`
- `ojuny-home-server-template/docs/install.md`
- `ojuny-home-server-template/docs/service-shape.md`
- `ojuny-home-server-template/docs/network.md`
- `ojuny-home-server-template/docs/development.md`
- `ojuny-home-server-template/docs/nix-web-gui-changes.md`
- `ojuny-patches/README.md`
- `ojuny-patches/scripts/gen-catalogue.py`
- `ojuny-cli/src/ojuny-patches-cli/lib/`
- `nix-settings-gui/docs/architecture.md`
- `nix-settings-gui/docs/comment-syntax.md`
- `nix-web-gui/docs/widgets.md`
- `nix-web-gui/docs/api.md`
- `nix-web-gui/docs/limitations.md`
- `ojuny-template/docs/05-settings-gui-limitations.md`
- `ojuny-template/docs/12-flake-module-contract.md`
