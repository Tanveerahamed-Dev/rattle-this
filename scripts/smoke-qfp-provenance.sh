#!/usr/bin/env bash
set -euo pipefail

CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
binary=${1:-./bazel-bin/rattle_this}
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
fixture=fixtures/qfp-provenance

write_identity() {
    local role=$1 type=$2 file=$3 checksum
    checksum=$(sha256sum -- "$file")
    printf '%s-%s\t%d\t%s\n' "$role" "$type" "$(wc -c < "$file")" "${checksum%% *}"
}

{
    printf '%s\n' \
        $'rattle-qfp-correlation\t1' \
        $'reader\tios-xe-ipv4-qfp-prefix-exact\t1' \
        $'tier\toperator-supplied' \
        $'query-scope\tipv4\tglobal' \
        $'selector\tqfp-active' \
        $'issuer\tsynthetic-issuer' \
        $'device-claim\tbranch-claim' \
        $'realm\texample-network' \
        $'release\tios-xe-synthetic' \
        $'instance-claim\tqfp-0' \
        $'routing-context-claim\tglobal' \
        $'prompt\tbranch-qa' \
        $'prefix\t198.51.100.0/24' \
        $'before-acquisition\tlab-run-before\t2024-02-29T23:59:57Z\t2024-02-29T23:59:58Z'
    write_identity before metadata "$fixture/before.source"
    write_identity before capture "$fixture/before.capture"
    printf '%s\n' \
        $'before-leaf\t1\t2\t3\t4\t5\tAbCd1234\t00112233\t00000001\tffeeddcc' \
        $'after-acquisition\tlab-run-after\t2024-02-29T23:59:59Z\t2024-03-01T00:00:00Z'
    write_identity after metadata "$fixture/after.source"
    write_identity after capture "$fixture/after.capture"
    printf '%s\n' \
        $'after-leaf\t2\t3\t4\t6\t7\tabcd1234\t00112233\t00000002\tFFEEDDCC' \
        $'capture-bytes\tdifferent' \
        $'reported-hardware-words\tdifferent' \
        $'adjacency\tunknown' \
        $'coverage\tpartial'
} > "$scratch/expected.tsv"
"$binary" correlate-qfp "$fixture/before.source" "$fixture/before.capture" \
    "$fixture/after.source" "$fixture/after.capture" > "$scratch/report.tsv" 2> "$scratch/report.stderr"
cmp -- "$scratch/expected.tsv" "$scratch/report.tsv"
test ! -s "$scratch/report.stderr"

require_rejection() {
    local status=0
    "$binary" correlate-qfp "$fixture/before.source" "$fixture/before.capture" "$1" "$2" \
        > "$scratch/rejected.tsv" 2> "$scratch/rejected.stderr" || status=$?
    test "$status" -eq 2
    test ! -s "$scratch/rejected.tsv"
    test -s "$scratch/rejected.stderr"
}

sed 's/^start .*/start 2024-02-29T23:59:58Z/' "$fixture/after.source" > "$scratch/touching.source"
require_rejection "$scratch/touching.source" "$fixture/after.capture"
cat -- "$fixture/after.capture" > "$scratch/changed.capture"
printf '\n' >> "$scratch/changed.capture"
require_rejection "$fixture/after.source" "$scratch/changed.capture"
