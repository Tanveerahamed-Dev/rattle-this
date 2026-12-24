#!/usr/bin/env bash
set -euo pipefail

CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
binary=${1:-./bazel-bin/rattle_this}
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
prefix=fixtures/prefix-adjacency
pair=fixtures/adjacency
operands=("$pair/esp.source" "$pair/esp.capture" "$pair/qfp.source" "$pair/qfp.capture")

file_digest() {
    local checksum
    checksum=$(sha256sum -- "$1")
    printf '%s' "${checksum%% *}"
}

"$binary" correlate-adjacency "${operands[@]}" > "$scratch/legacy.tsv" 2> "$scratch/legacy.stderr"
test ! -s "$scratch/legacy.stderr"
{
    printf '%s\n' \
        $'rattle-prefix-adjacency-correlation\t1' \
        $'reader\tios-xe-ipv4-esp-prefix-adjacency\t1'
    sed -n '3,11p' "$scratch/legacy.tsv"
    printf '%s\n' $'prefix-acquisition\tlab-prefix\t2024-02-29T10:59:58Z\t2024-02-29T10:59:59Z'
    printf 'prefix-metadata\t%d\t%s\n' "$(wc -c < "$prefix/prefix.source")" "$(file_digest "$prefix/prefix.source")"
    printf 'prefix-capture\t%d\t%s\n' "$(wc -c < "$prefix/prefix.capture")" "$(file_digest "$prefix/prefix.capture")"
    printf '%s\n' \
        $'prefix-query\t1\t198.51.100.0/24' \
        $'prefix-object\t4\t198.51.100.0/24\tOBJ_ADJACENCY\t0x000031\t19' \
        $'prefix-connected-interface\t5\t17' \
        $'prefix-flags\t6\tDirectly L2 attached' \
        $'prefix-handle\t7\t6\t0x55\tcreated' \
        $'prefix-qppb\t9\t5' \
        $'prefix-join\tadjacency-id'
    sed -n '12,$p' "$scratch/legacy.tsv"
} > "$scratch/expected.tsv"
"$binary" correlate-prefix-adjacency "$prefix/prefix.source" "$prefix/prefix.capture" \
    "${operands[@]}" > "$scratch/report.tsv" 2> "$scratch/report.stderr"
cmp -- "$scratch/expected.tsv" "$scratch/report.tsv"
test ! -s "$scratch/report.stderr"

sed 's/(0x000031)/(0x000032)/' "$prefix/prefix.capture" > "$scratch/mismatched.capture"
sed "s/^capture-sha256 .*/capture-sha256 $(file_digest "$scratch/mismatched.capture")/" \
    "$prefix/prefix.source" > "$scratch/mismatched.source"
status=0
"$binary" correlate-prefix-adjacency "$scratch/mismatched.source" "$scratch/mismatched.capture" \
    "${operands[@]}" > "$scratch/rejected.tsv" 2> "$scratch/rejected.stderr" || status=$?
test "$status" -eq 2
test ! -s "$scratch/rejected.tsv"
test -s "$scratch/rejected.stderr"
