# Input records

Provide ASCII text separated by whitespace. Blank lines and comment lines beginning with `#` are allowed. Identifiers are 1–64 characters drawn from letters, digits, `_`, `.`, and `-`. Each file can contain up to 1 MiB. A snapshot supports 4,096 records after its header, and a target file contains 1–128 flows.

## Snapshot version 1

The first record identifies the format version and names the snapshot.

```text
rattle-snapshot 1 NAME
node NODE
endpoint ID IPV4 NODE VRF
routes NODE VRF
route NODE VRF CIDR NEXT_NODE
link FROM TO
policy NODE VRF permit|deny
rule NODE VRF SEQ permit|deny SRC_CIDR DST_CIDR any|tcp|udp|icmp any|PORT
```

| Record | Meaning |
| --- | --- |
| `node` | A modeled device or forwarding node. |
| `endpoint` | An endpoint attached to a node and VRF with the given IPv4 address. |
| `routes` | A declaration that the installed IPv4 routes for the node and VRF are complete. |
| `route` | An installed prefix and its next forwarding node. Write the CIDR using the network address. Use `0.0.0.0/0` for the default route. |
| `link` | A directed adjacency from `FROM` to `TO`. Add a separate record for the opposite direction when the snapshot has that evidence. |
| `policy` | A declaration of complete policy for this node and VRF, with its default decision. |
| `rule` | A policy rule tested in sequence number order. The first matching rule decides the flow. `any` matches any value in the protocol or port field. An ICMP rule requires `any` for the port. |

A `routes` record with no entries describes a known empty route table. A missing coverage declaration describes unknown evidence. The same distinction applies to a declared policy with no rules and an undeclared policy.

## Targets version 1

```text
rattle-targets 1
flow ID SOURCE_ENDPOINT DEST_ENDPOINT tcp|udp|icmp PORT permit|deny
```

The endpoint fields reference named attachments in each snapshot. TCP and UDP use a destination port from 1 through 65535. ICMP uses `0`. Use `permit` to expect delivery and `deny` to expect the flow to be blocked. Add a separate `flow` record for the return direction when it matters to the change.

## Reports

The report uses tab-separated fields and preserves target order. The forms below show fields separated by spaces for readability. Input lines, branch numbers, and hop numbers are one-based. A `-` indicates a missing line reference.

```text
rattle-report 1 explain|compare
snapshot ROLE NAME
target FLOW TARGET_LINE
change FLOW EXPECTED BEFORE_OUTCOME AFTER_OUTCOME ASSESSMENT
flow ROLE FLOW EXPECTED OUTCOME FINDING SOURCE_LINE DESTINATION_LINE
branch ROLE FLOW BRANCH OUTCOME REASON
hop ROLE FLOW BRANCH HOP NODE NODE_LINE POLICY_SCOPE_LINE POLICY_VERDICT_LINE ROUTES_LINE ROUTE_LINE LINK_LINE
decision ROLE clear|block|hold
```

The role is `current` for `explain`, and `before` or `after` for `compare`. `target` points to a line in the target file. The evidence lines in `flow` and `hop` point to the snapshot for the row's role. `POLICY_SCOPE_LINE` points to the `policy` declaration. `POLICY_VERDICT_LINE` points to a matching `rule`, or repeats the policy declaration line when its default applies. `ROUTES_LINE` points to the route table completeness declaration.

For a durable comparison, run `bash scripts/record-case.sh NEW_DIRECTORY EXECUTABLE BEFORE AFTER TARGETS`. The directory contains the executable and captured input bytes, report, error output, exit status, and SHA-256 manifests. The executable reads the captured copies. Keep case directories containing sensitive network data in authorized local storage.

`change` appears during comparisons. Its assessment is `regression`, `improvement`, `unchanged-match`, `unchanged-mismatch`, `changed-mismatch`, or `indeterminate`. These assessments compare the expectation and outcome. Inspect the associated traces for changes to the path or evidence.

[Snapshot version 2](reconciliation.md) adds namespaced attachment evidence and three-role reconciliation. Existing version 1 inputs and reports remain supported.
