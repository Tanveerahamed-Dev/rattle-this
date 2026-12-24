#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
binary=${1:-./bazel-bin/rattle_this}
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT

fixture=fixtures/reconciliation
baseline="$fixture/baseline.snapshot"
proposed="$fixture/proposed.snapshot"
observed="$fixture/observed.snapshot"
targets="$fixture/campus.targets"

digest() {
    local entry
    entry=$(sha256sum -- "$1")
    printf '%s' "${entry%% *}"
}

baseline_digest=$(digest "$baseline")
proposed_digest=$(digest "$proposed")
observed_digest=$(digest "$observed")
targets_digest=$(digest "$targets")
printf 'rattle-replay 1\nbaseline %s\nproposed %s\nobserved %s\ntargets %s\n' \
    "$baseline_digest" "$proposed_digest" "$observed_digest" "$targets_digest" > "$scratch/replay.plan"

"$binary" reconcile "$baseline" "$proposed" "$observed" "$targets" > "$scratch/live.tsv"
grep -Fx $'reconciliation\tendpoint\tportal\tmatches-proposed' "$scratch/live.tsv"
grep -Fx $'identity-evidence\tobserved\tportal\t8' "$scratch/live.tsv"
grep -Fx $'reconciliation\tflow\tstudent-portal\tmatches-baseline' "$scratch/live.tsv"
grep -Fx $'reconciliation\tflow\tstaff-portal\tunchanged' "$scratch/live.tsv"
grep -Fx $'decision\tproposed\tblock' "$scratch/live.tsv"
grep -Fx $'decision\tobserved\tclear' "$scratch/live.tsv"

"$binary" replay "$scratch/replay.plan" "$baseline" "$proposed" "$observed" "$targets" > "$scratch/replay.tsv"
cmp "$scratch/live.tsv" "$scratch/replay.tsv"

cp -- "$observed" "$scratch/edited.snapshot"
printf '# Changes the captured bytes without changing the forwarding facts.\n' >> "$scratch/edited.snapshot"
status=0
"$binary" replay "$scratch/replay.plan" "$baseline" "$proposed" "$scratch/edited.snapshot" "$targets" \
    > "$scratch/rejected.tsv" 2> "$scratch/rejected.err" || status=$?
test "$status" -eq 2
test ! -s "$scratch/rejected.tsv"
grep -F 'replay digest mismatch for observed' "$scratch/rejected.err"

if [[ $# -eq 2 ]]; then
    evidence=$2
    if [[ "$evidence" != /* ]]; then
        evidence="$PWD/$evidence"
    fi
    mkdir -- "$evidence"
    install -m 0644 -- "$baseline" "$evidence/baseline.snapshot"
    install -m 0644 -- "$proposed" "$evidence/proposed.snapshot"
    install -m 0644 -- "$observed" "$evidence/observed.snapshot"
    install -m 0644 -- "$targets" "$evidence/campus.targets"
    install -m 0644 -- "$scratch/replay.plan" "$evidence/replay.plan"
    "$binary" replay "$evidence/replay.plan" "$evidence/baseline.snapshot" "$evidence/proposed.snapshot" \
        "$evidence/observed.snapshot" "$evidence/campus.targets" > "$evidence/report.tsv"
    cmp "$scratch/live.tsv" "$evidence/report.tsv"
    (cd -- "$evidence" && sha256sum -- baseline.snapshot proposed.snapshot observed.snapshot campus.targets \
        replay.plan report.tsv > SHA256SUMS)
fi
