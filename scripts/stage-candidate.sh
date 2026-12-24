#!/usr/bin/env bash
set -euo pipefail

binary=${1:?missing path to Rattle executable}
compiler=.toolchain/upstream/rattle/build/rattle
commit=$(git rev-parse --verify 'HEAD^{commit}')
tree=$(git rev-parse --verify 'HEAD^{tree}')
compiler_revision=$(git -C .toolchain/upstream rev-parse --verify 'HEAD^{commit}')
bazel_version=$(<.bazelversion)
compiler_hash=$(sha256sum -- "$compiler")
compiler_digest=${compiler_hash%% *}

if [[ ! -s "$binary" || ! -x "$binary" ||
      ! "$commit" =~ ^[0-9a-f]{40}$ || ! "$tree" =~ ^[0-9a-f]{40}$ ||
      ! "$compiler_revision" =~ ^[0-9a-f]{40}$ || ! "$compiler_digest" =~ ^[0-9a-f]{64}$ ||
      ! "$bazel_version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ||
      "$commit" != "${GITHUB_SHA:-$commit}" ]]; then
    echo 'Candidate executable or build identity is invalid.' >&2
    exit 2
fi

mkdir -- candidate
install -m 0755 -- "$binary" candidate/rattle-this
{
    printf 'commit=%s\n' "$commit"
    printf 'tree=%s\n' "$tree"
    printf 'rattle_revision=%s\n' "$compiler_revision"
    printf 'bazel_version=%s\n' "$bazel_version"
    printf 'compiler_sha256=%s\n' "$compiler_digest"
} > candidate/build.txt
install -m 0644 -- MODULE.bazel.lock candidate/MODULE.bazel.lock
(cd candidate && sha256sum -- rattle-this build.txt MODULE.bazel.lock > SHA256SUMS)
bash scripts/record-case.sh candidate/campus-case candidate/rattle-this \
    fixtures/campus-before.snapshot fixtures/campus-after.snapshot fixtures/campus.targets
