#!/usr/bin/env bash
set -euo pipefail

CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
binary=${1:-./bazel-bin/rattle_this}
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
f0=fixtures/nested/catalyst-f0
router=fixtures/nested/esp-qfp

append_pairs() {
    local path=$1 name
    shift
    for name in "$@"; do
        operands+=("$path/$name.source" "$path/$name.capture")
    done
}

run_f0() {
    "$binary" resolve-nested-loadbalance catalyst-f0 "$f0/prefix.source" "$f0/prefix.capture" 4 "${operands[@]}"
}

run_router() {
    "$binary" resolve-nested-loadbalance esp-qfp "$router/prefix.source" "$router/prefix.capture" 4 "${operands[@]}"
}

check_order() {
    local report=$1
    awk -F '\t' '$1 == "group" { print $2 }' "$report" > "$scratch/groups"
    printf '%s\n' 101 7 8 9 | cmp -- - "$scratch/groups"
    awk -F '\t' '$1 == "adjacency" { print $2 }' "$report" > "$scratch/leaves"
    printf '%s\n' 7 10 11 12 | cmp -- - "$scratch/leaves"
    awk -F '\t' '$1 == "descendant-adjacencies" { print $2 }' "$report" > "$scratch/descendants"
    printf '%s\n' 7,10,11,12 7,10,12 7,11,12 7,12 | cmp -- - "$scratch/descendants"
    grep -Fx $'resolved-groups\t4' "$report"
    grep -Fx $'resolved-edges\t9' "$report"
    grep -Fx $'resolved-adjacencies\t4' "$report"
    grep -Fx $'forwarding\tunknown' "$report"
}

operands=()
append_pairs "$f0" group-shared group-right group-root group-left leaf-12 leaf-7 leaf-11 leaf-10
run_f0 > "$scratch/f0.tsv" 2> "$scratch/f0.stderr"
test ! -s "$scratch/f0.stderr"
operands=()
append_pairs "$f0" group-root group-left group-right group-shared leaf-7 leaf-10 leaf-11 leaf-12
run_f0 > "$scratch/f0-ordered.tsv" 2> "$scratch/f0-ordered.stderr"
test ! -s "$scratch/f0-ordered.stderr"
cmp -- "$scratch/f0.tsv" "$scratch/f0-ordered.tsv"
check_order "$scratch/f0.tsv"
grep -Fx $'membership-source\tsynthetic-loadinfo' "$scratch/f0.tsv"
grep -Fx $'loadinfo-types\t5\tOBJ_LOADBALANCE,OBJ_ADJACENCY,OBJ_LOADBALANCE' "$scratch/f0.tsv"
grep -Fx $'edge\t0\t5\t6\tOBJ_LOADBALANCE\t0x7\t7\t2' "$scratch/f0.tsv"
grep -Fx $'edge\t1\t5\t6\tOBJ_ADJACENCY\t7\t7\t1' "$scratch/f0.tsv"

operands=()
append_pairs "$router" group-shared group-right group-root group-left esp-12 qfp-12 esp-7 qfp-7 esp-11 qfp-11 esp-10 qfp-10
run_router > "$scratch/router.tsv" 2> "$scratch/router.stderr"
test ! -s "$scratch/router.stderr"
operands=()
append_pairs "$router" group-root group-left group-right group-shared esp-7 qfp-7 esp-10 qfp-10 esp-11 qfp-11 esp-12 qfp-12
run_router > "$scratch/router-ordered.tsv" 2> "$scratch/router-ordered.stderr"
test ! -s "$scratch/router-ordered.stderr"
cmp -- "$scratch/router.tsv" "$scratch/router-ordered.tsv"
check_order "$scratch/router.tsv"
grep -Fx $'membership-source\toperator-roster' "$scratch/router.tsv"
grep -Fx $'edge\t0\t7\t7\tOBJ_LOADBALANCE\t0x7\t7\t-' "$scratch/router.tsv"
grep -Fx $'edge\t1\t8\t8\tOBJ_ADJACENCY\t7\t7\t-' "$scratch/router.tsv"
test "$(grep -Fxc $'hash-buckets\tunknown' "$scratch/router.tsv")" -eq 4
test "$(grep -Fxc $'next-hop\tdifferent' "$scratch/router.tsv")" -eq 1

operands=()
append_pairs "$f0" group-root group-left group-right group-shared leaf-7 leaf-10 leaf-11
status=0
run_f0 > "$scratch/rejected.tsv" 2> "$scratch/rejected.stderr" || status=$?
test "$status" -eq 2
test ! -s "$scratch/rejected.tsv"
grep -F 'leaf bundle count differs from the reachable adjacency count' "$scratch/rejected.stderr"
