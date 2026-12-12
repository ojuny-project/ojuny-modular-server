#!/usr/bin/env bash
set -euo pipefail

HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT=$(cd "$HERE/../.." && pwd)

MODULES_REPO=${OJUNY_SERVER_MODULES_REPO:-/home/den/repos/ojuny-server-modules}
BASE=${OJUNY_INTEGRATION_WORKDIR:-$(mktemp -d "${TMPDIR:-/tmp}/ojuny-integration.XXXXXX")}
WORK="$BASE/work"
KEEP=${KEEP:-0}

OVERRIDE=(--override-input ojuny-server-modules "path:$MODULES_REPO")

step() {
  printf '\n== %s ==\n' "$*"
}

fail() {
  printf 'FAIL: %s\n' "$*" >&2
  exit 1
}

nix_cmd() {
  nix --extra-experimental-features 'nix-command flakes' "$@"
}

commit_work() {
  local directory=$1
  local message=$2
  git -C "$directory" add -A
  if git -C "$directory" diff --cached --quiet; then
    return 0
  fi
  git -C "$directory" -c user.email=fixture@example.invalid -c user.name=fixture commit -qm "$message"
}

sm() {
  OJUNY_FLAKE="$WORK" \
    "$CLI_STORE/bin/server-modules" --manifest "$WORK/manifest.raw.json" "$@"
}

dump_config() {
  local flake=$1
  local host=$2
  local output=$3
  nix_cmd eval --json "${OVERRIDE[@]}" "$flake#nixosConfigurations.$host.config" --apply '
    config: {
      services = config.ojuny.services;
      dns = config.services.dnsmasq.settings.address;
      networkAddress = config.ojuny.network.address;
      caddy = builtins.attrNames config.services.caddy.virtualHosts;
      firewall = config.networking.firewall;
      glance = config.services.glance.settings;
      panel = config.services.nix-web-gui.enable;
      caddyEnabled = config.services.caddy.enable;
      dnsEnabled = config.services.dnsmasq.enable;
      glanceEnabled = config.services.glance.enable;
      docker = config.virtualisation.docker.enable;
      containers = config.virtualisation.oci-containers.containers;
    }' > "$output"
}

assert_file() {
  test -f "$1" || fail "missing file: $1"
}

assert_no_file() {
  test ! -e "$1" || fail "file still exists: $1"
}

assert_tracked() {
  git -C "$WORK" ls-files --error-unmatch "$1" > /dev/null 2>&1 || fail "not staged in git: $1"
}

assert_header() {
  grep -Fq "# @server-module repo=fixture input=fixture-modules id=$2" "$1" || fail "missing provenance header in $1"
}

assert_parse() {
  nix-instantiate --parse "$1" > /dev/null || fail "rendered page does not parse: $1"
}

cleanup() {
  local status=$?
  if [ "$status" -ne 0 ] || [ "$KEEP" = 1 ]; then
    printf '\nfixture workdir: %s\n' "$BASE" >&2
  else
    rm -rf "$BASE"
  fi
}
trap cleanup EXIT

step "prepare fixture workdir"
mkdir -p "$WORK/base" "$WORK/modules/server" "$WORK/fixture"
cp -R "$ROOT/modules" "$WORK/base/modules"
cp -R "$HERE/fixture-base/fixture/." "$WORK/fixture/"
cp -R "$HERE/fixture-module-repo" "$WORK/fixture-module-repo"
cp "$HERE/fixture-base/flake.nix" "$WORK/flake.nix"
git -C "$WORK" init -q
git -C "$WORK" config user.email fixture@example.invalid
git -C "$WORK" config user.name fixture
commit_work "$WORK" "fixture base"

step "lock fixture inputs"
nix_cmd flake lock "${OVERRIDE[@]}" "$WORK"
commit_work "$WORK" "lock fixture inputs"

