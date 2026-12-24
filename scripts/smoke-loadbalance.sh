#!/usr/bin/env bash
set -euo pipefail

CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
binary=${1:-./bazel-bin/rattle_this}
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
f0=fixtures/loadbalance/catalyst-f0
router=fixtures/loadbalance/esp-qfp

f0_head=(catalyst-f0 "$f0/prefix.source" "$f0/prefix.capture" "$f0/loadinfo.source" "$f0/loadinfo.capture")
f0_a=("$f0/f0-a.source" "$f0/f0-a.capture")
f0_b=("$f0/f0-b.source" "$f0/f0-b.capture")
"$binary" resolve-loadbalance "${f0_head[@]}" "${f0_b[@]}" "${f0_a[@]}" > "$scratch/f0.tsv" 2> "$scratch/f0.stderr"
"$binary" resolve-loadbalance "${f0_head[@]}" "${f0_a[@]}" "${f0_b[@]}" > "$scratch/f0-ordered.tsv" 2> "$scratch/f0-ordered.stderr"
cmp -- "$scratch/f0.tsv" "$scratch/f0-ordered.tsv"
test ! -s "$scratch/f0.stderr"
test ! -s "$scratch/f0-ordered.stderr"
test "$(wc -l < "$scratch/f0.tsv")" -eq 60
grep -Fx $'membership-source\treported-loadinfo' "$scratch/f0.tsv"
grep -Fx $'prefix-handle\t5\t16\t(nil)\tcreated' "$scratch/f0.tsv"
grep -Fx $'hash-buckets\t8\t1,0,0,0,1' "$scratch/f0.tsv"
grep -Fx $'color-buckets\t9\t0,0,0,0,0' "$scratch/f0.tsv"
grep -Fx $'member\t0\t7\t0x35\t3' "$scratch/f0.tsv"
grep -Fx $'member\t1\t7\t54\t2' "$scratch/f0.tsv"

router_head=(esp-qfp "$router/prefix.source" "$router/prefix.capture" "$router/roster.source" "$router/roster.capture")
router_a=("$router/esp-a.source" "$router/esp-a.capture" "$router/qfp-a.source" "$router/qfp-a.capture")
router_b=("$router/esp-b.source" "$router/esp-b.capture" "$router/qfp-b.source" "$router/qfp-b.capture")
"$binary" resolve-loadbalance "${router_head[@]}" "${router_b[@]}" "${router_a[@]}" > "$scratch/router.tsv" 2> "$scratch/router.stderr"
"$binary" resolve-loadbalance "${router_head[@]}" "${router_a[@]}" "${router_b[@]}" > "$scratch/router-ordered.tsv" 2> "$scratch/router-ordered.stderr"
cmp -- "$scratch/router.tsv" "$scratch/router-ordered.tsv"
test ! -s "$scratch/router.stderr"
test ! -s "$scratch/router-ordered.stderr"
test "$(wc -l < "$scratch/router.tsv")" -eq 82
grep -Fx $'membership-source\toperator-roster' "$scratch/router.tsv"
grep -Fx $'hash-buckets\tunknown' "$scratch/router.tsv"
grep -Fx $'member\t0\t6\t0x35\t-' "$scratch/router.tsv"
grep -Fx $'member\t1\t7\t54\t-' "$scratch/router.tsv"
grep -Fx $'prefix-handle\t5\t41\t0xA012\tcreated' "$scratch/router.tsv"
grep -Fx $'qfp-next-hop\t8\t192.0.2.108' "$scratch/router.tsv"
grep -Fx $'next-hop\tdifferent' "$scratch/router.tsv"
grep -Fx $'mtu\tdifferent' "$scratch/router.tsv"
grep -Fx $'flow-selection\tunknown' "$scratch/router.tsv"

require_rejection() {
    local status=0
    "$binary" resolve-loadbalance "$@" > "$scratch/rejected.tsv" 2> "$scratch/rejected.stderr" || status=$?
    test "$status" -eq 2
    test ! -s "$scratch/rejected.tsv"
    test -s "$scratch/rejected.stderr"
}

require_rejection "${router_head[@]}" "${router_a[@]}" "${router_a[@]}"
require_rejection "${f0_head[@]}" "${f0_a[@]}"
grep -F 'two through eight complete member bundles' "$scratch/rejected.stderr"
