# Distribution evidence for Linux verification artifacts

The Linux executable includes code from the Rattle runtime. Supply the upstream license and notice texts with any downloadable CI artifact and include them in its manifest. The artifact is scoped to verification of the named commit. A release requires separate authority and qualification.

The prior draft runs [51501225128](https://github.com/Tanveerahamed-Dev/rattle-this/actions/runs/51501225128) and [51501681770](https://github.com/Tanveerahamed-Dev/rattle-this/actions/runs/51501681770) were canceled before artifact publication to apply this requirement. The repaired candidate's receipt checks and Linux packaging rejection and replay isolation checks passed before cancellation. Its proof run, native artifact upload, and held-out verification did not complete in that attempt.

This candidate preserves those checks and adds notices without changing the Rattle engine or fixtures. Validate the complete build and replay again at the new test-merge tree, and check that notices and hashes are present in the downloaded archive.
