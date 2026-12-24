#!/usr/bin/env bash
set -euo pipefail

root=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT

broken="$scratch/broken-toolchain"
mkdir -p -- "$broken/scripts" "$broken/.toolchain"
cp -- "$root/.bazelversion" "$broken/"
cp -- "$root/scripts/bootstrap-rattle.sh" "$broken/scripts/"
git clone --quiet --shared -- "$root/.toolchain/upstream" "$broken/.toolchain/upstream"
git -C "$broken/.toolchain/upstream" update-index --assume-unchanged -- rattle/README.md
printf '\nlocal source change\n' >> "$broken/.toolchain/upstream/rattle/README.md"
if bash "$broken/scripts/bootstrap-rattle.sh" > "$scratch/bootstrap.out" 2> "$scratch/bootstrap.err"; then
    echo 'Bootstrap accepted a hidden working-tree change.' >&2
    exit 1
fi
grep -F 'special tracked-file flags' "$scratch/bootstrap.err"

printf 'bad index\n' > "$broken/.toolchain/upstream/.git/index"
if bash "$broken/scripts/bootstrap-rattle.sh" > "$scratch/bootstrap.out" 2> "$scratch/bootstrap.err"; then
    echo 'Bootstrap accepted an unreadable source index.' >&2
    exit 1
fi
grep -F 'Cannot inspect Rattle source checkout' "$scratch/bootstrap.err"

fixture="$scratch/staging"
mkdir -p -- "$fixture/.toolchain"
git -C "$fixture" init --quiet -b main
git -C "$fixture" -c user.name=Verifier -c user.email=verifier@example.invalid \
    commit --quiet --allow-empty -m 'Staging test fixture'
git clone --quiet --no-checkout --shared -- "$root/.toolchain/upstream" "$fixture/.toolchain/upstream"
cp -- "$root/.bazelversion" "$fixture/"
cat > "$fixture/stub" <<'STUB'
#!/usr/bin/env bash
cat -- "$2"
exit 7
STUB
chmod +x -- "$fixture/stub"
if (cd -- "$fixture" && GITHUB_SHA= bash "$root/scripts/stage-candidate.sh" ./stub) \
        > "$scratch/stage.out" 2> "$scratch/stage.err"; then
    echo 'Staging accepted a missing compiler.' >&2
    exit 1
fi
grep -F 'build/rattle' "$scratch/stage.err"
test ! -e "$fixture/candidate"

cd -- "$fixture"
mkdir -p -- "$scratch/elsewhere/case"
before="$root/fixtures/campus-before.snapshot"
after="$root/fixtures/campus-after.snapshot"
targets="$root/fixtures/campus.targets"
for destination in case -; do
    status=0
    CDPATH="$scratch/elsewhere" OLDPWD="$scratch/elsewhere" \
        bash "$root/scripts/record-case.sh" "$destination" ./stub "$before" "$after" "$targets" \
        || status=$?
    test "$status" -eq 7
    cmp -- "$before" "./$destination/report.tsv"
    (cd -- "./$destination" && sha256sum --check INPUTS.sha256 OUTPUTS.sha256)
done
test ! -e "$scratch/elsewhere/case/report.tsv"
test ! -e "$scratch/elsewhere/report.tsv"
