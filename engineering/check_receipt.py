#!/usr/bin/env python3
"""Validate a receipt against a checked-out Git tree and local evidence bytes."""

import argparse
import hashlib
import json
import re
import subprocess
import sys
from pathlib import Path


class InvalidReceipt(ValueError):
    pass


def require(condition, message):
    if not condition:
        raise InvalidReceipt(message)


def record(value, fields, label):
    require(isinstance(value, dict) and set(value) == set(fields.split()), f"invalid {label} fields")
    return value


def named(value, kind, pattern):
    require(isinstance(value, str) and re.fullmatch(pattern, value), f"invalid {kind}")
    return value


def sha256(value):
    return named(value, "SHA-256 digest", r"[0-9a-f]{64}")


def oid(value):
    return named(value, "full Git object ID", r"(?:[0-9a-f]{40}|[0-9a-f]{64})")


def identifier(value, kind):
    return named(value, kind, r"[A-Za-z0-9][A-Za-z0-9_.@-]{0,127}")


def unique_members(pairs):
    result = {}
    for key, value in pairs:
        require(key not in result, f"duplicate JSON member {key!r}")
        result[key] = value
    return result


def json_record(path):
    with path.open("rb") as stream:
        raw = stream.read(1_048_577)
    require(len(raw) <= 1_048_576, "JSON record exceeds 1 MiB")
    value = json.loads(raw.decode("utf-8"), object_pairs_hook=unique_members)
    require(isinstance(value, dict) and type(value.get("schema_version")) is int
            and value["schema_version"] == 1, "unsupported JSON schema")
    return value, hashlib.sha256(raw).hexdigest()


def digest(path):
    hashed = hashlib.sha256()
    with path.open("rb") as stream:
        for block in iter(lambda: stream.read(1_048_576), b""):
            hashed.update(block)
    return hashed.hexdigest()


def check_evidence(reference, root, label):
    record(reference, "file sha256", label)
    value = reference["file"]
    require(isinstance(value, str) and not any(char in value for char in "\\:\x00"),
            f"invalid {label} evidence path")
    parts = value.split("/")
    require(all(part not in {"", ".", ".."} for part in parts), f"invalid {label} evidence path")
    path = root.joinpath(*parts).resolve(strict=True)
    require(root in path.parents and path.is_file(), f"{label} evidence is outside its root or not a file")
    expected = sha256(reference["sha256"])
    require(digest(path) == expected, f"{label} evidence digest mismatch")
    return expected


def git(repo, *args):
    return subprocess.run(["git", "--no-replace-objects", "-C", str(repo), *args], check=True,
                          capture_output=True, encoding="utf-8", errors="replace").stdout.rstrip("\n\r")


def check_source(source, mode, repo, expected_commit, refs):
    fields = "commit tree" if mode == "bootstrap" else "commit tree base head"
    record(source, fields, "source")
    commit = oid(source["commit"])
    tree = oid(source["tree"])
    require(Path(git(repo, "rev-parse", "--show-toplevel")).resolve() == repo.resolve(),
            "repository argument must name the checkout root")
    require(git(repo, "rev-parse", "--verify", "HEAD^{commit}") == commit, "checkout commit mismatch")
    require(git(repo, "rev-parse", "--verify", "HEAD^{tree}") == tree, "checkout tree mismatch")
    require(not git(repo, "status", "--porcelain=v1", "--untracked-files=all"),
            "checkout has tracked changes or untracked files")
    index_entries = git(repo, "ls-files", "-v", "-z").split("\x00")
    require(all(entry.startswith("H ") for entry in index_entries if entry),
            "checkout index has special tracked-file flags")
    if mode == "bootstrap":
        require(all(ref is None for ref in refs), "bootstrap mode cannot claim pull-request refs")
        require(oid(expected_commit) == commit, "bootstrap commit differs from the separately supplied commit")
        return
    require(expected_commit is None, "pull-request mode requires the test-merge ref in place of a bootstrap commit")
    base, head, test_merge = (oid(ref) for ref in refs)
    require(base != head, "base and head must differ")
    require((source["base"], source["head"], commit) == (base, head, test_merge),
            "receipt does not match the separately supplied pull-request refs")
    headers = git(repo, "cat-file", "commit", commit).split("\n\n", 1)[0].splitlines()
    parents = [header[7:] for header in headers if header.startswith("parent ")]
    require(parents == [base, head],
            "test-merge parents do not match base and head")


