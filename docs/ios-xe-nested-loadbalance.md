# Resolve a saved nested IPv4 load-balance graph

`resolve-nested-loadbalance` takes a profile, a prefix source and capture, the number of group definitions, all group source/capture pairs, and all distinct leaf bundles. The group count includes the root and ranges from 2 to 8. Each group has 2–8 typed children. Supply one definition per group and one evidence bundle per reachable adjacency. The leaf limit is `7 × group count + 1`, with an absolute limit of 57 leaves, 64 edges, and 246 input files.

Run either example from the repository root. They supply groups and leaves in shuffled order.

## Synthetic Catalyst F0

```sh
(
    cd fixtures/nested/catalyst-f0 || exit
    ../../../bazel-bin/rattle_this resolve-nested-loadbalance catalyst-f0 \
        prefix.source prefix.capture 4 \
        group-shared.source group-shared.capture group-right.source group-right.capture \
        group-root.source group-root.capture group-left.source group-left.capture \
        leaf-12.source leaf-12.capture leaf-7.source leaf-7.capture \
        leaf-11.source leaf-11.capture leaf-10.source leaf-10.capture
)
```

This synthetic profile extends the [F0 loadinfo grammar](ios-xe-loadbalance.md) with typed group children. Each ordered `Next Object Type` token corresponds to the `Next obj handle` token in the same position. The reader keeps each group's bucket vector and local slot counts. Each group requires an empty hash algorithm, all-zero colors, in-range ordinals, and at least one bucket per child, up to 256 buckets. Cisco's published example documents F0 direct members and group-local buckets. The nested F0 dialect requires separate device qualification. [Cisco Catalyst F0 loadinfo example](https://www.cisco.com/c/en/us/support/docs/cloud-systems-management/catalyst-center/225615-troubleshoot-sda-forwarding-north-south.html)

## Router ESP/QFP with operator rosters

```sh
(
    cd fixtures/nested/esp-qfp || exit
    ../../../bazel-bin/rattle_this resolve-nested-loadbalance esp-qfp \
        prefix.source prefix.capture 4 \
        group-shared.source group-shared.capture group-right.source group-right.capture \
        group-root.source group-root.capture group-left.source group-left.capture \
        esp-12.source esp-12.capture qfp-12.source qfp-12.capture \
        esp-7.source esp-7.capture qfp-7.source qfp-7.capture \
        esp-11.source esp-11.capture qfp-11.source qfp-11.capture \
        esp-10.source esp-10.capture qfp-10.source qfp-10.capture
)
```

Each router group uses a v2 operator roster with these exact ordered records. Every roster repeats the same prefix, raw prefix-capture digest, and numeric root. Each leaf follows the [ESP/QFP adjacency profile](ios-xe-adjacency.md). Router buckets are `unknown`.

```text
rattle-loadbalance-roster 2
prefix CIDR
prefix-sha256 LOWERCASE_SHA256
root ROOT_ID
group GROUP_ID
members N
member TYPE ID
member TYPE ID
```

The supported child types are `OBJ_LOADBALANCE` and `OBJ_ADJACENCY`. Their numeric IDs are separate keys. The example has a shared subgroup and a shared leaf, and uses 7 for both a group and an adjacency. It preserves one ESP/QFP next-hop disagreement.

## Validation and report

Use an [adjacency source sidecar](ios-xe-adjacency.md) for every capture or roster. Context claims and prompt labels must agree, and acquisition IDs must be globally distinct. The prefix interval ends before the root starts. Each parent interval ends before each child starts, including children shared by later parents. ESP precedes QFP within each router leaf bundle. Siblings can overlap.

The report lists groups and unique adjacencies in breadth-first discovery order, preserving child order within each group. Each group's descendant set lists distinct reachable adjacency IDs in global discovery order. Cycle, missing, extra, duplicate, malformed, or incompatible evidence returns exit 2 with empty stdout. The earlier flat resolver continues to require direct leaves.

The graph shows declared membership and saved evidence. Bucket slots stay local to their group. `flow-selection` and `forwarding` are `unknown`, with `coverage partial`. Handle lifetime, cross-plane convergence, and actual packet behavior require independent evidence.
