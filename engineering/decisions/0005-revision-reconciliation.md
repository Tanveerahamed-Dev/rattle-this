# Revision comparison and replay

Use independently loaded full snapshots for baseline, proposal, and observation. Each is replayable with a versioned parser and an exact-byte digest. A parent-addressed event log could reduce duplicate state and describe chronology. It would also require ancestry validation, deterministic materialization, recovery, and separate coverage proofs. Full snapshots give the operator independent role evidence first.

Version 2 models explicit endpoint claims in one namespace. Preserve positive claims and contradictions, and distinguish established absence from missing coverage. Treat a proposal or observed model as a conditional evaluation. Source authentication, effective and knowledge time, immutable persisted revisions, and historical incarnation are separate obligations. Bind the role and exact input bytes through the replay plan. [Operator contract](../../docs/reconciliation.md)

Track the Bazel `9.3.1` lock recovered from the preceding independently exercised Linux artifact. Configure build and test steps to reject dependency drift and verify the tracked bytes before and after the build. The pinned source checkout, pinned compiler digest, notice inventory, and explicit artifact identity remain required.

This is a bounded child of the verification foundation. Independent acceptance must verify the combined tree, unchanged version 1 behavior, all three role pairings, conflict and missing coverage, exact-byte replay, altered-role and altered-content rejection, and the dependency lock. Preserve predecessor admission as a separate check before integrating to main.
