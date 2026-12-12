# 03 - Module authoring

## Purpose

This document defines the repository layout, metadata, page template, factory
contract and publishing gates for a server-modules repository. The canonical
copy of this contract lives in `ojuny-server-modules/docs/`. The design copy
here is normative for implementation.

## Repository layout

```text
<repository>/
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
  engine/
    server-modules.nix
    manifest.nix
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

`lib/mk-repository.nix` is the canonical helper. `factories/<id>.nix` contains
the backend factory source. `modules/<id>/page.nix` is the frontend template.
`modules/<id>/metadata.json` is the machine-readable contract.
`modules/<id>/README.md` is the human documentation.

## Flake output

```nix
{
  outputs = { self, inputs, ... }:
    let
      mkRepository = import ./lib/mk-repository.nix;
      metadata = /* parsed metadata files */;
      modules = /* attrs from metadata and page paths */;
    in
    {
      lib = {
        inherit mkRepository;
        mkNextcloud = import ./factories/nextcloud.nix;
        mkNginx = import ./factories/nginx.nix;
      };

      serverModules.repository.<name> = mkRepository {
        name = "<name>";
        url = "<declared url>";
        apiVersion = 1;
        baseContractVersion = 1;
        inherit modules;
      };
    };
}
```

The repository flake parses every `metadata.json` and resolves the `page` field
to a path under the repository. It exposes the parsed result through
`serverModules.repository.<name>.modules`.

## Metadata schema

`metadata.json` is JSON. A service module has these fields:

| Field | Type | Required | Meaning |
| --- | --- | --- | --- |
| `schemaVersion` | integer | yes | Metadata schema version. Currently 1. |
| `id` | string | yes | Module ID. Matches `[a-z][a-z0-9-]*`. |
| `name` | string | yes | Display name. |
| `description` | string | yes | More than one word. |
| `version` | integer | yes | Catalogue version. |
| `backendVersion` | integer | yes | Option-shape version. |
| `kind` | string | yes | `service`, `reusable` or `meta`. |
| `factory` | string | service, reusable | Factory attribute under `lib`. |
| `optionPath` | string | service, reusable | Dotted Nix option path. |
| `page` | string | service, reusable | Relative page path. |
| `dependencies` | array of strings | yes | Local IDs or `<repo>:<id>`. |
| `requiresRepositories` | array of strings | yes | Repository names that must be present and locked. |
| `reusable` | boolean | service, reusable | Whether multiple instances are allowed. |
| `defaultInstance` | string or null | reusable | Suggested first instance. |
| `members` | array of strings | meta | Local IDs or `<repo>:<id>`. |

`optionPath` must match `[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)*`. It is the
dotted path used under `ojuny`. It may differ from `id` when the module ID
contains a hyphen or when a service family shares a root.

`reusable` must be false for `kind = "service"` and `kind = "meta"`. It must be
true for `kind = "reusable"`.

Service IDs may contain hyphens. Option names may not.

## Service metadata example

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

## Reusable metadata example

```json
{
  "schemaVersion": 1,
  "id": "nginx",
  "name": "Nginx",
  "description": "Reusable local web server for static sites and upstreams.",
  "version": 1,
  "backendVersion": 1,
  "kind": "reusable",
  "factory": "mkNginx",
  "optionPath": "nginx",
  "page": "modules/nginx/page.nix",
  "dependencies": [],
  "requiresRepositories": ["ojuny-server-modules"],
  "reusable": true,
  "defaultInstance": "proxy1"
}
```

## Meta metadata example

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

A meta-module has no `factory`, `optionPath`, `page`, `reusable` or
`defaultInstance`. It also has no page to install, reinstall or remove.
`install` and `ensure` install its members. `reinstall` and `remove` operate on
the member pages individually.

## Page template

A page template is a text file with substitution tokens. The CLI renders it
into `modules/server/<name>.nix`. The rendered file must be valid Nix.

Required tokens:

| Token | Value |
| --- | --- |
| `@input@` | Flake input name. |
| `@repo@` | Declared repository name. |
| `@id@` | Module ID. |
| `@rev@` | Locked input revision. |
| `@backendVersion@` | Module backend version. |
| `@factory@` | Factory attribute name. |
| `@moduleName@` | Installed flake module name. |
| `@name@` | Resolved service ID. |
| `@optionRoot@` | Root option path under `ojuny`, without the instance. |
| `@optionPath@` | Full option path under `ojuny`, including the instance. |
| `@instance@` | Instance name, or `null`, for an unquoted argument. |
| `@instanceName@` | Instance name for a quoted string, or an empty string. |

The renderer escapes values for Nix strings and rejects missing tokens.

Required structure:

```nix
# @server-module repo=@repo@ input=@input@ id=@id@ rev=@rev@ backendVersion=@backendVersion@

