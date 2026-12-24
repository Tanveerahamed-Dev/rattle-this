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

upstream=.toolchain/upstream
notice_files=$(git -C "$upstream" ls-tree -r --name-only "$compiler_revision" -- \
    rattle/library rattle/third_party/rust rattle/third_party/compiler-builtins)
for notice in LICENSE NOTICE rattle/LICENSE rattle/NOTICE; do
    install -D -m 0644 -- "$upstream/$notice" "candidate/notices/$notice"
done
while IFS= read -r file; do
    case "${file##*/}" in
        LICENSE*|NOTICE*|COPYRIGHT*|COPYING|COPYING.*|CREDITS*)
            install -D -m 0644 -- "$upstream/$file" "candidate/notices/$file"
            ;;
    esac
done <<< "$notice_files"

(
    cd candidate
    sha256sum -- rattle-this build.txt MODULE.bazel.lock > SHA256SUMS
    find notices -type f -print0 | LC_ALL=C sort -z | xargs -0 sha256sum -- >> SHA256SUMS
)
bash scripts/record-case.sh candidate/campus-case candidate/rattle-this \
    fixtures/campus-before.snapshot fixtures/campus-after.snapshot fixtures/campus.targets
bash scripts/smoke-reconciliation.sh candidate/rattle-this candidate/reconciliation-case
bash scripts/smoke-rib-receipt.sh candidate/rattle-this candidate/rib-receipt-case
