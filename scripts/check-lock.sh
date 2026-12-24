#!/usr/bin/env bash
set -euo pipefail

expected=$(git rev-parse --verify 'HEAD:MODULE.bazel.lock')
actual=$(git hash-object --no-filters -- MODULE.bazel.lock)
if [[ "$expected" != "$actual" ]]; then
    echo 'MODULE.bazel.lock differs from the tracked candidate.' >&2
    exit 1
fi
