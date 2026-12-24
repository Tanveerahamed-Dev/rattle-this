#!/usr/bin/env bash
set -euo pipefail
umask 077

if [[ $# != 5 ]]; then
    printf 'Usage: %s NEW_DIRECTORY EXECUTABLE BEFORE AFTER TARGETS\n' "$0" >&2
    exit 2
fi

destination=$1
if [[ "$destination" != /* ]]; then
    destination="$PWD/$destination"
fi
for input in "${@:2}"; do
    if [[ ! -f "$input" ]]; then
        printf 'Expected a regular file: %s\n' "$input" >&2
        exit 2
    fi
done

mkdir -- "$destination"
install -m 0755 -- "$2" "$destination/rattle-this"
head -c 1048577 -- "$3" > "$destination/before.snapshot"
head -c 1048577 -- "$4" > "$destination/after.snapshot"
head -c 1048577 -- "$5" > "$destination/targets"

cd -- "$destination"
if [[ $(wc -c < before.snapshot) -gt 1048576 ||
      $(wc -c < after.snapshot) -gt 1048576 ||
      $(wc -c < targets) -gt 1048576 ]]; then
    printf 'An input exceeds 1 MiB. Truncated copies are in %s.\n' "$destination" >&2
    exit 2
fi

sha256sum -- rattle-this before.snapshot after.snapshot targets > INPUTS.sha256
status=0
./rattle-this compare before.snapshot after.snapshot targets > report.tsv 2> stderr.txt || status=$?
printf '%s\n' "$status" > exit-status.txt
sha256sum -- report.tsv stderr.txt exit-status.txt > OUTPUTS.sha256
exit "$status"
