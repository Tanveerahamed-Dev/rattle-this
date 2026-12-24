"""Harmless refusals for the Linux admission roster and its input policy."""

import copy
import hashlib
from pathlib import Path
import tempfile
import unittest

import check_admission as gate


class AdmissionTests(unittest.TestCase):
    def setUp(self):
        self.policy = {"repository_id": "1"}
        self.env = {
            "GITHUB_REPOSITORY_ID": "1", "GITHUB_SHA": "a" * 40,
            "GITHUB_WORKFLOW_SHA": "a" * 40,
            "GITHUB_WORKFLOW_REF": "owner/repository/.github/workflows/ci.yml@refs/pull/2/merge",
            "GITHUB_EVENT_NAME": "pull_request", "GITHUB_BASE_REF": "main",
            "GITHUB_RUN_ID": "3", "GITHUB_RUN_ATTEMPT": "2",
        }
        self.binding = gate.run_binding(self.policy, self.env)
        self.jobs = sorted(gate.JOBS)
        self.results = {
            name: {"result": "success", "outputs": {"binding": self.binding}}
            for name in self.jobs
        }

    def test_current_full_roster_succeeds(self):
        gate.check_admission_event(self.env)
        gate.check_results(self.results, self.binding, self.jobs)

    def test_missing_substituted_and_unexpected_jobs_refuse(self):
        missing = {name: result for name, result in self.results.items() if name != "proof"}
        substituted = {**missing, "alternative": self.results["proof"]}
        extra = {**self.results, "alternative": self.results["proof"]}
        for results in (missing, substituted, extra):
            with self.subTest(jobs=list(results)), self.assertRaisesRegex(ValueError, "dependency roster"):
                gate.check_results(results, self.binding, self.jobs)

    def test_non_success_refuses(self):
        for status in ("skipped", "cancelled", "neutral", "failure", "timed_out", ""):
            with self.subTest(status=status):
                results = copy.deepcopy(self.results)
                results["proof"]["result"] = status
                with self.assertRaisesRegex(ValueError, "lacks explicit success"):
                    gate.check_results(results, self.binding, self.jobs)

    def test_apparent_success_cannot_reuse_missing_or_stale_evidence(self):
        for key, other in (("GITHUB_RUN_ATTEMPT", "1"), ("GITHUB_RUN_ID", "4"),
                           ("GITHUB_SHA", "b" * 40), ("GITHUB_WORKFLOW_SHA", "b" * 40)):
            with self.subTest(key=key):
                results = copy.deepcopy(self.results)
                results["proof"]["outputs"]["binding"] = gate.run_binding(self.policy, {**self.env, key: other})
                with self.assertRaisesRegex(ValueError, "exact workflow attempt"):
                    gate.check_results(results, self.binding, self.jobs)
        self.results["proof"]["outputs"] = {}
        with self.assertRaisesRegex(ValueError, "exact workflow attempt"):
            gate.check_results(self.results, self.binding, self.jobs)

    def test_repeated_json_fields_refuse(self):
        with self.assertRaisesRegex(ValueError, "Repeated JSON field"):
            gate.parse_json('{"proof":{"result":"failure","result":"success"}}')

    def test_manual_dispatch_and_off_target_events_refuse_admission(self):
        for override in ({"GITHUB_EVENT_NAME": "workflow_dispatch"}, {"GITHUB_BASE_REF": "topic"},
                         {"GITHUB_EVENT_NAME": "push", "GITHUB_REF": "refs/heads/topic"}):
            with self.subTest(override=override), self.assertRaisesRegex(ValueError, "main pull request"):
                gate.check_admission_event({**self.env, **override})
        gate.check_admission_event({"GITHUB_EVENT_NAME": "push", "GITHUB_REF": "refs/heads/main"})

    def test_changed_definition_under_same_job_name_refuses(self):
        approved = b"jobs:\n  proof:\n    runs-on: ubuntu-24.04\n    steps: [build, test]\n"
        changed = approved.replace(b"[build, test]", b"[print-success]")
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            workflow = root / "ci.yml"
            pins = {"ci.yml": hashlib.sha256(approved).hexdigest()}
            workflow.write_bytes(approved)
            gate.check_pins(pins, root)
            workflow.write_bytes(changed)
            with self.assertRaisesRegex(ValueError, "Control file differs"):
                gate.check_pins(pins, root)

    def test_inventory_refuses_wrong_modes_and_unreviewed_workflows(self):
        blob = b" 0000000000000000000000000000000000000000 0\t"
        inventory = b"".join(b"100644" + blob + path.encode("ascii") + b"\0" for path in gate.REQUIRED_FILES)
        self.assertEqual(len(gate.REQUIRED_FILES), gate.check_inventory(inventory))
        with self.assertRaisesRegex(ValueError, "non-regular"):
            gate.check_inventory(inventory + b"120000" + blob + b"src/link.rt\0")
        with self.assertRaisesRegex(ValueError, "out-of-scope"):
            gate.check_inventory(inventory + b"100644" + blob + b".github/workflows/second.yml\0")


if __name__ == "__main__":
    unittest.main()
