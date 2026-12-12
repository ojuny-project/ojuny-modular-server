# 01 - Base server

## Purpose

`ojuny-modular-server` is a headless NixOS server. It provides the machine,
the web panel, the dashboard, the manual, the theme, local DNS, the reverse
proxy, an access VPN, Docker as an engine, mounts, shares and cache discovery.
Optional services are installed from one or more server-modules repositories.

The base is a forkable flake. A system installs from the Ojuny ISO,
`nix-connect`, or the template preparation apps. The running system projects
the flake path to `/etc/ojuny/flake-path` and sets `OJUNY_REPO_PATH` and
`OJUNY_FLAKE` for the tools that need the installed flake.

## Source and copy rules

The base copies the relevant core from `ojuny-home-server-template` and keeps
the page and backend split. It does not copy the optional service pages, the
backup modules, the extra-daemons page or the Docker page.

Copied categories:

| Category | Source |
| --- | --- |
| Template apps and scripts | `scripts/` from the home-server template |
| Users and identity | `modules/01-users/` |
| Core settings and panel | `modules/02-core/` |
| Storage | `modules/04-storage/` |
| Network | `modules/05-network/` |
| Build cache | `modules/07-build/02-cache.nix` |
| Server host and helper | `modules/09-server/` |
| Backend wiring | `modules/backend/`, excluding backup backends |

The copy removes every `ojuny.backup` option, every backup page and every
backup path from a copied backend.

## Repository layout

```text
ojuny-modular-server/
  DRAFT.md
  README.md
  flake.nix
  flake.lock
  modules/
    01-users/
    02-core/
    04-storage/
    05-network/
    07-build/
    09-server/
    server/
    backend/
  scripts/
  docs/
    design/
    plan/
    install.md
    network.md
    services.md
    module-integration.md
    security.md
    recovery.md
```

`modules/server/` is the install target for module pages. `modules/backend/`
holds the core option declarations, the derived service registry wiring and the
Docker engine configuration.

## Core inventory

### Users and identity

- The primary account page. The install route writes the account name, full
  name, hashed password, shell and SSH keys.
- The service accounts page for non-login accounts used by services.
- The identity backend that declares `ojuny.primaryUser`.
- The loopback OpenLDAP directory generated from the same accounts. It listens
  on `ldap://127.0.0.1:3893` and serves `dc=ojuny,dc=lan`.
- Accounts with a locked password are skipped by the directory.

### Configuration

- Host name, time zone, default locale and console keymap.
- `system.stateVersion`.
- Nix experimental features.
- `ojuny.repoPath`, defaulting to `repos/nix-flake` under the primary user's
  home.
- The projection to `/etc/ojuny/flake-path`.
- The guest agent required by the installer path.

### Web panel

- `nix-web-gui` with PAM login and the allowed group list.
- The panel listener, port, internal subdomain and optional public FQDN.
- The flake path offered to the panel. It defaults to `ojuny.repoPath`.
- The startup page.
- A minimal build with `withOjunyWidgets = false`. The server has no desktop
  widgets. The `server-modules` widget is part of the web GUI product.

### Dashboard

- Glance as the dashboard.
- Internal subdomain and optional public FQDN.
- Titles, links and health checks derived from `ojuny.services`.
- The bare server host name redirects to the dashboard when the proxy is on.

### Manual

- The web manual for this server plus the upstream Ojuny manual.
- The manual subdomain.
- The landing page links to the base documentation and the module contract.

### Theme

- The theme module copied from the home server.
- The panel theme projection from the active palette.
- The theme file served by `nix-web-gui`.

### Packages

- The base command-line tools required by the server and the module CLI:
  `curl`, `git`, `jq`, `nix`, `python3` and the Ojuny tools.
- The extra packages page.
- `ojuny-cli` and the `server-modules` CLI installed system-wide.

### nix-connect

