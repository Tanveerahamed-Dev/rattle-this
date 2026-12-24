# First review of QFP optional metadata

Draft PR #14 candidate `13941f57ffa5664dcaf156ad0cb3755570c7f56e` was placed on behavioral **Hold** after its source integration review. The test merge `650d64a5b6cb862a07330e952761676d40dfef76` and candidate share tree `99c934ba3c7565b01bff93cc4f493bf80db9bfe1`. [Original CI run](https://github.com/Tanveerahamed-Dev/rattle-this/actions/runs/51618099319)

A Windows Rust-compatible proxy reproduced the defect on the first candidate. An otherwise valid leaf followed by `Adj Type: :` returned exit 0 and a report. The second colon served as a delimiter, leaving no metadata payload. The approved contract requires a nonempty value and exit 2 with empty stdout for this capture.

The repair checks for a nonempty payload after either supported delimiter form in leaf, uRPF, and OCE metadata. The regressions cover both forms with valid values and reject missing payloads. The exact query and hardware leaf fields retain their existing interpretation. A fresh locked native build and independent verification apply to the repaired candidate.
