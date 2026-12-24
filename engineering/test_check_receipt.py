import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

from check_receipt import InvalidReceipt, check_receipt, digest, git


class ReceiptTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        temporary = tempfile.TemporaryDirectory()
        cls.addClassCleanup(temporary.cleanup)
        cls.repo = Path(temporary.name) / "repo"
        cls.repo.mkdir()
        git(cls.repo, "init", "-q", "-b", "base")
        git(cls.repo, "config", "user.name", "Receipt test")
        git(cls.repo, "config", "user.email", "receipt-test@example.org")
        git(cls.repo, "config", "commit.gpgsign", "false")
        git(cls.repo, "config", "core.hooksPath", str(Path(temporary.name) / "empty-hooks"))
        (cls.repo / "tracked.txt").write_bytes(b"starting point\n")
        git(cls.repo, "add", "tracked.txt")
        git(cls.repo, "commit", "-qm", "Original")
        git(cls.repo, "branch", "candidate")
        (cls.repo / "base.txt").write_bytes(b"base change\n")
        git(cls.repo, "add", "base.txt")
        git(cls.repo, "commit", "-qm", "Base change")
        cls.base = git(cls.repo, "rev-parse", "HEAD")
        git(cls.repo, "checkout", "-q", "candidate")
        (cls.repo / "candidate.txt").write_bytes(b"candidate change\n")
        git(cls.repo, "add", "candidate.txt")
        git(cls.repo, "commit", "-qm", "Candidate change")
        cls.head = git(cls.repo, "rev-parse", "HEAD")
        git(cls.repo, "checkout", "-q", "base")
        git(cls.repo, "merge", "-q", "--no-ff", "candidate", "-m", "Test merge")
        cls.merge = git(cls.repo, "rev-parse", "HEAD")
        cls.tree = git(cls.repo, "rev-parse", "HEAD^{tree}")

    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.root = Path(temporary.name) / "evidence"
        self.root.mkdir()
        self.profile_path = self.root.parent / "profile.json"
        self.receipt_path = self.root.parent / "receipt.json"
        self.verifier = Path(__file__).with_name("check_receipt.py")
        profile = json.loads(Path(__file__).with_name("profile.json").read_text(encoding="utf-8"))
        compiler = self.evidence("compiler", b"mock compiler binary")
        profile["compiler"]["sha256"] = compiler["sha256"]
        self.profile_path.write_text(json.dumps(profile), encoding="utf-8")
        roles = {role: f"test-{role}" for role in ("writer", "custodian", "reviewer", "verifier")}
        self.receipt = {
            "schema_version": 1,
            "mode": "bootstrap",
            "attempt": "generation-1",
            "source": {"commit": self.merge, "tree": self.tree},
            "actors": roles,
            "profile_sha256": digest(self.profile_path),
            "verifier_sha256": digest(self.verifier),
            "compiler": {"revision": profile["compiler"]["revision"], "binary": compiler},
            "executable": self.evidence("executable", b"mock candidate binary"),
            "expectations": self.evidence("expectations", b"frozen independent expectation"),
            "checks": [
                {"id": check_id, "actor": roles[role], "status": "pass", "attempt": "generation-1",
                 "evidence": self.evidence(check_id, check_id.encode())}
                for check_id, role in profile["checks"].items()
            ],
        }
        self.executable_sha256 = self.receipt["executable"]["sha256"]
        self.expectations_sha256 = self.receipt["expectations"]["sha256"]

    def evidence(self, name, content):
        path = self.root / name
        path.write_bytes(content)
        return {"file": name, "sha256": digest(path)}

    def validate(self, refs=(None, None, None), attempt="generation-1", bootstrap_commit=None):
        self.receipt_path.write_text(json.dumps(self.receipt), encoding="utf-8")
        if self.receipt["mode"] == "bootstrap" and bootstrap_commit is None:
            bootstrap_commit = self.merge
        check_receipt(self.profile_path, self.receipt_path, self.repo, self.root, attempt,
                      self.expectations_sha256, self.executable_sha256, bootstrap_commit, refs)

    def set_pull_request(self):
        self.receipt["mode"] = "pull_request"
        self.receipt["source"].update(base=self.base, head=self.head)

    def test_valid_bootstrap_checkout(self):
        self.validate()

    def test_bootstrap_candidate_must_equal_the_separately_frozen_commit(self):
        with self.assertRaisesRegex(InvalidReceipt, "bootstrap commit differs"):
            self.validate(bootstrap_commit=self.base)

    def test_valid_pull_request_checkout(self):
        self.set_pull_request()
        self.validate((self.base, self.head, self.merge))

    def test_source_commit_or_tree_does_not_match_checkout(self):
        for key in ("commit", "tree"):
            with self.subTest(key=key):
                original = self.receipt["source"][key]
                self.receipt["source"][key] = "0" * len(original)
                with self.assertRaisesRegex(InvalidReceipt, f"checkout {key} mismatch"):
                    self.validate()
                self.receipt["source"][key] = original

    def test_wrong_pull_request_refs_and_wrong_merge_parent_order(self):
        self.set_pull_request()
        with self.assertRaisesRegex(InvalidReceipt, "supplied pull-request refs"):
            self.validate((self.head, self.base, self.merge))
        self.receipt["source"].update(base=self.head, head=self.base)
        with self.assertRaisesRegex(InvalidReceipt, "test-merge parents"):
            self.validate((self.head, self.base, self.merge))

    def test_dirty_tracked_checkout(self):
        path = self.repo / "tracked.txt"
        original = path.read_bytes()
        try:
            path.write_bytes(b"modified\n")
            with self.assertRaisesRegex(InvalidReceipt, "tracked changes"):
                self.validate()
        finally:
            path.write_bytes(original)

    def test_untracked_project_file_is_rejected(self):
        path = self.repo / "untracked.txt"
        try:
            path.write_bytes(b"extra source\n")
            with self.assertRaisesRegex(InvalidReceipt, "untracked files"):
                self.validate()
        finally:
            path.unlink()

    def test_index_flag_cannot_hide_a_tracked_file(self):
        git(self.repo, "update-index", "--assume-unchanged", "tracked.txt")
        try:
            with self.assertRaisesRegex(InvalidReceipt, "checkout index has special tracked-file flags"):
                self.validate()
        finally:
            git(self.repo, "update-index", "--no-assume-unchanged", "tracked.txt")

    def test_tampered_evidence_bytes(self):
        for name in ("compiler", "executable", "expectations", "runtime"):
            with self.subTest(name=name):
                path = self.root / name
                original = path.read_bytes()
                path.write_bytes(b"different bytes")
                with self.assertRaisesRegex(InvalidReceipt, f"{name} evidence digest mismatch"):
                    self.validate()
                path.write_bytes(original)

    def test_relabelled_executable_expectations_or_compiler_do_not_match_trusted_pins(self):
        for field in ("executable", "expectations"):
            with self.subTest(field=field):
                original = self.receipt[field]
                self.receipt[field] = self.evidence(f"different-{field}", b"updated evidence and declared digest")
                with self.assertRaisesRegex(InvalidReceipt, f"{field} differ"):
                    self.validate()
                self.receipt[field] = original
        self.receipt["compiler"]["binary"] = self.evidence("different-compiler", b"replacement compiler")
        with self.assertRaisesRegex(InvalidReceipt, "compiler binary differs from the profile pin"):
            self.validate()

    def test_missing_duplicate_and_non_passing_checks(self):
        removed = self.receipt["checks"].pop()
        with self.assertRaisesRegex(InvalidReceipt, "missing checks"):
            self.validate()
        self.receipt["checks"].extend((removed, removed.copy()))
        with self.assertRaisesRegex(InvalidReceipt, "duplicate check"):
            self.validate()
        self.receipt["checks"].pop()
        for status in ("failed", "skipped", "cancelled", "timeout", "unknown"):
            with self.subTest(status=status):
                removed["status"] = status
                with self.assertRaisesRegex(InvalidReceipt, "non-passing check"):
                    self.validate()

    def test_attempt_mixing_and_stale_attempt(self):
        with self.assertRaisesRegex(InvalidReceipt, "receipt is for a different attempt"):
            self.validate(attempt="generation-2")
        self.receipt["checks"][0]["attempt"] = "generation-2"
        with self.assertRaisesRegex(InvalidReceipt, "check artifact is for a different attempt"):
            self.validate()

    def test_declared_self_approval_and_wrong_actor(self):
        check = next(check for check in self.receipt["checks"] if check["id"] == "independent")
        check["actor"] = self.receipt["actors"]["writer"]
        with self.assertRaisesRegex(InvalidReceipt, "wrong declared actor"):
            self.validate()
        self.receipt["actors"]["verifier"] = check["actor"].upper()
        with self.assertRaisesRegex(InvalidReceipt, "must be distinct"):
            self.validate()

    def test_producer_cannot_own_the_independent_check_in_the_profile(self):
        profile = json.loads(self.profile_path.read_text(encoding="utf-8"))
        profile["checks"]["independent"] = "writer"
        self.profile_path.write_text(json.dumps(profile), encoding="utf-8")
        self.receipt["profile_sha256"] = digest(self.profile_path)
        with self.assertRaisesRegex(InvalidReceipt, "protected check to the wrong role"):
            self.validate()

    def test_changed_profile_and_verifier_identity(self):
        self.profile_path.write_bytes(self.profile_path.read_bytes() + b"\n")
        with self.assertRaisesRegex(InvalidReceipt, "profile digest mismatch"):
            self.validate()
        self.receipt["profile_sha256"] = digest(self.profile_path)
        self.receipt["verifier_sha256"] = "0" * 64
        with self.assertRaisesRegex(InvalidReceipt, "verifier digest mismatch"):
            self.validate()

    def test_traversal_and_missing_evidence(self):
        check = self.receipt["checks"][0]
        check["evidence"]["file"] = "../profile.json"
        with self.assertRaisesRegex(InvalidReceipt, "invalid artifact evidence path"):
            self.validate()
        check["evidence"]["file"] = "missing"
        with self.assertRaises(FileNotFoundError):
            self.validate()

    def test_duplicate_json_member_fails_closed_in_cli(self):
        self.receipt_path.write_text('{"schema_version":1,"schema_version":1}', encoding="utf-8")
        process = subprocess.run(
            [sys.executable, str(self.verifier), "--profile", str(self.profile_path),
             "--receipt", str(self.receipt_path), "--repo", str(self.repo), "--evidence-root", str(self.root),
             "--attempt", "generation-1", "--expectations-sha256", self.expectations_sha256,
             "--executable-sha256", self.executable_sha256], capture_output=True, text=True, check=False,
        )
        self.assertEqual(process.returncode, 1)
        self.assertIn("duplicate JSON member", process.stderr)


if __name__ == "__main__":
    unittest.main()