- `nix-connect` enabled by default for LAN device management and SSH access.
- Its information and control ports are derived from the service registry
  rules in the copied networking code.

### CVE module input

- The `nix-cve` flake input and its NixOS module are imported so the CVE
  service module can configure `services.nix-cve`.
- The CVE page remains an optional module. The base does not enable it.

### Server helper

- The password commands of `ojuny-server` used by modules that generate
  service secrets.
- Backup commands are removed.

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
| Global server-modules switch | Enabled |
| Canonical module registry | Enabled |
| Additional module registries | Disabled until enabled in the widget |

## Page and backend split

A page file carries:

- the `@menu` header;
- the user-facing `@option` assignments;
- the page import of the matching backend.

The backend declares the options and owns the derived wiring. Important
settings stay visible on the page. They are not hidden only in the backend.

Annotated options must be direct bindings in a plain attribute set:

```nix
# @option widget = "switch"; label = "Enable example";
ojuny.example.enable = false;
```

An annotation inside `lib.mkMerge`, a list literal, `map`, `forEach`,
`lib.optionalAttrs` or a function body is not supported. The fix is always to
change the module shape, never the scanner.

## Service registry

Every base service and every module backend registers itself in
`ojuny.services`. The registry has these fields:

| Field | Meaning |
| --- | --- |
| `enable` | The service is active. |
| `displayName` | Dashboard label. |
| `description` | Dashboard description. |
| `port` | Service port. Zero means no direct HTTP link. |
| `protocol` | `http`, `https`, `tcp` or `udp`. |
| `hostName` | DNS label without the server host name and domain. |
| `publicHost` | Optional public FQDN served with TLS by Caddy. |
| `expose` | `proxy`, `direct`, `vpn-only` or `local`. |
| `proxy.enable` | Generate a Caddy virtual host. |
| `proxy.localOnly` | Restrict the internal vhost to local CIDRs. |
| `proxy.upstream` | Proxy upstream. Empty uses `http://127.0.0.1:<port>`. |
| `proxy.websockets` | Enable websocket upgrades. |
| `dns.enable` | Generate a local DNS record. |
| `dashboard.enable` | Show the service on the dashboard. |
| `dashboard.category` | Dashboard group. |
| `dashboard.icon` | Optional icon. |
| `health.enable` | Enable the dashboard health check. |
| `health.path` | Health check path. |

The registry has no `backup` field. A module must not add one.

The DNS backend generates:

```text
<hostName>.<server-hostName>.<ojuny.domain>
```

The record points at `ojuny.dns.address` when set, otherwise at
`ojuny.network.address`.

The proxy backend generates the same name as an internal Caddy virtual host
when `expose = "proxy"` and `proxy.enable` is true. A public FQDN is served
separately with TLS.

The firewall backend opens a direct service port on the primary interface when
`expose = "direct"`. Proxy services use ports 80 and 443. Local services are
not opened. DNS always opens port 53. The VPN opens its UDP port when enabled.

## Docker engine

Docker is always on in system mode. The base sets:

- `virtualisation.docker.enable = true`;
- `virtualisation.docker.enableOnBoot = true`;
- a minimal `daemon.json` under the base backend.

The base has no Docker settings page, no container editor and no Docker
widget requirement. A module that needs containers declares its own
`virtualisation.oci-containers` configuration and its own page. The module
backend sets the OCI backend to Docker.

The base does not add the primary user to the `docker` group. Group membership
is root-equivalent and is a deliberate host choice.

## Network

### DNS

- dnsmasq is always enabled and owns port 53.
- `ojuny.domain` defaults to `lan`.
- `ojuny.dns.upstreams` defaults to public resolvers.
- `ojuny.dns.address` overrides the record address.
- A DHCP address produces a warning because generated records can go stale.
- Pi-hole is a module, not core. When a Pi-hole module is installed it must not
  claim port 53.

### Reverse proxy

