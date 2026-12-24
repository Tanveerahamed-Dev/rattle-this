# Public bootstrap

The first public candidate is [`f9c576c`](https://github.com/Tanveerahamed-Dev/rattle-this/commit/f9c576c74f0ac57323558584a4236712af7ea8cd). It established a Linux Rattle CLI for normalized offline IPv4 evidence and a synthetic campus change. The project will use the [engineering workflow](../../docs/engineering.md) for candidate acceptance.

| First independent review | Disposition |
| --- | --- |
| Public source and fixture review | The sample expectations are consistent with the source. The published fixture addresses are reserved for documentation. |
| Runtime and artifact qualification | Hold until an independently executed native artifact run produces replayable evidence. [Initial CI run](https://github.com/Tanveerahamed-Dev/rattle-this/actions/runs/51499718027) |
| Evidence identity | Snapshot names and line references can survive a byte change. Qualify with the executable and exact input bytes or verified content hashes. |
| Toolchain integrity | Pinning the upstream commit alone allows locally changed files in a reused checkout. Qualify with a clean checkout and the pinned compiler digest. |

The review verdict applies to the initial candidate. Record later results against their own source and executable identities. Linux is the current target. Windows and desktop delivery need their own compatibility evidence.
