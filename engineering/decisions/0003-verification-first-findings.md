# First verification-control review

The independent behavior and integration verdicts for candidate `30c713185207bd822417e182d5f0e2d777edac24` were **Hold**. The test-merge commit was `d26c2c349cd2c021262d7d3adeffed1af8778662`, tree `d42d5fc6214249beb04543bdc114cd1cf66064ef`. Both reviews confirmed that the engine and fixture sources were identical to the public baseline. The findings concern the new verification controls.

| Finding | Repair requirement |
| --- | --- |
| An upstream Git status failure can leave the clean-source check with an empty value. Tracked index flags can hide changed source. | Fail before build if Git cannot inspect the checkout or reports special index flags. Exercise the check against a corrupt index and preserve the rejected attempt. |
| Metadata commands embedded in `printf` can fail while the packaging script succeeds. | Collect and validate identity fields before creating the artifact directory. Exercise the missing-compiler path and require an error with no artifact. |
| Bash can resolve a relative output name through `CDPATH` or interpret `-` as the previous directory. | Anchor output to the invoking directory before any copies or replay. Test both alternate directory resolution and the literal name `-`. |

Keep these first verdicts with the original draft candidate. A fresh review and CI run apply to the repaired candidate. The public artifact preserves a replay of the campus comparison. The separate CLI smoke exercises incomplete evidence and invalid input against tracked fixtures and retains its results in the workflow log. Neither workflow output grants independent admission or branch enforcement.
