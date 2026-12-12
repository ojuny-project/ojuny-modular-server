# 05 - Settings widget

## Purpose

The `server-modules` widget is the settings UI for the module catalogue. It is
implemented in both `nix-settings-gui` and `nix-web-gui`. It configures
repositories, priorities and the duplicate policy, previews modules, and calls
the `server-modules` CLI to install, ensure, reinstall and remove pages.

The widget is specific to the server modules contract. It is not a generic
catalogue widget.

## Binding

The widget is attached to `ojuny.servermodules`:

```nix
# @option widget = "server-modules"; label = "Server modules"; group = "Modules";
ojuny.servermodules = {
  enable = true;
  repositories.ojuny-server-modules.enable = true;
};
```

The assigned value is the full configuration attrset. The widget owns:

- global enable;
- repository enable;
- repository priority;
- duplicate policy;
- install, ensure, reinstall and remove actions.

The engine declares the option schema. The base page sets the default values.
All other repository entries are created by the widget.

## Layout

The panel has four regions.

### 1. Configuration

- Global enable switch.
- Duplicate policy selector: `priority` or `prefix`.
- Repository rows with declared name, flake input name, declared URL, locked
  URL, locked revision, enable switch and priority field.
- A disabled state for repositories that are present but not enabled.
- A warning when the declared URL differs from the locked URL.

### 2. Available modules

- Grouped by repository.
- Filter by name, ID and kind.
- Each row shows name, ID, version, backend version, kind, reusable flag and
  installed state.
- A module with a missing or disabled required repository is shown with the
  reason and a disabled Install action.
- A duplicate that lost under priority mode is not shown.
- A duplicate renamed under prefix mode shows the resolved ID.

### 3. Preview

- Selected module metadata.
- Description, version, backend version, dependencies and required
  repositories.
- Source repository, locked revision and page path.
- A large tabbed area below the metadata.
- For a service module: one tab for the page source and one tab for the
  rendered page.
- For a reusable module: an instance field and the same two tabs.
- For a meta-module: one tab per member page source and one tab per rendered
  member page.
- Read-only source view with line wrapping and syntax highlighting where the
  frontend supports it.

### 4. Installed pages

- One row per installed page.
- Resolved ID, source repository, source revision, backend version and file
  path.
- State: current, stale, disabled source, orphaned, policy drift.
- Actions: reinstall and remove.
- Remove is disabled while the page enable assignment is true.

## Data sources

The widget reads:

1. the manifest at `/etc/ojuny/server-modules/inputs.json`;
2. the current `ojuny.servermodules` value from the settings session;
3. installed pages under `modules/server/`;
4. CLI JSON output for resolution, preview, install and check.

The manifest carries the built repository state. The widget overlays the
current `ojuny.servermodules` values when it lists repositories and resolves a
module. This lets a repository enabled in the current session be used before
the next rebuild. The CLI validates that the input is present and locked.

## State model

### Staged configuration

Global enable, repository enable, priority and duplicate policy are staged
through the normal settings edit path. They are saved with the other settings.
The widget does not write the Nix file directly.

### Immediate file actions

Install, ensure, reinstall and remove call the CLI immediately. The CLI writes
or removes page files and stages them with `git add`. The widget reloads the
settings session after a successful action so the new page appears.

### Conflict handling

If the settings session has staged edits, the widget warns before an install or
remove action. Page file writes and Nix setting saves are separate operations
and must not silently overwrite each other.

## Install flow

1. Select a module.
2. Resolve dependencies and requirements. Missing dependency pages are part of
   the install.
3. If the module is reusable, require an instance name.
4. Show the confirmation:
   - source repository and locked revision;
   - module ID and backend version;
   - dependencies and required repositories;
   - dependency pages and the selected page to be written;
   - whether an existing page will be overwritten.
5. Run `server-modules install` or `ensure` for a meta-module.
6. Reload the session.
7. Show the new page and the next enable step.

The confirmation is required even when the repository is already trusted. The
trust decision is the flake input; the confirmation is for file writes and
overwrites.