- Caddy is enabled by default.
- Internal virtual hosts are served over HTTP.
- A public FQDN is served with automatic TLS when `ojuny.proxy.tls` is true.
- `ojuny.proxy.acmeEmail` is optional.
- `ojuny.proxy.extraHosts` adds subdomains that point at this server.
- Internal vhosts are LAN-only by default through `proxy.localOnly`.
- The proxy backend derives every service vhost from `ojuny.services`.

### VPN

- WireGuard is present and disabled by default.
- The VPN page controls interface, address, listen port, external host,
  automatic endpoint detection and additional allowed networks.
- The private key file lives outside the flake with restrictive permissions.
- Remote access requires a forwarded UDP port unless an overlay network is
  used.
- The base does not create a forwarded port.

### Firewall

- The firewall page controls enablement, trusted interfaces and extra ports.
- Service ports derive from the registry.
- The firewall never opens a proxy-only service port.
- The VPN UDP port is opened when the VPN is enabled.

## Storage

- The mounts page manages `fileSystems` and protected mount points.
- The shares page manages NFS exports and SFTP access.
- NFS and SFTP are disabled by default.
- Share groups are created automatically.
- The base does not add storage paths to a backup set because backup is
  excluded.

## Cache discovery

- The cache page wraps `nix-cache-discovery`.
- It is disabled by default.
- It must not start a second cache when another cache is already the primary
  substituter.
- Hydra is a module, not core. It can use the core cache.

## Template applications

The base exposes the regular Ojuny preparation apps:

```console
nix run .#prepare-repo -- --root <path> ...
nix run .#regenerate-hardware -- --root <path> ...
nix run .#setup
nix run .#check
```

`prepare-repo` writes the user, host name, state version, time zone, locale and
keymap into the modules that declare them. `regenerate-hardware` writes the
hardware and bootloader modules and the facter report. `setup` is the
interactive fork path. `check` validates the required modules, the host, Nix
evaluation and the absence of the temporary Ojuny SSH test key.

The base also exposes `generate-hw`, `generate-user` and `create-new-system`
for the setup wrapper.

## Installed module integration

The base imports the canonical engine from the `ojuny-server-modules` input.
The engine provides the option, gate, manifest and CLI. The base provides:

- the `ojuny-server-modules` flake input;
- the engine import in the flake;
- `self.nixosModules.server-modules-engine` in `host-imports`;
- `modules/server/00-page.nix`, the thin settings page;
- `modules/server/`, the install target;
- the `server-modules` CLI in `environment.systemPackages`.

The page is:

```nix
# @option widget = "server-modules"; label = "Server modules"; group = "Modules";
ojuny.servermodules = {
  enable = true;
  repositories.ojuny-server-modules.enable = true;
};
```

The engine imports every installed `server-*` page module. The global switch
controls the manifest and the catalogue. Each page owns its own enable switch,
which controls the service. The page itself is always present so the user can
turn the switch on and off.

## Exclusions

The base does not contain:

- backup modules or `ojuny.backup`;
- extra daemons;
- Nextcloud, Office, Pi-hole, monitoring, CVE, Hydra or the media stack;
- a Docker settings page or container editor;
- an arbitrary module URL field;
- a repository clone cache;
- a second service registry.

## Acceptance criteria

- The flake evaluates on `x86_64-linux`.
- `nix flake check` passes.
- `nix run .#check` passes.
- The panel starts and accepts a PAM login from an allowed group.
- The dashboard starts and lists enabled services.
- dnsmasq resolves every enabled service with a DNS record.
- Caddy reaches every enabled service with `expose = "proxy"`.
- The firewall opens only the ports derived from the registry and the explicit
  extra ports.
- Docker starts with the system daemon and no containers.
- The VPN can be enabled with a key file outside the flake.
- The cache can be enabled without starting a second cache.
- A module page installed under `modules/server/` appears in the panel after a
  session reload.
