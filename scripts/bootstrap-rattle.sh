#!/usr/bin/env bash
set -euo pipefail

readonly upstream_commit=3237c1496bb7566637d2bacf51c67d8c984d4e56
readonly compiler_sha=f33002fbf311d44a0c1d4df229dbcbed5bdb06e401a992fb12f615fdc35747e0
readonly archive_sha=b0a3ca8cc02c5050f6f4cde44fdf06839f2ff4f4ab9d946fd779bab5e988b8cc
readonly archive_name=rattle-3237c14-x86_64-linux-unofficial.tar.xz
readonly bazel_sha=7f775b54bbec487efaf0f49ccda1d2ed02cd34f582edfdd6aeeec76e39ef585c

if [[ $(uname -s) != Linux || $(uname -m) != x86_64 ]]; then
    echo "The Rattle compiler requires x86-64 Linux with AVX2." >&2
    exit 1
fi

if ! grep -qw avx2 /proc/cpuinfo; then
    echo "The Rattle compiler requires AVX2." >&2
    exit 1
fi

root=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
toolchain="$root/.toolchain"
upstream="$toolchain/upstream"
compiler="$upstream/rattle/build/rattle"
bazel_version=$(<"$root/.bazelversion")
bazel="$toolchain/bin/bazel"
mkdir -p "$toolchain/bin"
scratch=$(mktemp -d "$toolchain/bootstrap.XXXXXXXX")
trap 'rm -rf -- "$scratch"' EXIT

verify() {
    printf '%s  %s\n' "$1" "$2" | sha256sum --check --status
}

if [[ ! -d "$upstream/.git" ]]; then
    git init -q "$scratch/upstream"
    git -C "$scratch/upstream" fetch --depth=1 https://github.com/anthropics/rattle.git "$upstream_commit"
    git -C "$scratch/upstream" checkout -q --detach "$upstream_commit"
    mv -T "$scratch/upstream" "$upstream"
fi

actual_revision=$(git -C "$upstream" rev-parse --verify 'HEAD^{commit}')
if [[ "$actual_revision" != "$upstream_commit" ]]; then
    echo "Unexpected Rattle source revision in $upstream." >&2
    exit 1
fi
if ! source_status=$(git -C "$upstream" -c core.fsmonitor=false status --porcelain --untracked-files=all); then
    echo "Cannot inspect Rattle source checkout in $upstream." >&2
    exit 1
fi
if [[ -n "$source_status" ]]; then
    echo "Rattle source checkout has local changes in $upstream." >&2
    exit 1
fi
if ! git -C "$upstream" ls-files -v | awk 'substr($0,1,2)!="H " { bad=1 } END { exit bad }'; then
    echo "Rattle source checkout index has special tracked-file flags in $upstream." >&2
    exit 1
fi

if ! verify "$compiler_sha" "$compiler"; then
    # Compiled upstream source, independently reproduced by multiple builders.
    curl --fail --silent --show-error --location --retry 3 \
        "https://github.com/Kulikov2001/rattle/releases/download/unofficial-build-3237c14/$archive_name" \
        --output "$scratch/$archive_name"
    verify "$archive_sha" "$scratch/$archive_name"
    tar -xOf "$scratch/$archive_name" "${archive_name%.tar.xz}/rattle" > "$scratch/rattle"
    verify "$compiler_sha" "$scratch/rattle"
    install -D -m 0755 "$scratch/rattle" "$compiler"
fi

if ! verify "$bazel_sha" "$bazel"; then
    curl --fail --silent --show-error --location --retry 3 \
        "https://releases.bazel.build/$bazel_version/release/bazel-$bazel_version-linux-x86_64" \
        --output "$scratch/bazel"
    verify "$bazel_sha" "$scratch/bazel"
    install -m 0755 "$scratch/bazel" "$bazel"
fi

printf 'Rattle %s, compiler SHA-256 %s, Bazel %s\n' \
    "$upstream_commit" "$compiler_sha" "$bazel_version"
