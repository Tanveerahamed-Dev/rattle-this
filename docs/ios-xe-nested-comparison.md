# Compare two saved nested IPv4 load-balance graphs

Use `compare-nested-loadbalance` to find which relationships or reported fields changed for one prefix. It accepts the original files for each [nested resolution](ios-xe-nested-loadbalance.md). The comparison includes both complete resolution reports so you can inspect the source lines, values and digests behind each result.

```text
rattle-this compare-nested-loadbalance PROFILE BEFORE --after AFTER
```

Choose `catalyst-f0` or `esp-qfp` once for both sides. Replace `BEFORE` and `AFTER` with the operands that follow the profile in `resolve-nested-loadbalance`. Supply the prefix source and capture, a group count from 2 through 8 including the root, that many group source and capture pairs, then all reachable leaf bundles. Each F0 leaf uses one source and capture pair. Each router leaf uses an ESP pair followed by its QFP pair.

The two graphs can have different counts and input orders. Keep each bundle together. Use exactly one literal `--after`. To refer to a file of that name, supply a path such as `./--after`. Each graph retains the original limits of 64 edges and at most `7 × group count + 1` distinct leaves, up to 57. The combined limit is 492 input files. Both operand lists are checked for shape before any file is opened. Each operand is read once and the comparison uses the same validated observations as the embedded reports.

## What qualifies as a pair

Both inputs must pass all single-graph checks. The canonical IPv4 network and prefix length, prompt, issuer, device, realm, release, instance and global routing context must match exactly. The observation sets must differ. Every acquisition ID must be unique across all sources in both graphs, including every roster and QFP capture. Set and acquisition IDs have separate, case-sensitive namespaces.

The latest acquisition end on the before side must precede the earliest start on the after side. Equal endpoints fail. Sibling intervals within one graph may overlap. Repeated capture bytes and differences between ESP and QFP within a bundle are allowed. These are operator-supplied claims about separate observations. A digest binds the supplied bytes but cannot authenticate their origin or acquisition time.

## Read the comparison

The ASCII, tab-separated report starts with the observation sets and their full UTC intervals. The prefix digest and numeric root group ID have separate results. Group and adjacency rows follow in unsigned numeric order within each namespace. Group 7 and adjacency 7 can both occur. Matching uses only the typed numeric key, so a matching handle or next hop cannot join different IDs.

| Field | Meaning of `same` |
| --- | --- |
| `capture-digest` | Original capture bytes have the same SHA-256. Sidecar changes do not affect this column. |
| `membership` | Both groups have the same set of typed children. |
| `sequence` | The typed children also appear in the same order. |
| `bucket-targets` | Every local bucket position selects the same typed target and both vectors have the same length. Each graph supplies its own ordinal mapping. |
| `factor` | The hexadecimal anti-polarising factors have equal numeric values. |
| `descendants` | Both groups reach the same set of distinct adjacency IDs, in any discovery order. |
| `hardware-handle` | Both ESP observations report the same numeric handle. |
| `plane` fields | The same plane has equal interface names, numeric interface indexes or output UIDBs, next hops, MTUs or decoded encapsulation bytes in the corresponding columns. |

`different` marks an unequal value. Router group buckets and factors remain `unknown`. An absent QFP output UIDB gives `unknown` even if both sides omit it. F0 hardware handles are inapplicable and shown as `-`. Keys present on just one side receive `before-only` or `after-only`, with `-` in the remaining comparison cells and no plane rows. The four summary lists identify such keys, or show `-` for an empty list.

Each embedded report has a byte count and lowercase SHA-256 over the original bytes, including the final LF. A successful comparison exits 0 with empty stderr. Invalid or incomplete evidence exits 2 with an explanation on stderr and empty stdout.

## Try the synthetic examples