{ inputs, ... }:
{
  flake.modules.nixos.@moduleName@ = {
    imports = [
      (inputs.@input@.lib.@factory@ {
        name = "@name@";
        optionPath = "@optionRoot@";
        instance = @instance@;
      })
    ];

    config = {
      # @option widget = "switch"; label = "Enable @name@"; group = "Service";
      ojuny.@optionPath@.enable = false;
    };
  };
}
```

The page must keep every `@option` assignment in a plain attribute set. The
page may add user-facing settings, but it must not declare options. Options are
declared by the factory.

This is the standard single-switch service shape. A page for a service family
may omit a single enable assignment and expose one switch per service. In that
case every service must still default to off. The page header is not a scanner
marker. It is read by `server-modules check`. The scanner ignores unknown
comments.

### Service and reusable page differences

- A singleton page uses `name = "<id>"` and
  `instance = null`.
- A reusable page uses `name = "<id>_<instance>"` by default and
  `instance = "<instance>"`.
- A prefixed page uses `<repo>_<id>` or `<repo>_<id>_<instance>` for `name`.

The page template does not need to know the policy. The CLI supplies the
resolved values.

## Factory contract

A factory source file returns a function:

```nix
{ instance ? null, name ? null, optionPath ? null }:
{ config, lib, ... }:
let
  cfg = config.ojuny.nextcloud;
