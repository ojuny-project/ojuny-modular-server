#!/usr/bin/env python3
"""Assertions for the integration fixture output."""

import argparse
import json
import sys

DOMAIN = "lan"

failures = []


def load(path):
    with open(path, encoding="utf-8") as handle:
        return json.load(handle)


def check(condition, message):
    if not condition:
        failures.append(message)


def config_checks(dump, expected, forbidden, forbidden_hosts, forbidden_ports):
    services = dump["services"]
    address = dump["networkAddress"]
    for name in expected:
        check(name in services, f"service {name} is missing from ojuny.services")
        if name not in services:
            continue
        service = services[name]
        check(service["enable"] is True, f"service {name} is not enabled")
        fqdn = f"{service['hostName']}.ojuny.{DOMAIN}"
        record = f"/{fqdn}/{address}"
        check(record in dump["dns"], f"dnsmasq record missing: {record}")
        if service["expose"] == "proxy":
            check(fqdn in dump["caddy"], f"caddy virtual host missing: {fqdn}")
        if service["expose"] == "direct" and service["port"] > 0:
            ports = dump["firewall"]["interfaces"].get("eth0", {}).get("allowedTCPPorts", [])
            check(service["port"] in ports, f"firewall interface eth0 does not open {service['port']} for {name}")
        if service["dashboard"]["enable"]:
            check(
                service["displayName"] in json.dumps(dump["glance"]),
                f"dashboard does not list {service['displayName']}",
            )
    for name in forbidden:
        check(name not in services, f"service {name} is still registered")
    for host in forbidden_hosts:
        fqdn = f"{host}.ojuny.{DOMAIN}"
        check(fqdn not in dump["caddy"], f"caddy virtual host remains: {fqdn}")
        check(
            not any(entry.startswith(f"/{fqdn}/") for entry in dump["dns"]),
            f"dnsmasq record remains: {fqdn}",
        )
    for port in forbidden_ports:
        ports = dump["firewall"]["interfaces"].get("eth0", {}).get("allowedTCPPorts", [])
        check(port not in ports, f"firewall interface eth0 still opens {port}")
    for port in (53, 80, 443):
        check(port in dump["firewall"]["allowedTCPPorts"], f"firewall does not open global port {port}")
    check(dump["panel"] is True, "services.nix-web-gui is not enabled")
    check(dump["caddyEnabled"] is True, "services.caddy is not enabled")
    check(dump["dnsEnabled"] is True, "services.dnsmasq is not enabled")
    check(dump["glanceEnabled"] is True, "services.glance is not enabled")
    check(dump["docker"] is True, "virtualisation.docker is not enabled")
    check(dump["containers"] == {}, f"modules declared Docker containers: {dump['containers']}")


def manifest_checks(manifest):
    check(manifest.get("schemaVersion") == 1, "manifest schemaVersion is not 1")
    check(manifest.get("apiVersion") == 1, "manifest apiVersion is not 1")
    check(manifest.get("baseContractVersion") == 1, "manifest baseContractVersion is not 1")
    check(manifest.get("duplicatePolicy") == "priority", "manifest duplicatePolicy is not priority")
    repositories = {entry["name"]: entry for entry in manifest.get("repositories", [])}
    for name in ("ojuny-server-modules", "fixture"):
        check(name in repositories, f"manifest repository missing: {name}")
        if name not in repositories:
            continue
        check(repositories[name]["enabled"] is True, f"manifest repository is not enabled: {name}")
        check(bool(repositories[name]["lockedUrl"]), f"manifest repository has no lockedUrl: {name}")
        check(bool(repositories[name]["rev"]), f"manifest repository has no rev: {name}")
    modules = {(entry["repo"], entry["id"]): entry for entry in manifest.get("modules", [])}
    expected_kinds = {
        ("fixture", "fixture-web"): "service",
        ("fixture", "fixture-api"): "service",
        ("fixture", "fixture-proxy"): "reusable",
        ("fixture", "fixture-suite"): "meta",
    }
    for key, kind in expected_kinds.items():
        check(key in modules, f"manifest module missing: {key[0]}:{key[1]}")
        if key not in modules:
            continue
        module = modules[key]
        check(module["kind"] == kind, f"manifest module {key[1]} kind is {module['kind']}, expected {kind}")
        if kind == "meta":
            check(bool(module.get("members")), f"manifest meta-module has no members: {key[1]}")
        else:
            check(bool(module.get("page")), f"manifest module has no page: {key[1]}")
            check(bool(module.get("factory")), f"manifest module has no factory: {key[1]}")
    proxy = modules.get(("fixture", "fixture-proxy"), {})
    check(proxy.get("reusable") is True, "fixture-proxy is not reusable in the manifest")
    check(proxy.get("defaultInstance") == "default", "fixture-proxy defaultInstance is not default")


def catalogue_checks(catalogue):
    check(catalogue.get("duplicatePolicy") == "priority", "catalogue duplicatePolicy is not priority")
    modules = {(entry["repo"], entry["id"]): entry for entry in catalogue.get("modules", [])}
    for module_id in ("fixture-web", "fixture-api", "fixture-proxy", "fixture-suite"):
        check(("fixture", module_id) in modules, f"catalogue module missing: fixture:{module_id}")
    check(modules.get(("fixture", "fixture-web"), {}).get("installed") is True, "fixture-web is not installed")
    check(modules.get(("fixture", "fixture-api"), {}).get("installed") is True, "fixture-api is not installed")
    check(modules.get(("fixture", "fixture-suite"), {}).get("kind") == "meta", "fixture-suite is not a meta-module")
    check(modules.get(("fixture", "fixture-proxy"), {}).get("reusable") is True, "fixture-proxy is not reusable")


def report_checks(report):
    check(report.get("errors") == 0, f"server-modules check reports {report.get('errors')} error(s)")
    for entry in report.get("reports", []):
        check(entry.get("severity") != "error", f"server-modules check error: {entry.get('message')}")


def orphan_checks(assertions):
    orphaned = [
        entry
        for entry in assertions
        if entry.get("assertion") is False and "is orphaned" in entry.get("message", "")
    ]
    check(bool(orphaned), "no orphaned page assertion was produced")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--config", default=None)
    parser.add_argument("--expect", nargs="*", default=[])
    parser.add_argument("--forbid", nargs="*", default=[])
    parser.add_argument("--forbid-host", nargs="*", default=[])
    parser.add_argument("--forbid-port", nargs="*", type=int, default=[])
    parser.add_argument("--manifest", default=None)
    parser.add_argument("--catalogue", default=None)
    parser.add_argument("--check", default=None)
    parser.add_argument("--orphan-assertions", default=None)
    arguments = parser.parse_args()

    if arguments.config:
        config_checks(
            load(arguments.config),
            arguments.expect,
            arguments.forbid,
            arguments.forbid_host,
            arguments.forbid_port,
        )
    if arguments.manifest:
        manifest_checks(load(arguments.manifest))
    if arguments.catalogue:
        catalogue_checks(load(arguments.catalogue))
    if arguments.check:
        report_checks(load(arguments.check))
    if arguments.orphan_assertions:
        orphan_checks(load(arguments.orphan_assertions))

    if failures:
        for failure in failures:
            print(f"FAIL: {failure}", file=sys.stderr)
        return 1
    print("assertions passed")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
