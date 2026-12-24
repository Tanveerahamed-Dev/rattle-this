# Engineering workflow

Rattle This uses a dark factory workflow in which engineering agents can investigate, implement, and repair work within approved scope. Acceptance requires an independent verdict on the exact candidate and evidence that another reviewer can replay. The workflow draws on Lauren Tan's pstack `0.15.51` at upstream commit `6e5454d3122958dd6a90e7299668a37cf2440ec3`. [Pinned pstack guide](https://raw.githubusercontent.com/cursor/plugins/6e5454d3122958dd6a90e7299668a37cf2440ec3/pstack/README.md) · [Version manifest](https://raw.githubusercontent.com/cursor/plugins/6e5454d3122958dd6a90e7299668a37cf2440ec3/pstack/.cursor-plugin/plugin.json)

## Roles

| Role | Responsibility |
| --- | --- |
| Coordinator | Bound the work, verify the base, assign roles, resolve ordinary engineering choices, and collect verdicts. |
| Writer | Own the change in an isolated worktree or checkout. Produce one coherent candidate and supply a reproduction command and evidence. |
| Independent reviewers | Inspect correctness, scope, and evidence against the frozen requirements. Record their own first verdicts and supporting evidence. |
| Expectation custodian | Freeze the baseline and independently derived expectations before candidate exposure. Keep held-out cases outside writer custody. |
| Independent verifier | Work from a clean checkout of the candidate or test-merge tree. Derive or check expected values independently, execute the acceptance checks, and save observed results. |
| Maintainer | Approve material changes to product scope or requirements and authorize consequential actions when required. |

The coordinator leads through Codex and assigns one writer per candidate, including integration. Assign behavior and integration review to separate read-only participants outside the writing role. Assign verification separately. Give each the requirement, exact candidate, and required inputs. Collect their first verdicts before they see the writer's explanation or one another's conclusions. When authorized, Dot can provide read-only research, dependency evidence, counterexamples, check summaries, defect history, or handoff material. Acceptance comes from independently checked evidence.

## Define and freeze the checks

1. Confirm the repository, exact base, approved behavior, worktree state, and explicit authority for any planned external action. Define what users should observe through the normal entry point.
2. Freeze acceptance predicates, required checks, and the intended evidence before implementation. Derive expected values independently from the approved behavior and known inputs. For a change to the evaluator, include the relevant contrary and incomplete-evidence cases.
3. Record the environment, pinned dependency versions, input identities, and verification commands. Separate proposals to upgrade requirements from candidate results under the current requirements. Approve and record a new requirements baseline before using it to qualify a candidate.

## Identify and verify the candidate

- Record the base commit `B`, candidate head `H`, and their tree IDs when issuing the candidate for review. On a pull request, record the test-merge commit, its exact tree, and its relationship to `B` and `H`. Use the corresponding integrated tree for integration checks.
- Record the executable or other deliverable and its digest, invocation, inputs and their digests, and toolchain. Run acceptance on the intended user path. For CLI behavior, build the Rattle executable and exercise its public commands with known inputs.
- Bundle the applicable third-party notices with a downloadable executable. The Linux CI bundle includes notices and license texts from the pinned Rattle runtime source and records their digests.
- Save the run outcome for every required check. Treat a skip, failure, timeout, or missing evidence as open. Keep the original checks and expected values intact through candidate repair.
- Write the full required check roster and predecessor obligations for the attempt. Apply formatting, strict lint, locked builds, behavior and mutation tests, independent references, adverse cases, supported-platform compatibility, and real user workflow checks where applicable. Exercise deliberate rejection and a legitimate alternative when changing a guard. Treat exposed fixture cases as regression evidence and use separately held cases for independent behavior verification.
- Revalidate `B`, `H`, the test-merge tree, and the release or merge target immediately before any authorized integration. A changed base, head, merge tree, artifact, or relevant input requires independent verification of the new candidate against the frozen checks. Record the actual integrated commit and tree when available.

## Handle a failed check

Preserve the first failure, dissent, and supporting output before changing the candidate. Record whether the evidence establishes a cause and identify a discriminating check when it remains unconfirmed. Give repairs to the bounded writer and send the changed candidate back for independent review and rerun.

Where bounded autonomous execution has been commissioned, allow at most three candidates for one parent, including the initial candidate and two repairs. Allow one retry for an independently confirmed infrastructure failure on the same candidate. A repeated failure on the same premise triggers a fresh investigation. Park unresolved work after the allowed attempts. Keep partial passes with their scope and retain broader open checks. Signing, merge, release, spending, and changes to protected gates require their own authorization.

## Maintain a durable evidence record

Move material decisions and evidence from chat into an authorized project record before marking the change accepted. Include these fields.

- The approved requirement version, frozen acceptance predicates, and independently derived expected values.
- The candidate and tested artifact identities, inputs, toolchain, commands, and check results.
- First verdicts, counterexamples, dissent, and the related repair or retry history.
- The decision, its scope, open risks or checks, responsible owner, and next action.
- The last verified revision, outstanding proof, resource cost, remaining attempts, and next permitted action. Maintain source, architecture, behavior, research, failures, operations, and verification records outside chat. Distinguish source-only, built, verified, integrated, qualified, and released.

Use synthetic examples and redact secrets or sensitive network data in public records. Keep private capture evidence in authorized storage with access appropriate to the data.

Use the [receipt profile](../engineering/profile.json) and [receipt checker](../engineering/check_receipt.py) to check a local evidence bundle. The verifier receives the attempt, executable digest, and frozen expectations digest from their respective custodians. Supply the frozen commit for a bootstrap attempt, or the exact base, head, and test-merge IDs for a pull request. Run the checker from a trusted copy with the protected profile for the attempt. A candidate that proposes a new checker or profile still uses the existing rules for its own admission.

The checker validates the exact Git tree, compiler and executable, declared actor separation, and supporting evidence hashes. Keep separate behavior and integration verdicts in the review evidence. The present checker validates its hash and declared submitting actor. It relies on independent custody and review to establish who produced the component verdicts and what they demonstrate. Run the verifier's adverse tests with `python3 -B -m unittest discover -s engineering -v`.

## Distinguish verification from integration

The [proposed Assisted admission seed](admission.md) defines the supported Linux roster and the maintainer-controlled activation evidence. Its hosted CI evidence applies to the tested revision. Effective GitHub protection and the independent manual decision each need their own verification.

GitHub Actions builds the Rattle target on Linux, runs Rattle tests, and exercises the CLI against synthetic snapshots. Independent review and verification are required by this project's acceptance process. Verify active repository rules and their exact check contexts before claiming branch protection. Verify that the independent identity can publish a status for the tested candidate before relying on that status at integration. [Current workflow](../.github/workflows/ci.yml)

Use native x86-64 Linux with AVX2 for verified build and integration work. Windows compatibility remains open. Runtime tests establish behavior on their stated inputs. For critical behaviors, formal verification evidence names the property, exact model and artifact, qualified tool and command, trusted assumptions, verified bounds, reachable states, useful completion, and recovery under explicit faults. Trace the property into implementation and identify the covered forwarding features and evidence assumptions. An open goal or timeout leaves the obligation open. State the coverage of Rattle's intermediate representation obligations and the trusted front end. [Toolchain instructions](../README.md#toolchain-and-validation) · [Rattle verification model](https://github.com/anthropics/rattle#overview)
