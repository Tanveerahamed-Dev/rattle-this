#!/usr/bin/env bash
set -euo pipefail

CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
binary=${1:-./bazel-bin/rattle_this}
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT

profile=ios-xe-ipv4-default
metadata=fixtures/rib/branch-ios-xe.source
capture=fixtures/rib/branch-ios-xe.txt

file_digest() {
    local sum
    sum=$(sha256sum -- "$1")
    printf '%s' "${sum%% *}"
}

require_rejection() {
    local status=0
    "$binary" "$@" > "$scratch/rejected.stdout" 2> "$scratch/rejected.stderr" || status=$?
    test "$status" -eq 2
    test ! -s "$scratch/rejected.stdout"
    test -s "$scratch/rejected.stderr"
}

"$binary" inspect-rib "$profile" "$capture" > "$scratch/report.tsv"
{
    printf '%s\n' \
        $'rattle-rib-receipt\t1' \
        $'reader\tios-xe-ipv4-default\t1' \
        $'tier\toperator-supplied' \
        $'acquisition\tbranch-save-001' \
        $'issuer\tsynthetic-lab' \
        $'device\tbranch-lab' \
        $'realm\tdocs-lab' \
        $'release\t-' \
        $'observed-at\t2024-02-29T13:05:44Z' \
        $'scope\tipv4\tdefault\trib'
    printf 'metadata\t%d\t%s\n' "$(wc -c < "$metadata")" "$(file_digest "$metadata")"
    printf 'capture\t%d\t%s\n' "$(wc -c < "$capture")" "$(file_digest "$capture")"
    printf 'report\t%d\t%s\n' "$(wc -c < "$scratch/report.tsv")" "$(file_digest "$scratch/report.tsv")"
    printf 'coverage\tpartial\n'
} > "$scratch/expected.tsv"

"$binary" seal-rib "$profile" "$metadata" "$capture" > "$scratch/sealed.tsv"
cmp -- "$scratch/expected.tsv" "$scratch/sealed.tsv"
trusted=$(file_digest "$scratch/expected.tsv")
"$binary" reopen-rib "$trusted" "$scratch/sealed.tsv" "$metadata" "$capture" > "$scratch/reopened.tsv"
cmp -- "$scratch/report.tsv" "$scratch/reopened.tsv"

sed 's/^coverage.*/coverage\tcomplete/' "$scratch/sealed.tsv" > "$scratch/changed.tsv"
require_rejection reopen-rib "$trusted" "$scratch/changed.tsv" "$metadata" "$capture"
changed=$(file_digest "$scratch/changed.tsv")
require_rejection reopen-rib "$changed" "$scratch/changed.tsv" "$metadata" "$capture"
sed 's/$/\r/' "$metadata" > "$scratch/changed.source"
require_rejection reopen-rib "$trusted" "$scratch/sealed.tsv" "$scratch/changed.source" "$capture"
{
    cat -- "$capture"
    printf '\n'
} > "$scratch/changed.capture"
require_rejection reopen-rib "$trusted" "$scratch/sealed.tsv" "$metadata" "$scratch/changed.capture"

if [[ $# -eq 2 ]]; then
    evidence=$2
    if [[ "$evidence" != /* ]]; then
        evidence="$PWD/$evidence"
    fi
    mkdir -- "$evidence"
    install -m 0644 -- "$metadata" "$evidence/source.txt"
    install -m 0644 -- "$capture" "$evidence/capture.txt"
    install -m 0644 -- "$scratch/sealed.tsv" "$evidence/receipt.tsv"
    "$binary" reopen-rib "$trusted" "$evidence/receipt.tsv" "$evidence/source.txt" \
        "$evidence/capture.txt" > "$scratch/copied-report.tsv"
    cmp -- "$scratch/report.tsv" "$scratch/copied-report.tsv"
    install -m 0644 -- "$scratch/copied-report.tsv" "$evidence/report.tsv"
    (cd -- "$evidence" && sha256sum -- source.txt capture.txt receipt.tsv report.tsv > SHA256SUMS)
fi
