# Rattle This

Rattle This is an offline network digital twin written in Rattle. It explains directional IPv4 reachability from normalized network evidence and compares the results for an approved set of flows across two snapshots. [Rattle language](https://github.com/anthropics/rattle)

## Synthetic campus demo

Run the demo from the repository root after building.

```sh
./bazel-bin/rattle_this explain fixtures/campus-before.snapshot fixtures/campus.targets
./bazel-bin/rattle_this compare fixtures/campus-before.snapshot fixtures/campus-after.snapshot fixtures/campus.targets
./bazel-bin/rattle_this explain fixtures/campus-missing.snapshot fixtures/campus.targets
```

| Flow | Baseline | Candidate | Incomplete capture |
| --- | --- | --- | --- |
| `student-portal` | Reachable | Blocked by distribution policy rule 10 | Unknown |
| `staff-portal` | Reachable | Reachable | Unknown |
| Decision | `clear` | `block` | `hold` |

The incomplete snapshot omits the distribution node's routing inventory. The tab-separated report includes a verdict and supporting evidence for each flow. Exit status `0` means the tool produced a valid report. Usage and input errors return `2`.

## Toolchain and validation

Build on x86-64 Linux with AVX2. The bootstrap script installs the pinned upstream source, Bazel, and a community build of the compiler whose SHA-256 matched independently reproduced builds. [Rattle prerequisites](https://github.com/anthropics/rattle/tree/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle) · [Compiler reproduction](https://github.com/anthropics/rattle/issues/13)

```sh
bash scripts/bootstrap-rattle.sh
.toolchain/bin/bazel build --lockfile_mode=error --jobs=2 //:rattle-this
.toolchain/bin/bazel test --lockfile_mode=error --jobs=2 --test_output=errors //:rattle_this_test
bash scripts/smoke.sh
bash scripts/smoke-reconciliation.sh
bash scripts/smoke-rib.sh
bash scripts/smoke-rib-receipt.sh
bash scripts/smoke-cef.sh
bash scripts/smoke-fp.sh
bash scripts/smoke-qfp.sh
bash scripts/smoke-qfp-provenance.sh
bash scripts/smoke-adjacency.sh
bash scripts/smoke-prefix-adjacency.sh
bash scripts/smoke-loadbalance.sh
bash scripts/smoke-nested-loadbalance.sh
bash scripts/smoke-nested-comparison.sh
```

To compare two saved observations of the same IPv4 prefix, use [the nested load-balance comparison examples](docs/ios-xe-nested-comparison.md). They show how to distinguish child order, local bucket targets and per-plane changes while preserving both original reports.

Fixture tests check expected outcomes for specific inputs. A formal proof checks a stated property under its assumptions. Rattle checks proof obligations over its intermediate representation and relies on a trusted front end. A build using `--unproved` skips those obligations. [Rattle verification model](https://github.com/anthropics/rattle#overview) · [Unproved builds](https://github.com/anthropics/rattle/tree/main/rattle#building-without-proofs)

[Architecture and scope](docs/architecture.md) · [Snapshot and target records](docs/records.md) · [Reconciliation and replay](docs/reconciliation.md) · [Offline IOS XE route inspection](docs/ios-xe-rib.md) · [Offline IOS XE CEF inspection](docs/ios-xe-cef.md) · [Offline IOS XE ESP inspection](docs/ios-xe-fp.md) · [Offline IOS XE QFP inspection](docs/ios-xe-qfp.md) · [QFP capture correlation](docs/ios-xe-qfp-provenance.md) · [ESP and QFP adjacency correlation](docs/ios-xe-adjacency.md) · [Direct prefix to adjacency correlation](docs/ios-xe-prefix-adjacency.md) · [Load-balanced prefix resolution](docs/ios-xe-loadbalance.md) · [Nested load-balance graphs](docs/ios-xe-nested-loadbalance.md) · [Engineering workflow](docs/engineering.md)
