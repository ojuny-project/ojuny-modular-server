# Security

## Trust boundary

The flake input is the trust boundary. A module repository is added by editing
`flake.nix` or by using the Flake Inputs page, then running `nix flake lock` and
rebuilding.

The widget does not accept an arbitrary git URL. It displays the declared
repository URL, the locked URL from `flake.lock`, the locked revision and the
flake input name. A declared URL that differs from the locked URL produces a
warning.

## Module privileges

The page and backend evaluate with full configuration privileges. A module can
set any NixOS option, add packages and enable services. Review the page and the
source repository before installing a module.

The preview never executes module code. Installing a page does not enable the
service and does not rebuild the system.

## Install confirmation

The install confirmation shows:

- the source repository and locked revision;
- the module ID and backend version;
- the dependency and required-repository list;
- the exact files to be written;
- whether an existing page will be overwritten.

## Secrets

A page template must not contain a secret. A backend that needs a secret uses an
environment file, a systemd `EnvironmentFile` or a generated secret service. The
page exposes only non-secret settings.

The `ojuny-server` helper manages service secrets under `/var/lib/ojuny` for the
modules that generate them. It refuses to run password commands as a non-root
user except through its own `sudo` path.

## Docker group

The base does not add the primary user to the `docker` group. Docker group
membership is root-equivalent. Add it deliberately on the host if it is needed.

## Firewall

Only the ports derived from the service registry and the explicit extra ports
are opened. Proxy services use ports 80 and 443. Direct service ports open on
the primary interface. Local services are not opened.

## Limits

- No signature verification.
- No arbitrary URL entry.
- No module code execution during preview.
- No backend copy into the base.
- No backup integration.
- No root execution.