in
{
  options.ojuny.nextcloud = { ... };

  config = {
    # service wiring
  };
}
```

Rules:

- `name` defaults to `<id>` for a singleton and `<id>_<instance>` for a
  reusable instance. The factory validates the final value.
- `optionPath` defaults to the metadata option path. It must match
  `[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)*`.
- `instance` is required when `reusable` is true and must be `null` otherwise.
- The option path is `ojuny.<optionPath>` for a singleton and
  `ojuny.<optionPath>.<instance>` for a reusable instance.
- Every factory registers `ojuny.services.<name>`.
- Every user-facing default uses `lib.mkDefault`.
- The factory must not declare `ojuny.backup` or any backup path.
- The factory must not depend on a Docker page or a Docker container editor.
  It configures its own containers when it needs them.
- The factory must not assume a backend is copied into the base.

The factory is exposed as `lib.<factory>`.

### Nested option paths

A service family can share a root. `media-stack` uses
`optionPath = "media"` and declares `options.ojuny.media`. `media-movies` uses
`optionPath = "media.movies"` and declares `options.ojuny.media.movies`. The
`media-movies` page depends on `media-stack`, so the shared root exists.
`media-jellyfin` depends on `media-stack`, `media-movies` and `media-shows`.
`media-rescan` depends on `media-stack`, `media-movies`, `media-shows` and
`media-music`.

The factory declares its nested attributes explicitly. The CLI uses the root
`optionPath` for validation and the full `@optionPath@` for the page prefix. It
does not build a dynamic Nix attribute path from the string.

The factory `optionPath` parameter and the page token `@optionRoot@` are the
root. The page token `@optionPath@` is the full path after the CLI appends the
instance. The CLI passes the root to the factory and the full path to the page
renderer.

In prefix mode the option path root is prefixed too. A colliding
`media.movies` becomes `acme_media.movies`. The factory receives the overridden
`optionPath` and declares the prefixed root.

## Registry requirements

A backend registers:

```nix
ojuny.services.<name> = {
  enable = true;
  displayName = "Example";
  description = "Example service";
  port = 4321;
  protocol = "http";
  hostName = "example";
  expose = "proxy";
  dashboard.category = "Services";
};
```

The registry fields are defined in `01-base-server.md`. The backend may add
proxy, DNS, dashboard and health fields. It must not add a backup field.

## Dependencies

`dependencies` is a list of service IDs. A local dependency is a bare ID. A
cross-repository dependency is `<repo>:<id>`.

- A dependency must exist in the resolved catalogue.
- A dependency that is not in the resolved catalogue fails install.
- A missing dependency page is installed automatically.
- A cycle fails install.
- A meta-module's `members` use the same reference syntax.
- A dependency does not install a repository. `requiresRepositories` does that.

## Required repositories

`requiresRepositories` names repositories that must be present and locked. A
module that imports a factory from another repository must list that
repository. The widget also requires the repository to be enabled in the
current configuration.

## Templates

The canonical repository ships three templates:

- `templates/service`: one service page and one factory.
- `templates/reusable`: one reusable page, one factory and an instance example.
- `templates/meta`: a metadata-only bundle with a member list.

`server-modules new <kind> <id> --repo <path>` creates:

- `modules/<id>/metadata.json`;
- `modules/<id>/README.md`;
- `modules/<id>/page.nix` for a service or reusable module;
- `factories/<id>.nix` for a service or reusable module;
- a catalogue entry by running the generator.

The command validates the id and the target repository path before writing.

## Catalogue generator

`scripts/gen-catalogue.py` reads every `modules/<id>/metadata.json` and writes
`CATALOGUE.md`.

The generator fails when:

- a required field is missing;
- the id does not match the directory;
- the description is empty or one word;
- a module has an invalid kind;
- a service module has no page or factory;
- a meta-module has no members;
- a module ID appears twice;
- the generated catalogue differs from the committed file.

The catalogue lists ID, name, kind, version, backend version, dependencies and
required repositories.

## Publishing flow

1. Create the module from a template.
2. Write metadata and README.
3. Implement the factory and page.
4. Run `python3 scripts/gen-catalogue.py`.
5. Run `nix flake check`.
6. Commit the metadata, page, factory, README and regenerated catalogue.
7. Add the repository as a flake input on a base server.
8. Lock the flake, rebuild and enable the repository in the widget.

## CI gates

The module repository must check:

- repository output schema and `mkRepository` validation;
- metadata schema and field types;
- catalogue freshness;
- `@option` annotations outside list literals;
- page token completeness;
- page header format;
- factory signature and option-path validity;
- no `ojuny.backup` or backup path;
- duplicate module IDs;
- local dependency and member resolution;
- required repository name syntax;
- no absolute or traversing page paths;
- README presence;
- `nix flake check` on the repository;
- template checks for service, reusable and meta modules.

## Documentation

Each module has a `README.md` with:

- what the service does;
- required repositories;
- dependencies;
- install and enable steps;
- exposed ports and DNS name;
- data paths;
- secrets handling;
- removal steps;
- known limits.

The repository-level `docs/module-contract.md` is the authoritative author
contract. `docs/publishing.md` covers the flow and gates.
`docs/versioning.md` covers the three version numbers.

## Limits

- No backend copy into the base.
- No dynamic or quoted option attribute names.
- No arbitrary URL in the page.
- No module code execution during install.
- No automatic page migration after a policy change.
- No backup integration.
- No Docker page dependency.
