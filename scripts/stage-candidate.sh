#!/usr/bin/env bash
set -euo pipefail

binary=${1:?missing path to Rattle executable}

mkdir -- candidate
install -m 0755 -- "$binary" candidate/rattle-this
compiler=.toolchain/upstream/rattle/build/rattle
{
    printf 'mode=proof-checked\n'
    printf 'commit=%s\n' "$(git rev-parse HEAD)"
    printf 'tree=%s\n' "$(git rev-parse 'HEAD^{tree}')"
    printf 'rattle_revision=%s\n' "$(git -C .toolchain/upstream rev-parse HEAD)"
    printf 'bazel_version=%s\n' "$(<.bazelversion)"
    printf 'compiler_sha256=%s\n' "$(sha256sum -- "$compiler" | cut -d ' ' -f 1)"
} > candidate/build.txt
install -m 0644 -- MODULE.bazel.lock candidate/MODULE.bazel.lock
(cd candidate && sha256sum -- rattle-this build.txt MODULE.bazel.lock > SHA256SUMS)
bash scripts/record-case.sh candidate/campus-case candidate/rattle-this \
    fixtures/campus-before.snapshot fixtures/campus-after.snapshot fixtures/campus.targets
