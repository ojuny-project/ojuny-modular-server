# Services

## Core services

The base enables:

| Service | Purpose |
| --- | --- |
| Web panel | nix-web-gui settings and service control. |
| Dashboard | Glance dashboard with links and health checks. |
| Manual | This server manual and the upstream Ojuny manual. |
| DNS | dnsmasq records for the server and enabled services. |
| Reverse proxy | Caddy virtual hosts derived from the registry. |
| Docker engine | Always-on system daemon, no containers. |
| LDAP | Loopback directory on `ldap://127.0.0.1:3893`. |
| nix-connect | LAN device management and SSH access. |

The base presents and disables:

| Service | Default |
| --- | --- |
| VPN | Disabled |
| Mounts | Disabled |
| Shares | Disabled |
| Cache discovery | Disabled |

## Service registry

Every base service and every module backend registers itself in
`ojuny.services`. The registry drives DNS, the reverse proxy, the firewall, the
dashboard and the health checks. The registry has no backup field.

The fields are:

- `enable`, `displayName`, `description`, `port`, `protocol`, `hostName`,
  `publicHost` and `expose`;
- `proxy.enable`, `proxy.localOnly`, `proxy.upstream` and `proxy.websockets`;
- `dns.enable`;
- `dashboard.enable`, `dashboard.category` and `dashboard.icon`;
- `health.enable` and `health.path`.

`expose` is `proxy`, `direct`, `vpn-only` or `local`.

## Docker

Docker is always on in system mode and starts at boot. The base sets a minimal
daemon configuration and uses Docker as the OCI backend. There is no Docker
page and no container editor. A module that needs containers declares its own
`virtualisation.oci-containers` configuration and its own page.

The base does not add the primary user to the `docker` group. Group membership
is root-equivalent and is a deliberate host choice.

## Cache discovery

The Cache page wraps `nix-cache-discovery`. It is disabled by default. When
enabled it runs as the exclusive cache and does not start a second cache when
another cache is already the primary substituter.

## Storage

The Mounts page manages data filesystems and disk maintenance. The Shares page
manages NFS exports and SFTP access. NFS and SFTP are disabled by default. Share
groups are created automatically from the configured shares.

## Initial module set

Optional services come from module repositories. The canonical repository
provides:

- `nextcloud`, `office`, `databases`, `pihole`, `monitoring`, `cve` and `hydra`;
- the reusable `nginx` module;
- the media pages and the `media` meta-module.

Every module is disabled until its page is installed and enabled.

## Enabling and disabling a service

Enable a core service on its page and rebuild:

```console
sudo nixos-rebuild switch --flake <path>#ojuny
```

Disable a service the same way. The registry removes its DNS record, proxy
route and direct firewall port on the next rebuild. Module pages follow the
same rule.

## Dashboard

The dashboard lists every enabled service with `dashboard.enable = true`. It
groups links by `dashboard.category` and runs a health check for services with
`health.enable = true`.
