# Second IOS XE RIB review

The independent behavior verdict for PR #4 candidate `25c5508010ba5f319d06ee64d6df93c186455b3d` (tree `4d8575945c4577cdf9dd0286f46dff35e07bdb69`) was **Hold**. The [first verdict](0006-rib-first-review.md) remains part of the record.

The candidate rejected controls after a recognized prompt. A carriage return or form feed inside the hostname prevented prompt recognition and returned a successful report with an ordinary withheld row. The Windows Rust-compatible proxy reproduced both cases and failed the expanded framing regression.

The repair identifies the first prompt delimiter and checks for a damaged prompt before accepting a hostname or command. Reports still withhold pager markers and malformed body rows. The regression covers controls around the prompt, accepts valid LF and CRLF prompts, and checks those withheld-record cases. A fresh native build and independent verification are required.