step "build the local server-modules package"
CLI_STORE=$(nix_cmd build --no-link --print-out-paths "path:$MODULES_REPO#server-modules")
assert_file "$CLI_STORE/bin/server-modules"

step "evaluate the fixture manifest"
MANIFEST_STORE=$(nix_cmd build --no-link --print-out-paths "${OVERRIDE[@]}" \
  "$WORK#nixosConfigurations.fixture-manifest.config.environment.etc.\"ojuny/server-modules/inputs.json\".source")
cp "$MANIFEST_STORE" "$WORK/manifest.raw.json"
sm list --json > "$WORK/list-initial.json"
python3 "$HERE/assert_integration.py" --manifest "$WORK/manifest.raw.json" \
  || fail "manifest assertions failed"

step "install a fixture service"
sm install fixture:fixture-web --yes
assert_file "$WORK/modules/server/fixture-web.nix"
assert_header "$WORK/modules/server/fixture-web.nix" fixture-web
assert_parse "$WORK/modules/server/fixture-web.nix"
assert_tracked "modules/server/fixture-web.nix"
commit_work "$WORK" "install fixture-web"

step "install the direct fixture service"
sm install fixture:fixture-api --yes
assert_file "$WORK/modules/server/fixture-api.nix"
assert_header "$WORK/modules/server/fixture-api.nix" fixture-api
assert_parse "$WORK/modules/server/fixture-api.nix"
commit_work "$WORK" "install fixture-api"

step "install two reusable instances"
sm install fixture:fixture-proxy --instance alpha --yes
sm install fixture:fixture-proxy --instance beta --yes
assert_file "$WORK/modules/server/fixture-proxy_alpha.nix"
assert_file "$WORK/modules/server/fixture-proxy_beta.nix"
assert_parse "$WORK/modules/server/fixture-proxy_alpha.nix"
assert_parse "$WORK/modules/server/fixture-proxy_beta.nix"
grep -Fq 'optionPath = "fixture.proxy";' "$WORK/modules/server/fixture-proxy_alpha.nix" \
  || fail "alpha page lost the reusable option root"
grep -Fq 'optionPath = "fixture.proxy";' "$WORK/modules/server/fixture-proxy_beta.nix" \
  || fail "beta page lost the reusable option root"
grep -Fq 'instance = "alpha";' "$WORK/modules/server/fixture-proxy_alpha.nix" \
  || fail "alpha page lost its instance"
grep -Fq 'instance = "beta";' "$WORK/modules/server/fixture-proxy_beta.nix" \
  || fail "beta page lost its instance"
grep -Fq 'ojuny.fixture.proxy.alpha.enable' "$WORK/modules/server/fixture-proxy_alpha.nix" \
  || fail "alpha page lost its option namespace"
grep -Fq 'ojuny.fixture.proxy.beta.enable' "$WORK/modules/server/fixture-proxy_beta.nix" \
  || fail "beta page lost its option namespace"
commit_work "$WORK" "install reusable instances"

step "assert the integrated configuration"
dump_config "$WORK" fixture-all "$WORK/config-all.json"
python3 "$HERE/assert_integration.py" --config "$WORK/config-all.json" \
  --expect fixture-web fixture-api fixture-proxy_alpha fixture-proxy_beta \
  || fail "integrated configuration assertions failed"

step "assert the global switch suppresses the manifest while pages stay evaluable"
GATE="$BASE/gate"
cp -a "$WORK" "$GATE"
python3 - "$GATE/modules/server" <<'PY'
import pathlib
import sys

for path in pathlib.Path(sys.argv[1]).glob("fixture-*.nix"):
    text = path.read_text(encoding="utf-8")
    path.write_text(text.replace(".enable = false;", ".enable = true;"), encoding="utf-8")
PY
commit_work "$GATE" "enable fixture pages for the global-switch gate"
if nix_cmd eval --raw "${OVERRIDE[@]}" \
  "$GATE#nixosConfigurations.fixture-modules-off.config.environment.etc.\"ojuny/server-modules/inputs.json\".source" \
  >/dev/null 2>&1; then
  fail "the global switch did not suppress the manifest"
