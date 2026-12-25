#!/usr/bin/env bash
set -euo pipefail
unset CDPATH
cd -- "$(dirname -- "$0")/.."
root=$(pwd -P)
binary=${1:-bazel-bin/rattle_this}
if [[ $binary != /* ]]; then
    binary="$root/$binary"
fi
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT

stage() {
    local profile=$1 input
    mkdir -- "$scratch/$profile"
    for input in "$root/fixtures/nested/$profile/"*.{source,capture}; do
        cp -- "$input" "$scratch/$profile/before-${input##*/}"
    done
    for input in "$root/fixtures/nested-comparison/$profile/"*.{source,capture}; do
        cp -- "$input" "$scratch/$profile/after-${input##*/}"
    done
    cd -- "$scratch/$profile"
}

check_pair() {
    local profile=$1 side status=0
    test ! -s comparison.stderr
    grep -Fxq $'rattle-nested-loadbalance-comparison\t1' comparison.tsv
    grep -Fxq $'adjacencies-before-only\t10' comparison.tsv
    grep -Fxq $'adjacencies-after-only\t13' comparison.tsv
    grep -Fxq $'identity-continuity\tunknown' comparison.tsv
    "$binary" resolve-nested-loadbalance "$profile" "${before[@]}" > before.tsv 2> before.stderr
    "$binary" resolve-nested-loadbalance "$profile" "${after[@]}" > after.tsv 2> after.stderr
    for side in before after; do
        test ! -s "$side.stderr"
        awk -F '\t' -v side="$side" '
            $1 == "end-" side "-report" { copy = 0 }
            copy { print }
            $1 == side "-report" { copy = 1 }
        ' comparison.tsv > embedded.tsv
        cmp -- "$side.tsv" embedded.tsv
    done
    "$binary" compare-nested-loadbalance "$profile" "${after[@]}" --after "${before[@]}" \
        > reversed.tsv 2> reversed.stderr || status=$?
    test "$status" -eq 2
    test ! -s reversed.tsv
    test -s reversed.stderr
}

(
    stage catalyst-f0
    before=(
        before-prefix.source before-prefix.capture 4
        before-group-shared.source before-group-shared.capture before-group-right.source before-group-right.capture
        before-group-root.source before-group-root.capture before-group-left.source before-group-left.capture
        before-leaf-12.source before-leaf-12.capture before-leaf-7.source before-leaf-7.capture
        before-leaf-11.source before-leaf-11.capture before-leaf-10.source before-leaf-10.capture
    )
    after=(
        after-prefix.source after-prefix.capture 4
        after-group-left.source after-group-left.capture after-group-root.source after-group-root.capture
        after-group-shared.source after-group-shared.capture after-group-right.source after-group-right.capture
        after-leaf-13.source after-leaf-13.capture after-leaf-11.source after-leaf-11.capture
        after-leaf-7.source after-leaf-7.capture after-leaf-12.source after-leaf-12.capture
    )
    "$binary" compare-nested-loadbalance catalyst-f0 "${before[@]}" --after "${after[@]}" \
        > comparison.tsv 2> comparison.stderr
    check_pair catalyst-f0
    grep -Fxq $'group\t101\tboth\tdifferent\tsame\tdifferent\tsame\tsame\tdifferent' comparison.tsv
    grep -Fxq $'group\t9\tboth\tdifferent\tsame\tsame\tdifferent\tsame\tsame' comparison.tsv
    grep -Fxq $'plane\t11\tf0\tdifferent\tsame\tsame\tdifferent\tsame\tsame' comparison.tsv
)

(
    stage esp-qfp
    before=(
        before-prefix.source before-prefix.capture 4
        before-group-shared.source before-group-shared.capture before-group-right.source before-group-right.capture
        before-group-root.source before-group-root.capture before-group-left.source before-group-left.capture
        before-esp-12.source before-esp-12.capture before-qfp-12.source before-qfp-12.capture
        before-esp-7.source before-esp-7.capture before-qfp-7.source before-qfp-7.capture
        before-esp-11.source before-esp-11.capture before-qfp-11.source before-qfp-11.capture
        before-esp-10.source before-esp-10.capture before-qfp-10.source before-qfp-10.capture
    )
    after=(
        after-prefix.source after-prefix.capture 4
        after-group-left.source after-group-left.capture after-group-root.source after-group-root.capture
        after-group-shared.source after-group-shared.capture after-group-right.source after-group-right.capture
        after-esp-13.source after-esp-13.capture after-qfp-13.source after-qfp-13.capture
        after-esp-11.source after-esp-11.capture after-qfp-11.source after-qfp-11.capture
        after-esp-7.source after-esp-7.capture after-qfp-7.source after-qfp-7.capture
        after-esp-12.source after-esp-12.capture after-qfp-12.source after-qfp-12.capture
    )
    "$binary" compare-nested-loadbalance esp-qfp "${before[@]}" --after "${after[@]}" \
        > comparison.tsv 2> comparison.stderr
    check_pair esp-qfp
    grep -Fxq $'group\t101\tboth\tdifferent\tsame\tdifferent\tunknown\tunknown\tdifferent' comparison.tsv
    grep -Fxq $'plane\t11\tesp\tsame\tsame\tsame\tsame\tsame\tsame' comparison.tsv
    grep -Fxq $'plane\t11\tqfp\tdifferent\tsame\tsame\tdifferent\tsame\tsame' comparison.tsv
)
