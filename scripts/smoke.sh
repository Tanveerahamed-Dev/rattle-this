#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
binary=${1:-./bazel-bin/rattle_this}
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT

"$binary" compare fixtures/campus-before.snapshot fixtures/campus-after.snapshot \
    fixtures/campus.targets > "$scratch/compare.tsv"
"$binary" compare fixtures/campus-before.snapshot fixtures/campus-after.snapshot \
    fixtures/campus.targets > "$scratch/replay.tsv"
cmp "$scratch/compare.tsv" "$scratch/replay.tsv"
grep -Fx $'change\tstudent-portal\tpermit\treachable\tblocked\tregression' "$scratch/compare.tsv"
grep -Fx $'change\tstaff-portal\tpermit\treachable\treachable\tunchanged-match' "$scratch/compare.tsv"
grep -Fx $'decision\tbefore\tclear' "$scratch/compare.tsv"
grep -Fx $'decision\tafter\tblock' "$scratch/compare.tsv"

"$binary" explain fixtures/campus-missing.snapshot fixtures/campus.targets > "$scratch/missing.tsv"
grep -Fx $'branch\tcurrent\tstudent-portal\t1\tunknown\troute-table-missing' "$scratch/missing.tsv"
grep -Fx $'decision\tcurrent\thold' "$scratch/missing.tsv"

printf 'rattle-targets 1\n' > "$scratch/empty.targets"
status=0
"$binary" explain fixtures/campus-before.snapshot "$scratch/empty.targets" \
    > "$scratch/invalid.tsv" 2> "$scratch/invalid.err" || status=$?
test "$status" -eq 2
test ! -s "$scratch/invalid.tsv"
grep -F 'at least one flow' "$scratch/invalid.err"
