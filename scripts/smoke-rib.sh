#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
binary=${1:-./bazel-bin/rattle_this}
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT

profile=ios-xe-ipv4-default
capture=fixtures/rib/branch-ios-xe.txt
bytes=$(wc -c < "$capture")
checksum=$(sha256sum -- "$capture")
{
    printf 'rattle-rib\t1\t%s\ncapture\t%d\t%s\n' "$profile" "$bytes" "${checksum%% *}"
    printf '%s\n' \
        $'route\t9\t9\tS*\t0.0.0.0/0\t1\t0\t192.0.2.1\t-' \
        $'route\t11\t11\tC\t192.0.2.0/24\t-\t-\t-\tGigabitEthernet1' \
        $'route\t12\t12\tL\t192.0.2.9/32\t-\t-\t-\tGigabitEthernet1' \
        $'route\t13\t13\tO-IA\t198.51.100.0/24\t110\t42\t192.0.2.2\tGigabitEthernet1' \
        $'route\t14\t13\tO-IA\t198.51.100.0/24\t110\t42\t192.0.2.3\tGigabitEthernet1' \
        $'withheld\t15\tunsupported-record' \
        $'route\t16\t16\tB\t203.0.113.0/24\t20\t5\t192.0.2.5\t-' \
        $'coverage\tpartial'
} > "$scratch/expected.tsv"

"$binary" inspect-rib "$profile" "$capture" > "$scratch/actual.tsv" 2> "$scratch/actual.err"
cmp -- "$scratch/expected.tsv" "$scratch/actual.tsv"
test ! -s "$scratch/actual.err"

sed '1s/$/ vrf lab/' "$capture" > "$scratch/scoped.txt"
status=0
"$binary" inspect-rib "$profile" "$scratch/scoped.txt" \
    > "$scratch/rejected.tsv" 2> "$scratch/rejected.err" || status=$?
test "$status" -eq 2
test ! -s "$scratch/rejected.tsv"
grep -F 'expected a single unfiltered show ip route capture' "$scratch/rejected.err"
