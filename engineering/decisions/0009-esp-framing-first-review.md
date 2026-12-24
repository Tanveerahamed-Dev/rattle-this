# First review of ESP capture framing

The first behavior verdict for draft PR #12 candidate `4321b470eec53e7f88a3a78e97768efbea5b3071` was **Hold**. The test merge `a78dfeea23a64bc248380e476cc33509a6878d4c` and candidate share tree `22be28b2404842e5707fef59c8478a366d61a62b`. [Original CI run](https://github.com/Tanveerahamed-Dev/rattle-this/actions/runs/51519215613)

The initial Windows Rust-compatible proxy reproduced successful reports for an unexpected command at a dotted prompt, an explicit other IPv4 table banner, and an IPv6 prefix with an adjacent arrow. The expected result for each is exit 2 with empty stdout. The IPv6 arrow was interpreted as a terminal prompt. The dotted command and explicit table banner were withheld as ordinary body rows. Both new regression tests failed on the initial source.

The repair lets a CIDR-shaped prefix distinguish a malformed row from a dotted prompt. A recognizable command tail takes precedence. The existing IPv4 table markers and IPv6 prefix checks apply before prompt decoding, including compact IPv6 arrows. Valid prompt forms and malformed CIDR body rows have separate positive regressions. A fresh locked build and independent acceptance apply to the repair.
