#!/usr/bin/env bash
set -euo pipefail

CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
binary=${1:-./bazel-bin/rattle_this}
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT

profile=ios-xe-ipv4-default-cef
capture=fixtures/cef/branch-ios-xe.txt
bytes=$(wc -c < "$capture")
checksum=$(sha256sum -- "$capture")
{
    printf 'rattle-cef\t1\t%s\ncapture\t%d\t%s\nview\tcontrol-plane\n' "$profile" "$bytes" "${checksum%% *}"
    printf '%s\n' \
        $'entry\t4\t203.0.113.0/24\tnext-hop\t192.0.2.23\tGigabitEthernet2' \
        $'entry\t5\t203.0.113.0/24\tnext-hop\t192.0.2.23\tGigabitEthernet2' \
        $'entry\t6\t192.0.2.0/24\tattached\t-\tGigabitEthernet2' \
        $'entry\t7\t192.0.2.11/32\treceive\t-\tGigabitEthernet2' \
        $'entry\t8\t198.51.100.17/32\treceive\t-\t-' \
        $'entry\t9\t198.51.100.0/24\tdrop\t-\t-' \
        $'entry\t10\t0.0.0.0/0\tno-route\t-\t-' \
        $'withheld\t11\tinvalid-or-unsupported-entry' \
        $'withheld\t12\tinvalid-or-unsupported-entry' \
        $'withheld\t13\tpagination' \
        $'coverage\tpartial'
} > "$scratch/expected.tsv"
"$binary" inspect-cef "$profile" "$capture" > "$scratch/report.tsv" 2> "$scratch/report.stderr"
cmp -- "$scratch/expected.tsv" "$scratch/report.tsv"
test ! -s "$scratch/report.stderr"

require_rejection() {
    local status=0
    "$binary" inspect-cef "$@" > "$scratch/rejected.tsv" 2> "$scratch/rejected.stderr" || status=$?
    test "$status" -eq 2
    test ! -s "$scratch/rejected.tsv"
    test -s "$scratch/rejected.stderr"
}

sed '1s/$/ vrf docs-lab/' "$capture" > "$scratch/scoped.txt"
require_rejection "$profile" "$scratch/scoped.txt"
sed '$d' "$capture" > "$scratch/damaged.txt"
printf '\0 branch-lab#' >> "$scratch/damaged.txt"
require_rejection "$profile" "$scratch/damaged.txt"
require_rejection ios-xe-ipv4-default "$capture"
