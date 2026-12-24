# Architecture

Rattle This compares the modeled IPv4 forwarding outcomes for a fixed list of directional flows. It reads normalized snapshots of links, endpoint attachments, installed routes, and policy. A reviewer can prepare a candidate snapshot by modeling a proposed change, then inspect where and why the evaluated outcome differs from the baseline.

```mermaid
flowchart LR
    Baseline[Baseline snapshot] --> Before[Evaluate baseline]
    Candidate[Candidate snapshot] --> After[Evaluate candidate]
    Flows[Approved flow list] --> Before
    Flows --> After
    Before --> Compare[Compare outcomes and evidence]
    After --> Compare
    Compare --> Review[Reviewer decision]
```

## Evaluation

1. Validate snapshots and target records. Resolve each flow's source and destination endpoint attachments.
2. Evaluate policy in the active VRF at every visited node, including the destination. At forwarding nodes, select the longest matching installed prefix and follow its directed adjacency. Evaluate equal-length next-hop choices as separate branches.
3. Stop each branch when its path reaches the destination, encounters a modeled blocker, or needs additional evidence. Include source record line references in the explanation.
4. Combine the outcomes of the branches. Compare the baseline and candidate decisions for each flow in target file order.

| Outcome | Meaning |
| --- | --- |
| Reachable | Every evaluated branch reaches the destination under the modeled forwarding and policy rules. |
| Blocked | Every evaluated branch is blocked under the model. |
| Mixed | At least one branch is reachable and at least one is blocked. |
| Unknown | At least one branch cannot establish delivery or a blocker. Causes include missing evidence, a routing loop, endpoints in different VRFs, or exhaustion of the search budget. |

A complete routing table without a matching route produces Blocked. A missing routing table produces Unknown. The evaluator limits each flow to 32 traversed hops per branch and 256 scheduled path states in total. A verdict applies to its directional flow and snapshot. Review return traffic with a separate target. Service health and actual device state require their own evidence.

## Change decision

An expected `permit` requires delivery on every selected branch. An expected `deny` requires every selected branch to be blocked. A conclusive counterexample violates the expectation, even when another branch makes the aggregate outcome Unknown. If the evaluator finds no counterexample and some evidence is unresolved, the expectation is unresolved.

| Decision | Evidence in the supplied targets |
| --- | --- |
| `clear` | Every expectation is satisfied. |
| `block` | At least one expectation has a conclusive counterexample. |
| `hold` | At least one expectation is unresolved and no violation is established. |

The decision covers the supplied target list. Use the branch reasons and evidence lines to locate the forwarding or policy decision behind it.

`explain`, `compare`, and `reconcile` use the same branch classifier and precedence step. The Rattle build checks their contracts in [the report implementation](../src/report.rt) against the [AnTT branch specification](../specs/Lib.antt). The classifier ranks agreement as `0`, unresolved evidence as `1`, and a counterexample as `2`. The precedence step returns the larger rank. An empty internal trace is unresolved. The contracts cover the two scalar functions. The decision adapters, traversal, and report serialization are exercised by runtime checks. Forwarding correctness and observation completeness remain separate obligations.

## Scope

| Area | Initial model | Additional work |
| --- | --- | --- |
| Evidence | Versioned normalized records with source input lines | Live collection, device parsers, observation integrity, and capture coverage |
| Endpoint and topology | Explicit endpoint attachment and directed adjacency | Endpoint identity across snapshots, discovery, and layer-2 forwarding |
| Forwarding | Directional IPv4 paths, VRF context, longest-prefix match, and equal-length branches | Recursive next-hop resolution, VRF leaking, policy-based routing, IPv6, tunnels, and hardware-specific ECMP behavior |
| Policy | Ordered permit/deny rules with explicit defaults | Stateful firewall behavior, NAT, and vendor-specific policy models |
| Change review | Baseline and candidate outcomes against flow expectations and a scoped `clear`, `block`, or `hold` decision | Service probes, approval workflows, deployment, and post-change reconciliation |
| Validation | Synthetic deterministic replay with expected outcomes | Device comparisons and application proofs with stated assumptions |

The [record format](records.md) defines the input boundary and how a snapshot declares the evidence it covers.

## Path to commercial qualification

Each capability needs observable acceptance on the intended user path and independently derived reference outcomes. Advance the model in this order so downstream decisions can reuse the same evidence.

1. **Snapshot integrity and identity.** Bind replay to captured bytes and normalization versions. Establish which observations support endpoint identity, attachment, and completeness across revisions. Ambiguous identity and admission failures must remain visible to the evaluator.
2. **Packet and service behavior.** Extend the path model through routed and switched forwarding, policy transformations, service handling, and return traffic. Compare results against independent device observations that cover ordinary and adverse cases. Keep unknowns where evidence or model coverage runs out.
3. **Change and reconciliation.** Keep baseline, proposed, and observed state separately replayable. Evaluate scoped expectations and adverse effects at each change checkpoint. Require evidence of recovery before closing a failed change.
4. **Operation and delivery.** Qualify capture readers and extensions, publication and recovery, supported deployment paths, and realistic workload limits. Exercise interruptions and retries through the actual package. Record the operating envelope and evidence behind release decisions.

Use the [engineering workflow](engineering.md) to freeze each scope, preserve failures, and correct gaps in the product, specification, or verifier.
