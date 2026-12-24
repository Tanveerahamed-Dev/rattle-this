"""Validate the public Linux admission check and its CI inputs."""

import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import sys


ROOT = Path(__file__).resolve().parent.parent
PROFILE = "rattle-linux-seed-v1"
JOBS = frozenset({"policy", "evidence-checks", "proof"})
EVENTS = frozenset({"pull_request", "push", "workflow_dispatch"})
CONTROL_FILES = frozenset({
    ".bazelversion", ".gitattributes", ".github/workflows/ci.yml", ".gitignore",
    "AGENTS.md", "BUILD.bazel", "MODULE.bazel", "MODULE.bazel.lock",
    "docs/engineering.md", "docs/admission.md", "engineering/check_admission.py",
    "engineering/check_receipt.py", "engineering/profile.json",
    "engineering/test_admission.py", "engineering/test_check_receipt.py",
    "scripts/bootstrap-rattle.sh", "scripts/check-lock.sh", "scripts/record-case.sh",
    "scripts/smoke.sh", "scripts/stage-candidate.sh", "scripts/test-evidence-controls.sh",
})
REQUIRED_FILES = CONTROL_FILES | frozenset({
    "README.md", "docs/architecture.md", "docs/records.md", "engineering/admission-policy.json",
    "fixtures/campus-before.snapshot", "fixtures/campus-after.snapshot",
    "fixtures/campus-missing.snapshot", "fixtures/campus.targets", "src/main.rt", "src/tests.rt",
})
PATH_TYPES = {
    "docs": {".md"}, "engineering": {".json", ".md", ".py"},
    "fixtures": {".plan", ".snapshot", ".source", ".targets", ".txt"},
    "proofs": {".antt"}, "scripts": {".sh"}, "specs": {".antt"}, "src": {".rt"},
}


def require(condition, message):
    if not condition:
        raise ValueError(message)


def unique_pairs(pairs):
    result = {}
    for name, value in pairs:
        require(name not in result, "Repeated JSON field")
        result[name] = value
    return result


def parse_json(value):
    return json.loads(value, object_pairs_hook=unique_pairs)


def matches(value, pattern):
    return isinstance(value, str) and re.fullmatch(pattern, value) is not None


def load_policy(path):
    policy = parse_json(path.read_text(encoding="utf-8"))
    require(isinstance(policy, dict) and set(policy) == {"profile", "repository_id", "jobs", "pins"},
            "Invalid admission policy fields")
    require(policy["profile"] == PROFILE, "Unrecognized admission profile")
    require(matches(policy["repository_id"], r"[1-9][0-9]*"), "Invalid repository ID")
    jobs = policy["jobs"]
    require(isinstance(jobs, list) and all(isinstance(job, str) for job in jobs) and
            len(jobs) == len(JOBS) and set(jobs) == JOBS, "Incorrect policy job roster")
    pins = policy["pins"]
    require(isinstance(pins, dict) and set(pins) == CONTROL_FILES and
            all(matches(value, r"[0-9a-f]{64}") for value in pins.values()), "Incomplete control file pins")
    return policy


def run_binding(policy, env):
    repository = env.get("GITHUB_REPOSITORY_ID")
    sha = env.get("GITHUB_SHA")
    workflow_sha = env.get("GITHUB_WORKFLOW_SHA")
    workflow_ref = env.get("GITHUB_WORKFLOW_REF")
    event = env.get("GITHUB_EVENT_NAME")
    run = env.get("GITHUB_RUN_ID")
    attempt = env.get("GITHUB_RUN_ATTEMPT")
    require(repository == policy["repository_id"], "Unexpected CI repository ID")
    require(matches(sha, r"[0-9a-f]{40}"), "Invalid tested commit identity")
    require(matches(workflow_sha, r"[0-9a-f]{40}") and matches(
        workflow_ref, r"[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+/\.github/workflows/ci\.yml@refs/[A-Za-z0-9_./-]+"
    ), "Invalid workflow identity")
    require(event in EVENTS, "Unsupported admission event")
    require(matches(run, r"[1-9][0-9]*") and matches(attempt, r"[1-9][0-9]*"),
            "Invalid workflow run or attempt identity")
    return ":".join((repository, sha, workflow_sha, workflow_ref, event, run, attempt))


