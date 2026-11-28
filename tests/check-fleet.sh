#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
export MOCK_LOG="$tmp/log" PATH="$tmp:$PATH"
tee "$tmp/nix" >/dev/null <<'MOCK'
#!/usr/bin/env bash
set -eu
if [[ $3 == --file ]]; then
  printf '%s\n' 'jam nixosConfigurations.jam.config.system.build.toplevel.drvPath' \
    'ATGRZMBP43 darwinConfigurations.ATGRZMBP43.system.drvPath' \
    'thistle darwinConfigurations.thistle.system.drvPath'
else
  attr=${!#}
  printf '%s\n' "${attr#*#}" >> "$MOCK_LOG"
  [[ $attr != *".${MOCK_FAIL:-none}."* ]] || exit 1
  printf '%s\n' /nix/store/fixture.drv
fi
MOCK
chmod +x "$tmp/nix"

expect_exit() {
  local expected=$1 actual=0
  shift
  "$root/bin/check-fleet" "$@" >"$tmp/out" 2>"$tmp/err" || actual=$?
  [[ $actual == "$expected" ]]
}

: > "$MOCK_LOG"
expect_exit 0 --help
expect_exit 2 --host
expect_exit 2 --host --help
expect_exit 2 --host jam extra
expect_exit 2 --unknown
expect_exit 2 --host purple
grep -q 'Unknown or inactive host: purple' "$tmp/err"
[[ ! -s $MOCK_LOG ]]

expect_exit 0 --host jam
[[ $(< "$MOCK_LOG") == nixosConfigurations.jam.config.system.build.toplevel.drvPath ]]
: > "$MOCK_LOG"
expect_exit 0 --host thistle
[[ $(< "$MOCK_LOG") == darwinConfigurations.thistle.system.drvPath ]]
: > "$MOCK_LOG"
MOCK_FAIL=jam expect_exit 1
[[ $(wc -l < "$MOCK_LOG") -eq 3 ]]
grep -q '^FAIL  jam$' "$tmp/err"
grep -q '^PASS  thistle ' "$tmp/out"
printf 'check-fleet tests passed\n'
