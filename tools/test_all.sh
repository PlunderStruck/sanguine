#!/usr/bin/env bash
# Runs every test. A few that throw random bytes at a reader run only in Blood's virtual machine, so those follow in a second run.
set -uo pipefail
cd "$(dirname "$0")/.."
log=$(mktemp)
trap 'rm -f "$log"' EXIT
blood test --release --timeout=1500 --all-reaching > "$log" 2>&1
grep -B2 -A4 'fail cases\|timeout cases\|^error' "$log"
tail -n 1 "$log"
grep -q '^\(ok \)\{0,1\}listed=.* failed=0 ' "$log" || exit 1
names=()
while IFS= read -r name; do names+=("$name"); done < <(sed -n 's/^refused \(.*\): \(tape, search and trace require VM\|the test runs VM fibers\).*/\1/p' "$log")
# Anything else that was refused is a mistake.
[ "$(grep -c '^refused ' "$log")" = "${#names[@]}" ] || { grep '^refused ' "$log" | grep -v ' VM '; exit 1; }
[ "${#names[@]}" = 0 ] || blood test --engine vm --timeout=600 "${names[@]}" | tail -n 5
