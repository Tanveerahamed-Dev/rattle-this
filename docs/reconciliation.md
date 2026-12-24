# Reconcile and replay a change

Use three normalized snapshots to compare the baseline, proposed, and observed state for a fixed target list.

```sh
./bazel-bin/rattle_this reconcile \
  fixtures/reconciliation/baseline.snapshot \
  fixtures/reconciliation/proposed.snapshot \
  fixtures/reconciliation/observed.snapshot \
  fixtures/reconciliation/campus.targets
```

In this example, the portal's observed attachment matches the proposed attachment. The student flow still matches the baseline reachability outcome because the proposed deny is absent from the observed model. The staff outcome is unchanged. The attachment, forwarding, and policy conclusions have separate evidence.

## Version 2 snapshots

Replace the version 1 header with `rattle-snapshot 2 NAME NAMESPACE`. Use the same namespace for all three snapshots. The namespace identifies the operator's endpoint identifier domain. Use a new identifier for a replacement endpoint. An address, a label, or a location alone cannot establish continuity across namespaces or owners.

Version 2 supports all the version 1 forwarding records. It also supports `endpoint-inventory`, an operator-supplied statement that the snapshot covers the entire endpoint namespace. An omitted identity has state `absent` only when this record is present. Otherwise it is `unknown`. An `endpoint` row asserts a local attachment. Repeated identical claims preserve every source line. Distinct locations for the same identity, or different identities claiming the same IPv4 address in the same VRF, produce `ambiguous`. Separate VRFs can reuse an address.

Identity evidence comes from the input for that role. Locally inconsistent claims remain visible. An absent, unknown, or ambiguous endpoint leaves affected flow evaluation unresolved. Unrelated conflicts leave other targets evaluable. A verified policy failure still blocks its target. An observed snapshot describes the result of evaluating the supplied observations. Captured bytes, namespace, and attachment assertions alone do not authenticate a source or witness traffic, history, or deployment execution.

## Reconciliation report

The header is `rattle-report 2 reconcile`. Existing `target`, `flow`, `branch`, `hop`, and `decision` rows retain their shape. A case produces these additional rows, with spaces shown here in place of tabs.

```text
revision ROLE NAME NAMESPACE SHA256
input targets SHA256
identity ROLE ENDPOINT present|absent|unknown|ambiguous ADDRESS NODE VRF
identity-evidence ROLE ENDPOINT LINE
pair endpoint|flow ID LEFT_ROLE RIGHT_ROLE same|different|unresolved
reconciliation endpoint|flow ID unchanged|matches-proposed|matches-baseline|drift|diverged|indeterminate
```

The report records baseline/proposed, baseline/observed, and proposed/observed pairs independently. Endpoint comparison uses the attachment's IPv4 address, node, and VRF or established absence. Flow comparison uses the modeled forwarding outcome. Read the trace rows to compare individual paths and policy evidence. Any unresolved pair makes the three-way classification indeterminate. The known pairs remain visible. A match describes state equality for that field and scope. `drift` means baseline and proposal agree on the field and the observed value differs.

## Verify an exact replay

Freeze the expected input hashes in a file with exactly these five lines, substituting 64 lowercase hexadecimal digits for each digest. The first report records the required hashes. [SHA-256 standard](https://csrc.nist.gov/pubs/fips/180-4/upd1/final)

```text
rattle-replay 1
baseline BASELINE_SHA256
proposed PROPOSED_SHA256
observed OBSERVED_SHA256
targets TARGETS_SHA256
```

Run `rattle-this replay PLAN BASELINE PROPOSED OBSERVED TARGETS` with the same admitted bytes. The output matches `reconcile` byte for byte. An invalid plan or role mismatch returns exit status `2` before it writes any report. Changing a comment or line endings changes the revision hash. Keep the trusted plan and the recorded toolchain or executable identity with the captured inputs. In this initial implementation a reconciliation report is limited to 32 MiB.
