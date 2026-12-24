# Rattle This working agreement

Follow the [engineering workflow](docs/engineering.md) for repository changes. This file applies to the whole repository.

- Keep each change bounded. Start from the verified base in an isolated worktree or checkout. Assign one writer per change and parallelize independent investigation, review, and verification.
- Recover the operator's goal, approved behavior, supported inputs, and prior failure evidence. For a consequential choice, compare two materially different designs against the user outcome before committing to one. Check the current dependency graph where available and verify decisive impacts against source.
- Freeze observable acceptance predicates before implementation. Have an independent reviewer derive expected values from the approved behavior and synthetic inputs.
- Sequence changes with shared dependencies. Reproduce a defect, protect the failing case with a regression, repair its cause, and demonstrate behavioral equivalence before simplifying. Keep performance changes separate from correctness repairs.
- Write the product in original Rattle. Keep evaluation deterministic and keep clocks, persistence, interface code, and optional AI outside its decisions. Carry identity, time, source evidence, and uncertainty through the model where the input supports them. Make invalid states hard to express with types and restricted constructors. Use external products as behavior references and retain public contracts, license notices, safety rationale, and sources for protocol exceptions.
- Give reviewers and the verifier the exact artifact and input identities. Collect their first verdicts before showing the writer's explanation or another verdict. Require an independent verifier to run the real user path before accepting a candidate.
- Bind acceptance to the base commit, head commit, test-merge commit and tree where applicable, tested artifact, inputs, and toolchain. Repeat affected checks on any change to those identities.
- Retain failed first verdicts, dissent, counterexamples, and retry evidence. A repair receives a fresh candidate identity and independent rerun. Follow the bounded repair and infrastructure retry rules in the workflow.
- Preserve approved requirements and checks throughout a repair. Put requirement upgrades through separate review and approval before applying them.
- Record material engineering decisions and their verification evidence in a durable authorized location. Keep public records limited to material suitable for public disclosure.
- Report runtime tests, formal obligations, independent acceptance, and release status with their own evidence. Treat GitHub rules and independent status publication as commissioned capabilities that require verification.
- Resolve reversible engineering choices within scope. Escalate authority boundaries and material product choices. Revalidate the exact target and existing authorization before external or irreversible action.