def check_admission_event(env):
    event = env.get("GITHUB_EVENT_NAME")
    require((event == "pull_request" and env.get("GITHUB_BASE_REF") == "main") or
            (event == "push" and env.get("GITHUB_REF") == "refs/heads/main"),
            "Admission requires a main pull request or a main push")


def check_results(results, binding, jobs):
    require(isinstance(results, dict) and set(results) == set(jobs), "Incorrect dependency roster")
    for job in jobs:
        details = results[job]
        require(isinstance(details, dict) and details.get("result") == "success",
                f"Required job {job} lacks explicit success")
        outputs = details.get("outputs")
        require(isinstance(outputs, dict) and outputs.get("binding") == binding,
                f"Required job {job} lacks evidence from this exact workflow attempt")


def git(*args):
    return subprocess.check_output(["git", "--no-replace-objects", "-C", str(ROOT), *args])


def allowed_path(path):
    if path in REQUIRED_FILES:
        return True
    parts = path.split("/")
    return (len(parts) > 1 and parts[0] in PATH_TYPES and
            all(matches(part, r"[A-Za-z0-9_][A-Za-z0-9_.-]*") for part in parts[1:]) and
            Path(parts[-1]).suffix in PATH_TYPES[parts[0]])


def check_inventory(entries):
    paths = set()
    for entry in entries.rstrip(b"\0").split(b"\0"):
        metadata, separator, raw_path = entry.partition(b"\t")
        mode, _, stage = metadata.split(b" ")
        require(separator and mode in {b"100644", b"100755"} and stage == b"0",
                "Public inventory contains a non-regular or unmerged entry")
        path = raw_path.decode("ascii")
        require(path not in paths and allowed_path(path), "Public inventory has an out-of-scope path")
        paths.add(path)
    require(REQUIRED_FILES <= paths, "Public inventory is missing required files")
    return len(paths)


def check_pins(pins, root):
    for path, expected in pins.items():
        actual = hashlib.sha256((root / path).read_bytes()).hexdigest()
        require(actual == expected, f"Control file differs from the declared policy: {path}")


def check_checkout(sha):
    require(git("rev-parse", "HEAD").strip().decode("ascii") == sha,
            "Checkout is not the tested commit")
    require(not git("status", "--porcelain=v1", "--untracked-files=all"), "CI checkout is not clean")
    require(all(entry.startswith(b"H ") for entry in git("ls-files", "-v", "-z").split(b"\0") if entry),
            "CI checkout has special tracked-file flags")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("operation", choices=("policy", "bind", "results"))
    parser.add_argument("--policy", type=Path, default=ROOT / "engineering/admission-policy.json")
    args = parser.parse_args()
    try:
        policy = load_policy(args.policy)
        binding = run_binding(policy, os.environ)
        if args.operation == "policy":
            check_checkout(os.environ["GITHUB_SHA"])
            count = check_inventory(git("ls-files", "--stage", "-z"))
            print(f"D success: {count} regular tracked paths match the public inventory scope")
            check_pins(policy["pins"], ROOT)
            print(f"P success: {len(policy['pins'])} control file hashes match the declared policy")
        elif args.operation == "bind":
            check_checkout(os.environ["GITHUB_SHA"])
            with Path(os.environ["GITHUB_OUTPUT"]).open("a", encoding="utf-8") as output:
                output.write(f"binding={binding}\n")
        else:
            check_checkout(os.environ["GITHUB_SHA"])
            check_admission_event(os.environ)
            check_results(parse_json(os.environ["RATTLE_ADMISSION_RESULTS"]), binding, policy["jobs"])
            print(f"Admission roster passed for {binding}")
    except (KeyError, ValueError, OSError, subprocess.CalledProcessError) as error:
        print(f"Admission check failed: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
