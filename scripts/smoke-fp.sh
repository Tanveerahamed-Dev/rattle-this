#!/usr/bin/env bash
set -euo pipefail

CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
binary=${1:-./bazel-bin/rattle_this}
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT

profile=ios-xe-ipv4-esp-fp-detail
capture=fixtures/fp/branch-ios-xe.txt
bytes=$(wc -c < "$capture")
checksum=$(sha256sum -- "$capture")
{
    printf 'rattle-fp\t1\t%s\ncapture\t%d\t%s\nview\tesp-forwarding-manager\nvrf\tunknown\n' \
        "$profile" "$bytes" "${checksum%% *}"
    printf '%s\n' \
        $'entry\t4\t203.0.113.0/24\tOBJ_ADJACENCY\t0x20\t18\t5\tInternal adjacency\t6\t148\t0x123a\tcreated' \
        $'entry\t7\t203.0.113.0/24\tOBJ_ADJ_DROP\t0\t19\t8\tChanged observation\t-\t-\t-\tunknown' \
        $'withheld\t9\tpagination' \
        $'withheld\t10\tinvalid-or-unsupported-entry' \
        $'entry\t11\t198.51.100.0/24\tOBJ_LOADBALANCE\t35\t20\t12\tMultipath\t-\t-\t-\tunknown' \
        $'withheld\t13\tinvalid-or-unsupported-entry' \
        $'entry\t14\t192.0.2.9/32\tOBJ_ADJ_RECEIVE\t3\t21\t-\t-\t-\t-\t-\tunknown' \
        $'coverage\tpartial'
} > "$scratch/expected.tsv"
"$binary" inspect-fp "$profile" "$capture" > "$scratch/report.tsv" 2> "$scratch/report.stderr"
cmp -- "$scratch/expected.tsv" "$scratch/report.tsv"
test ! -s "$scratch/report.stderr"

require_rejection() {
    local status=0
    "$binary" inspect-fp "$profile" "$1" > "$scratch/rejected.tsv" 2> "$scratch/rejected.stderr" || status=$?
    test "$status" -eq 2
    test ! -s "$scratch/rejected.tsv"
    test -s "$scratch/rejected.stderr"
}

sed '1s/ip fp active/ip rp active/' "$capture" > "$scratch/rp.txt"
require_rejection "$scratch/rp.txt"
sed '1d' "$capture" > "$scratch/no-echo.txt"
require_rejection "$scratch/no-echo.txt"
sed '$d' "$capture" > "$scratch/damaged.txt"
printf '\0 branch-esp#' >> "$scratch/damaged.txt"
require_rejection "$scratch/damaged.txt"
{
    printf '%s\n' '192.0.2.1/32-#show platform software ip fp active cef detail' 'Forwarding Table'
    printf '\033[31m192.0.2.1/32->\033[0m\n'
} > "$scratch/styled-prompt.txt"
require_rejection "$scratch/styled-prompt.txt"