## Reinstall and remove

- Reinstall requires a confirmation that names the page and the new backend
  version. Local edits are listed as overwritten.
- Remove requires a confirmation that names the page and the staged removal.
- Remove is refused while the page enable assignment is true.
- A page without a single enable assignment uses the confirmed `--force` path.
- Remove is refused while another installed page depends on the module.
- The widget shows the CLI error unchanged when a command fails.

## Missing CLI

When `server-modules` is not on `PATH`:

- the widget still renders the configuration and the installed pages;
- the catalogue area shows a warning banner;
- all install, ensure, reinstall and remove actions are disabled;
- the banner names the expected command and the base package that provides it;
- no partial action is attempted.

## Descriptor fields

The widget descriptor accepts:

| Field | Default | Meaning |
| --- | --- | --- |
| `manifestPath` | `/etc/ojuny/server-modules/inputs.json` | Manifest path. |
| `command` | `server-modules` | CLI command. |

The fields exist so tests can use a fixture manifest and a fixture command.

## nix-settings-gui changes

- Add `WidgetKind::ServerModules` and parse the string `server-modules`.
- Add `manifest_path` and `command` fields to `OptionSpec`.
- Add `src/widgets/server_modules.rs` for the GTK panel.
- Add the panel to `src/widgets/dispatch.rs`.
- Add the widget to the expression serializer and its test list in
  `src/widgets/nix.rs`.
- Add the option metadata to the scanner and descriptor handling.
- Add `OPTIONS.md` documentation.
- Add tests for:
  - configuration rendering and save;
  - repository enable and priority;
  - duplicate policy;
  - available module list;
  - preview tabs;
  - install with an instance;
  - remove refusal when enabled;
  - missing CLI warning;
  - CLI error display.

The GTK panel runs the CLI as the signed-in user. It passes arguments as an
argument vector and never builds a shell string.

## nix-web-gui changes

- Add the `server-modules` widget name to the frontend widget type union.
- Keep the widget out of `OJUNY_WIDGET_KINDS` so it renders in the minimal
  build.
- Add `frontend/packages/ui/src/lib/controls/ServerModules.svelte`.
- Add the widget to `Control.svelte`.
- Add `engine/src/server_modules.rs`.
- Add RPC methods:
  - `servermodules.list`
  - `servermodules.show`
  - `servermodules.render`
  - `servermodules.install`
  - `servermodules.ensure`
  - `servermodules.reinstall`
  - `servermodules.remove`
  - `servermodules.check`
- Dispatch the methods in `server/src/rpc.rs` and run them in the session
  worker.
- Pass `manifestPath` and `command` from the descriptor.
- Add `docs/widgets.md`, `docs/parity.md` and `docs/api.md` entries.
- Add boundary, minimal-build and UI smoke coverage.

The web worker runs the CLI as the signed-in account. It never runs the CLI in
the root parent. The CLI writes to the flake owned by that account and stages
with `git add`.

## CLI JSON contract

The widget consumes the `--json` output from `04-catalogue-cli.md`.

A missing CLI, a non-zero exit and malformed JSON are separate error states:

- missing CLI: warning banner, actions disabled;
- non-zero exit: error banner with the CLI message and exit code;
- malformed JSON: error banner with the parse failure and the first line of
  output.

The widget never guesses a module state from partial output.

## Tests

Both GUI test suites must cover:

- a fixture manifest with two repositories;
- priority and prefix duplicate resolution;
- a disabled repository;
- a missing required repository;
- an installed page with a matching backend version;
- an installed page with a stale backend version;
- a meta-module preview with multiple tabs;
- a reusable module instance;
- a missing CLI;
- a CLI failure with a non-zero exit;
- a page removal refusal while enabled.

The web suite also covers the RPC boundary and the browser smoke flow.

## Limits

- No repository clone or sync action.
- No arbitrary URL field.
- No module authoring in the base panel.
- No direct Nix file writes for install or remove.
- No root execution.
- No silent overwrite.
- No fallback that pretends the CLI succeeded.