fi
dump_config "$GATE" fixture-modules-off "$WORK/config-off.json"
python3 "$HERE/assert_integration.py" --config "$WORK/config-off.json" \
  --expect fixture-web fixture-api fixture-proxy_alpha fixture-proxy_beta \
  || fail "installed pages were not evaluable with the global switch off"

step "assert the catalogue and check output"
sm list --json > "$WORK/list.json"
check_status=0
sm check --json > "$WORK/check.json" || check_status=$?
python3 "$HERE/assert_integration.py" --catalogue "$WORK/list.json" --check "$WORK/check.json" \
  || fail "catalogue or check assertions failed"
test "$check_status" -eq 0 || fail "server-modules check exited with $check_status"

step "remove a module and assert the derived wiring"
sm remove fixture:fixture-api --yes
assert_no_file "$WORK/modules/server/fixture-api.nix"
commit_work "$WORK" "remove fixture-api"
dump_config "$WORK" fixture-without-api "$WORK/config-removed.json"
python3 "$HERE/assert_integration.py" --config "$WORK/config-removed.json" \
  --expect fixture-web fixture-proxy_alpha fixture-proxy_beta \
  --forbid fixture-api --forbid-host fixture-api --forbid-port 18081 \
  || fail "post-remove assertions failed"

step "ensure the meta-module"
web_before=$(sha256sum "$WORK/modules/server/fixture-web.nix" | cut -d' ' -f1)
sm ensure fixture:fixture-suite --yes
web_after=$(sha256sum "$WORK/modules/server/fixture-web.nix" | cut -d' ' -f1)
test "$web_before" = "$web_after" || fail "ensure rewrote the current fixture-web page"
assert_file "$WORK/modules/server/fixture-api.nix"
commit_work "$WORK" "ensure fixture-suite"
dump_config "$WORK" fixture-all "$WORK/config-ensured.json"
python3 "$HERE/assert_integration.py" --config "$WORK/config-ensured.json" \
  --expect fixture-web fixture-api fixture-proxy_alpha fixture-proxy_beta \
  || fail "post-ensure assertions failed"

step "orphaned page assertion"
ORPHAN="$BASE/orphan"
cp -a "$WORK" "$ORPHAN"
cp "$HERE/fixture-unregistered.nix" "$ORPHAN/fixture-module-repo/flake.nix"
commit_work "$ORPHAN" "unregister the fixture repository"
nix_cmd flake lock "${OVERRIDE[@]}" "$ORPHAN"
commit_work "$ORPHAN" "lock the unregistered fixture repository"
nix_cmd eval --json "${OVERRIDE[@]}" "$ORPHAN#nixosConfigurations.fixture-all.config.assertions" \
  --apply 'assertions: builtins.filter (entry: !entry.assertion) assertions' \
  > "$ORPHAN/assertions.json"
python3 "$HERE/assert_integration.py" --orphan-assertions "$ORPHAN/assertions.json" \
  || fail "orphaned page assertion was not reported"
orphan_status=0
nix_cmd eval --raw "${OVERRIDE[@]}" \
  "$ORPHAN#nixosConfigurations.fixture-all.config.system.build.toplevel.drvPath" \
  > "$ORPHAN/toplevel.out" 2> "$ORPHAN/toplevel.err" || orphan_status=$?
test "$orphan_status" -ne 0 || fail "orphaned page did not fail the system evaluation"
grep -Fq "is orphaned" "$ORPHAN/toplevel.err" || fail "system evaluation failed without the orphaned page assertion"

step "result"
printf 'integration fixture passed\n'
printf 'base commit: %s\n' "$(git -C "$ROOT" rev-parse HEAD)"
printf 'module repository: %s (%s)\n' "$MODULES_REPO" "$(git -C "$MODULES_REPO" rev-parse --short HEAD)"
