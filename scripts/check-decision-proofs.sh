#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
source_file=src/report.rt
head=$(git rev-parse --verify HEAD)
source_blob=$(git rev-parse --verify "HEAD:$source_file")
build=(.toolchain/bin/bazel build --lockfile_mode=error --define checked=off --jobs=2
    --color=no --curses=no //:rattle-this)

check_source() {
    local state actual_head actual_blob
    state=$(git status --porcelain=v1 --untracked-files=all)
    actual_head=$(git rev-parse --verify HEAD)
    actual_blob=$(git hash-object --no-filters -- "$source_file")
    if [[ -n "$state" || "$actual_head" != "$head" || "$actual_blob" != "$source_blob" ]]; then
        echo 'The decision proof gate requires the exact clean candidate source.' >&2
        printf '%s\n' "$state" >&2
        exit 1
    fi
    bash scripts/check-lock.sh
}

check_source
scratch=$(mktemp -d)
cp -p -- "$source_file" "$scratch/original.rt"
restore() {
    local status=$?
    trap - EXIT
    if ! cmp -s -- "$scratch/original.rt" "$source_file" &&
       ! cp -p -- "$scratch/original.rt" "$source_file"; then
        printf 'Failed to restore %s. The original is at %s.\n' "$source_file" "$scratch/original.rt" >&2
        exit 1
    fi
    rm -f -- "$scratch/original.rt" "$scratch/build.log"
    rmdir -- "$scratch"
    exit "$status"
}
trap restore EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

reject_mutant() {
    local function_name=$1 old=$2 new=$3 status pattern
    python3 -B - "$scratch/original.rt" "$source_file" "$old" "$new" <<'PY'
from pathlib import Path
import sys

original, target, old, new = sys.argv[1:]
source = Path(original).read_bytes()
needle = old.encode()
if source.count(needle) != 1:
    raise SystemExit(f"Expected one mutation site for {old!r}")
Path(target).write_bytes(source.replace(needle, new.encode(), 1))
PY

    status=0
    "${build[@]}" --keep_going > "$scratch/build.log" 2>&1 || status=$?
    # The pinned compiler reports the function name, followed by one line per unproved goal.
    pattern="\`report(-|::)${function_name//_/[-_]}\` has goals that its tactic doesn't prove"
    if [[ "$status" != 1 ]] || ! awk -v "pattern=$pattern" '
        /Checking the theorem of (@@)?\/\/:rattle_this failed:/ {
            action = $0; wanted = 0; next
        }
        /^(ERROR|INFO):/ { action = ""; wanted = 0; next }
        action && $0 ~ pattern { diagnostic = $0; wanted = 1; next }
        /^[[:space:]]*error:/ { wanted = 0; next }
        wanted && /^[[:space:]]*goal returns([-,:[:space:]]|$)/ {
            if (!found) print action "\n" diagnostic "\n" $0
            found = 1
        }
        END { exit !found }
    ' "$scratch/build.log"; then
        cat -- "$scratch/build.log" >&2
        printf 'Expected the production return proof to reject %s; Bazel exited %s.\n' "$function_name" "$status" >&2
        return 1
    fi
    cp -p -- "$scratch/original.rt" "$source_file"
}

reject_mutant branch_rank \
    '(true, Some(false)) => VIOLATED_RANK,' \
    '(true, Some(false)) => SATISFIED_RANK,'
reject_mutant combine_rank \
    'if left < right { right } else { left }' \
    'if left < right { left } else { right }'

check_source
"${build[@]}"
cmp -- "$scratch/original.rt" "$source_file"
check_source
