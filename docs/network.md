# Network

## Addressing

The Network page controls DHCP or a static IPv4 address, the primary interface,
the top-level local domain, the gateway and the static resolvers. The default
domain is `lan`.

Services are addressed as:

```text
<service-subdomain>.<server-hostname>.<top-level-domain>
```

## DNS

dnsmasq is enabled and owns port 53. It generates:

- one record for the bare server host name;
- one record for every enabled service with `dns.enable = true`;
- one record for every additional reverse-proxy subdomain.

Records point at `ojuny.dns.address` when it is set, otherwise at
`ojuny.network.address`.

In DHCP mode the generated records can go stale because the address can change.
Set a static IPv4 address or set `ojuny.dns.address` explicitly.

Pi-hole is a module, not core. A Pi-hole module must not claim port 53.

## Reverse proxy

Caddy is enabled by default. Every enabled service with `expose = "proxy"` and
`proxy.enable = true` gets an internal virtual host over HTTP. Internal virtual
hosts are LAN-only when `proxy.localOnly` is true.

A service with a public FQDN is served separately. When `ojuny.proxy.tls` is
true, Caddy obtains a certificate automatically. `ojuny.proxy.acmeEmail` is
optional.

The bare server host name redirects to the dashboard when the proxy is on.
`ojuny.proxy.extraHosts` adds subdomains that point at this server and proxy to
a fixed upstream.

## Firewall

The Firewall page controls enablement, trusted interfaces and extra ports.

- A direct service port is opened on the primary interface.
- Proxy services use ports 80 and 443.
- Local services are not opened.
- DNS always opens port 53.
- The VPN opens its UDP port when enabled.

The firewall never opens a proxy-only service port.

## VPN

WireGuard is present and disabled by default. The VPN page controls the
interface, address, listen port, external host, automatic endpoint detection and
additional allowed networks.

The private key material lives outside the flake under
`/var/lib/ojuny/wg-portal` with restrictive permissions. Remote access requires
a forwarded UDP port unless an overlay network is used. The base does not create
a forwarded port.

The VPN portal uses the loopback LDAP directory for login. Users sign in with
their normal account and download client configurations from the portal.
