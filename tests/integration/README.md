# Integration fixture

This directory holds the cross-repository integration fixture for
`ojuny-modular-server`. It builds a writable base flake, adds a fixture module
repository, generates the manifest from the base engine and runs the install,
ensure, remove and orphaned-page flows through the local `server-modules` CLI
package.

## Layout

| Path | Purpose |
| --- | --- |
| `run.sh` | Main gate runner. Builds the fixture, runs the lifecycle and writes the evidence to a temporary workdir. |
| `fixture-base/flake.nix` | Fixture base flake. Imports the copied base modules, the installed pages and the fixture overlay. |
| `fixture-base/fixture/default.nix` | Fixture-only hosts and service enablement overlay. |
| `fixture-module-repo/` | Fixture module repository. Exposes `serverModules.repository.fixture` with a service, a direct service, a reusable service and a meta-module. |
| `fixture-unregistered.nix` | Variant flake used to unregister the fixture repository for the orphaned-page assertion. |
| `fixture-cli` | Manifest normalizer and wrapper around the local `server-modules` package. |
| `assert_integration.py` | Assertions for the manifest, catalogue, check output, integrated configuration and orphaned-page assertion. |

## Run

```console
./tests/integration/run.sh
```

Environment:

| Variable | Default | Meaning |
| --- | --- | --- |
| `OJUNY_SERVER_MODULES_REPO` | `/home/den/repos/ojuny-server-modules` | Local canonical module repository, passed as `--override-input ojuny-server-modules path:<value>`. |
| `OJUNY_INTEGRATION_WORKDIR` | new `mktemp` directory | Parent directory for the writable fixture. |
| `KEEP` | `0` | Set to `1` to keep the workdir on success. The workdir is always kept on failure and printed. |

The runner copies `modules/` from this repository into the workdir, copies the
fixture module repository and the overlay, initialises git, locks the inputs,
builds the local `server-modules` package, evaluates the manifest from
`nixosConfigurations.fixture-manifest.config.environment.etc."ojuny/server-modules/inputs.json".source`
and then runs the lifecycle.

## Flows

1. Install `fixture:fixture-web`.
2. Install `fixture:fixture-api`.
3. Install `fixture:fixture-proxy` twice, as `alpha` and `beta`.
4. Evaluate `fixture-all` and assert:
   - `ojuny.services` entries and enablement;
   - dnsmasq records for every service;
   - Caddy virtual hosts for proxy services;
   - the direct firewall port on the primary interface;
   - global ports 53, 80 and 443;
   - dashboard listing and Docker engine state with no containers;
   - the panel, Caddy, dnsmasq and Glance services are enabled.
5. Assert the catalogue JSON and `check` JSON.
6. Evaluate `fixture-modules-off` with `ojuny.servermodules.enable = false` and
   assert the manifest is suppressed while the installed pages remain
   evaluable and their services remain registered.
7. Remove `fixture:fixture-api`, evaluate `fixture-without-api` and assert the
   service, DNS record, proxy route and direct firewall port are gone.
8. Run `ensure fixture:fixture-suite` and assert the missing member page is
   installed while the current page is not rewritten.
9. Point the fixture input at an unregistered copy of the repository and assert
   the engine reports the orphaned page assertion and the system evaluation
   fails.

## Path inputs and page store paths

The fixture uses a path input for local evaluation. The engine records the
path as `lockedUrl` and uses the lock hash or `local` as `rev`, so the CLI does
not need a normalization wrapper.

The engine records each page as an absolute store path. The CLI accepts a page
template under the registered repository or under `/nix/store`, and still
rejects paths outside both, symlinks, non-`.nix` files and writes outside
`modules/server/`.

## Global switch

Installed pages are imported unconditionally. The global
`ojuny.servermodules.enable` switch controls the manifest and the catalogue. It
does not hide installed pages, because their options must remain declared. Each
page owns its own service enable switch. The fixture asserts both sides of that
contract.

## VM gate

The evaluation gate covers the panel, dnsmasq, Caddy, the dashboard and the
Docker engine wiring. A full NixOS VM test (PAM login, DNS resolution, proxy
reachability, firewall behaviour, Docker daemon) is not run by `run.sh`: it
requires a full system image build and an automated test driver. `/dev/kvm` is
available in the integration environment, so the gate is runnable with a NixOS
test definition that imports `fixture-all`; it is not part of this fixture run.
