# Architecture and engineering inputs

The maintainer directed Rattle This to apply the existing network twin's architecture and quality system to a new public implementation. The adopted baseline supplies the durable evidence and engineering contracts. The separately authorized architecture revision extends the design with explicit capability boundaries, revision-linked proofs, fault recovery, scale, and governance. Each capability needs its own implementation and acceptance evidence.

| Decision | Application to Rattle This |
| --- | --- |
| Language | Use original Rattle for the twin. Specify required behavior independently of language. The current native target is x86-64 Linux. |
| Decision engine | Keep one deterministic calculation over explicit observations. Preserve identity, source, and scope. Represent missing or conflicting evidence explicitly. Keep agents outside the runtime decision. |
| Workflow | Start with a CLI that takes normalized snapshots and a target manifest. A live collector would add platform parsing, access, and qualification before the first change review could run. Use the offline contract as the stable seam for later readers. |
| Verification | Use a proof-checking Rattle build and exercise that executable. A second test target that skips proofs could provide faster feedback but would create another artifact for review. The initial proof-checking build completed on a standard Linux runner, so retain one candidate binary. |
| Promotion | Freeze behavior and independence obligations before candidate work. Gate promotion on the artifact, its test and proof scope, held-out evidence, and permitted integration authority. |

The current engine implements the [offline IPv4 profile](../../docs/architecture.md). Identity continuity, broader behavior, verified storage and recovery, performance limits, and deployment remain separately qualified capabilities. The [engineering workflow](../../docs/engineering.md) records the required gates and the scope of the local receipt checker.
