#!/usr/bin/env bash
set -euo pipefail

CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
binary=${1:-./bazel-bin/rattle_this}
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT

profile=ios-xe-ipv4-qfp-prefix-exact
capture=fixtures/qfp/branch-ios-xe.txt
bytes=$(wc -c < "$capture")
checksum=$(sha256sum -- "$capture")
{
    printf 'rattle-qfp\t1\t%s\ncapture\t%d\t%s\n' "$profile" "$bytes" "${checksum%% *}"
    printf '%s\n' \
        $'view\tqfp-active' \
        $'query-scope\tipv4\tglobal' \
        $'prompt\tlab-qfp' \
        $'query\t1\t198.51.100.0/24' \
        $'leaf\t3\t4\t7\t8\t198.51.100.0/24\tABCD0123\t00112233\tdeadBEEF\t014200aa' \
        $'device\tunknown' \
        $'instance\tunknown' \
        $'acquired\tunknown' \
        $'adjacency\tunknown' \
        $'coverage\tpartial'
} > "$scratch/expected.tsv"
"$binary" inspect-qfp "$profile" "$capture" > "$scratch/report.tsv" 2> "$scratch/report.stderr"
cmp -- "$scratch/expected.tsv" "$scratch/report.tsv"
test ! -s "$scratch/report.stderr"

require_rejection() {
    local status=0
    "$binary" inspect-qfp "$profile" "$1" > "$scratch/rejected.tsv" 2> "$scratch/rejected.stderr" || status=$?
    test "$status" -eq 2
    test ! -s "$scratch/rejected.tsv"
    test -s "$scratch/rejected.stderr"
}

sed '1s/ exact$//' "$capture" > "$scratch/inexact.txt"
require_rejection "$scratch/inexact.txt"
sed 's/^Prefix: C6 33 64$/Prefix: C6 33 65/' "$capture" > "$scratch/mismatch.txt"
require_rejection "$scratch/mismatch.txt"
sed '$d' "$capture" > "$scratch/styled.txt"
printf '\033[32mlab-qfp#\033[0m\n' >> "$scratch/styled.txt"
require_rejection "$scratch/styled.txt"