After [building](../README.md#toolchain-and-validation), run either Bash block from the repository root. Each copies the saved files unchanged into a private temporary directory. Both examples show adjacency 10 only before and adjacency 13 only after. Their interface, next hop and rewrite match, as does the router hardware handle. Those values cannot establish identity continuity. A one-sided key only describes reachability in the supplied graphs. It does not establish device creation or deletion.

### Catalyst F0

In group 101 the typed members change order and the local ordinals compensate, so `sequence` is `different` and `bucket-targets` is `same`. Group 9 keeps its slot totals while the bucket targets change order. Adjacency 11 changes its F0 next hop from `192.0.2.11` to `192.0.2.111`. This nested F0 dialect is synthetic and awaits device qualification.

```bash
(
    set -eu
    unset CDPATH
    root=$(pwd -P)
    example=$(mktemp -d)
    trap 'rm -rf -- "$example"' EXIT
    for input in "$root/fixtures/nested/catalyst-f0/"*.{source,capture}; do
        cp -- "$input" "$example/before-${input##*/}"
    done
    for input in "$root/fixtures/nested-comparison/catalyst-f0/"*.{source,capture}; do
        cp -- "$input" "$example/after-${input##*/}"
    done
    (
        cd -- "$example"
        "$root/bazel-bin/rattle_this" compare-nested-loadbalance catalyst-f0 \
            before-prefix.source before-prefix.capture 4 \
            before-group-shared.source before-group-shared.capture before-group-right.source before-group-right.capture \
            before-group-root.source before-group-root.capture before-group-left.source before-group-left.capture \
            before-leaf-12.source before-leaf-12.capture before-leaf-7.source before-leaf-7.capture \
            before-leaf-11.source before-leaf-11.capture before-leaf-10.source before-leaf-10.capture \
            --after \
            after-prefix.source after-prefix.capture 4 \
            after-group-left.source after-group-left.capture after-group-root.source after-group-root.capture \
            after-group-shared.source after-group-shared.capture after-group-right.source after-group-right.capture \
            after-leaf-13.source after-leaf-13.capture after-leaf-11.source after-leaf-11.capture \
            after-leaf-7.source after-leaf-7.capture after-leaf-12.source after-leaf-12.capture
    )
)
```

### Router ESP/QFP

The operator declares the hierarchy in version 2 rosters. For adjacency 11, the ESP next hop stays `192.0.2.11` while the QFP next hop changes from `192.0.2.211` to `192.0.2.11`. The two embedded reports retain the earlier disagreement and the later agreement. The comparison keeps each plane separate.

```bash
(
    set -eu
    unset CDPATH
    root=$(pwd -P)
    example=$(mktemp -d)
    trap 'rm -rf -- "$example"' EXIT
    for input in "$root/fixtures/nested/esp-qfp/"*.{source,capture}; do
        cp -- "$input" "$example/before-${input##*/}"
    done
    for input in "$root/fixtures/nested-comparison/esp-qfp/"*.{source,capture}; do
        cp -- "$input" "$example/after-${input##*/}"
    done
    (
        cd -- "$example"
        "$root/bazel-bin/rattle_this" compare-nested-loadbalance esp-qfp \
            before-prefix.source before-prefix.capture 4 \
            before-group-shared.source before-group-shared.capture before-group-right.source before-group-right.capture \
            before-group-root.source before-group-root.capture before-group-left.source before-group-left.capture \
            before-esp-12.source before-esp-12.capture before-qfp-12.source before-qfp-12.capture \
            before-esp-7.source before-esp-7.capture before-qfp-7.source before-qfp-7.capture \
            before-esp-11.source before-esp-11.capture before-qfp-11.source before-qfp-11.capture \
            before-esp-10.source before-esp-10.capture before-qfp-10.source before-qfp-10.capture \
            --after \
            after-prefix.source after-prefix.capture 4 \
            after-group-left.source after-group-left.capture after-group-root.source after-group-root.capture \
            after-group-shared.source after-group-shared.capture after-group-right.source after-group-right.capture \
            after-esp-13.source after-esp-13.capture after-qfp-13.source after-qfp-13.capture \
            after-esp-11.source after-esp-11.capture after-qfp-11.source after-qfp-11.capture \
            after-esp-7.source after-esp-7.capture after-qfp-7.source after-qfp-7.capture \
            after-esp-12.source after-esp-12.capture after-qfp-12.source after-qfp-12.capture
    )
)
```

Both reports leave identity continuity, flow selection and forwarding unknown. Coverage is partial. No device access, traffic distribution, deployment or service verdict is implied.