def check_receipt(profile_path, receipt_path, repo, evidence_root, attempt, expectations_sha256,
                  executable_sha256, expected_commit=None, refs=(None, None, None)):
    profile, profile_hash = json_record(profile_path)
    record(profile, "schema_version compiler checks", "profile")
    record(profile["compiler"], "revision sha256", "profile compiler")
    required_checks = record(profile["checks"], "artifact build runtime review independent verifier_checks",
                             "profile checks")
    require(required_checks["review"] == "reviewer" and required_checks["independent"] == "verifier"
            and required_checks["verifier_checks"] == "reviewer", "profile assigns a protected check to the wrong role")
    receipt, _ = json_record(receipt_path)
    record(receipt, "schema_version mode attempt source actors profile_sha256 verifier_sha256 "
                    "compiler executable expectations checks", "receipt")
    mode = receipt["mode"]
    require(mode in ("bootstrap", "pull_request"), "unsupported verification mode")
    observed_attempt = identifier(receipt["attempt"], "attempt identifier")
    require(observed_attempt == identifier(attempt, "expected attempt identifier"), "receipt is for a different attempt")
    require(sha256(receipt["profile_sha256"]) == profile_hash, "profile digest mismatch")
    require(sha256(receipt["verifier_sha256"]) == digest(Path(__file__)), "verifier digest mismatch")
    check_source(receipt["source"], mode, repo, expected_commit, refs)
    root = evidence_root.resolve(strict=True)
    require(root.is_dir(), "evidence root is not a directory")

    actors = record(receipt["actors"], "writer custodian reviewer verifier", "actors")
    identities = {identifier(actor, "actor identifier").casefold() for actor in actors.values()}
    require(len(identities) == len(actors), "writer, custodian, reviewer, and verifier must be distinct")
    compiler = record(receipt["compiler"], "revision binary", "compiler")
    require(oid(compiler["revision"]) == oid(profile["compiler"]["revision"]), "compiler revision mismatch")
    require(check_evidence(compiler["binary"], root, "compiler") == sha256(profile["compiler"]["sha256"]),
            "compiler binary differs from the profile pin")
    require(check_evidence(receipt["executable"], root, "executable") == sha256(executable_sha256),
            "executable differs from the separately supplied build digest")
    require(check_evidence(receipt["expectations"], root, "expectations") == sha256(expectations_sha256),
            "expectations differ from the separately supplied frozen digest")

    checks = receipt["checks"]
    require(isinstance(checks, list), "checks must be a list")
    seen = set()
    for check in checks:
        record(check, "id actor attempt status evidence", "check")
        check_id = identifier(check["id"], "check identifier")
        require(check_id in required_checks, f"unexpected check {check_id}")
        require(check_id not in seen, f"duplicate check {check_id}")
        seen.add(check_id)
        role = required_checks[check_id]
        require(role in ("writer", "reviewer", "verifier"), f"invalid profile role for {check_id}")
        require(check["actor"] == actors[role], f"wrong declared actor for {check_id}")
        require(check["attempt"] == attempt, f"check {check_id} is for a different attempt")
        require(check["status"] == "pass", f"non-passing check {check_id}")
        check_evidence(check["evidence"], root, check_id)
    require(seen == set(required_checks), "missing checks: " + ", ".join(sorted(set(required_checks) - seen)))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--profile", required=True, type=Path)
    parser.add_argument("--receipt", required=True, type=Path)
    parser.add_argument("--repo", required=True, type=Path)
    parser.add_argument("--evidence-root", required=True, type=Path)
    parser.add_argument("--attempt", required=True)
    parser.add_argument("--expectations-sha256", required=True)
    parser.add_argument("--executable-sha256", required=True)
    parser.add_argument("--commit", help="separately frozen bootstrap commit")
    parser.add_argument("--base")
    parser.add_argument("--head")
    parser.add_argument("--test-merge")
    args = parser.parse_args()
    try:
        check_receipt(args.profile, args.receipt, args.repo, args.evidence_root,
                      args.attempt, args.expectations_sha256, args.executable_sha256, args.commit,
                      (args.base, args.head, args.test_merge))
    except (ValueError, OSError, RuntimeError, subprocess.SubprocessError) as error:
        print(f"Receipt rejected: {error}", file=sys.stderr)
        return 1
    print("Receipt is internally consistent. Actor authentication and admission are separate checks.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
