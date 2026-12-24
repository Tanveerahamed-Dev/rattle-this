#!/usr/bin/env bash
set -euo pipefail

CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
binary=${1:-./bazel-bin/rattle_this}
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
fixture=fixtures/adjacency

file_digest() {
    local checksum
    checksum=$(sha256sum -- "$1")
    printf '%s' "${checksum%% *}"
}

write_identity() {
    local role=$1 kind=$2 path=$3
    printf '%s-%s\t%d\t%s\n' "$role" "$kind" "$(wc -c < "$path")" "$(file_digest "$path")"
}

{
    printf '%s\n' \
        $'rattle-adjacency-correlation\t1' \
        $'reader\tios-xe-ipv4-esp-qfp-handle\t1' \
        $'tier\toperator-supplied' \
        $'observation-set\tlab-sequence' \
        $'issuer\tsynthetic-issuer' \
        $'device-claim\tbranch-claim' \
        $'realm\texample-network' \
        $'release\tios-xe-synthetic' \
        $'instance-claim\tforwarding-context-0' \
        $'routing-context-claim\tglobal' \
        $'prompt\tbranch-adj' \
        $'esp-acquisition\tlab-esp\t2024-02-29T11:00:00Z\t2024-02-29T11:00:01Z'
    write_identity esp metadata "$fixture/esp.source"
    write_identity esp capture "$fixture/esp.capture"
    printf '%s\n' $'qfp-acquisition\tlab-qfp\t2024-02-29T11:00:02Z\t2024-02-29T11:00:03Z'
    write_identity qfp metadata "$fixture/qfp.source"
    write_identity qfp capture "$fixture/qfp.capture"
    printf '%s\n' \
        $'esp-index\t1\t0x0031\t3\t0x31\t49' \
        $'esp-handle\t13\t0\t0x00Af\tcreated' \
        $'qfp-query\t1\t0xAF' \
        $'join\thardware-handle' \
        $'esp-interface\t4\tGigabitEthernet0/0/1\t17' \
        $'qfp-interface\t8\tGigabitEthernet0/0/1\t7\tunknown' \
        $'esp-next-hop\t11\t192.0.2.40' \
        $'qfp-next-hop\t10\t192.0.2.41' \
        $'esp-mtu\t6\t1500' \
        $'qfp-mtu\t4\t1514' \
        $'esp-encap\t5\t0200000000110200000000220800' \
        $'qfp-encap\t9\t0200000000110200000000220800' \
        $'interface\tsame' \
        $'next-hop\tdifferent' \
        $'mtu\tdifferent' \
        $'encapsulation\tsame' \
        $'forwarding\tunknown' \
        $'coverage\tpartial'
} > "$scratch/expected.tsv"
"$binary" correlate-adjacency "$fixture/esp.source" "$fixture/esp.capture" \
    "$fixture/qfp.source" "$fixture/qfp.capture" > "$scratch/report.tsv" 2> "$scratch/report.stderr"
cmp -- "$scratch/expected.tsv" "$scratch/report.tsv"
test ! -s "$scratch/report.stderr"

require_rejection() {
    local status=0
    "$binary" correlate-adjacency "$fixture/esp.source" "$fixture/esp.capture" "$1" "$2" \
        > "$scratch/rejected.tsv" 2> "$scratch/rejected.stderr" || status=$?
    test "$status" -eq 2
    test ! -s "$scratch/rejected.tsv"
    test -s "$scratch/rejected.stderr"
}

sed '1s/0xAF$/0xAE/' "$fixture/qfp.capture" > "$scratch/other-handle.capture"
sed "s/^capture-sha256 .*/capture-sha256 $(file_digest "$scratch/other-handle.capture")/" \
    "$fixture/qfp.source" > "$scratch/other-handle.source"
require_rejection "$scratch/other-handle.source" "$scratch/other-handle.capture"
sed 's/^plane qfp$/plane esp/' "$fixture/qfp.source" > "$scratch/wrong-plane.source"
require_rejection "$scratch/wrong-plane.source" "$fixture/qfp.capture"
sed 's/^start .*/start 2024-02-29T11:00:01Z/' "$fixture/qfp.source" > "$scratch/touching.source"
require_rejection "$scratch/touching.source" "$fixture/qfp.capture"
