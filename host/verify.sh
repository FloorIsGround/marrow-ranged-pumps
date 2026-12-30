#!/usr/bin/env bash
# Linux verification from a checkout. The SDK and compiler database remain
# isolated from developer workspaces. Set MARROW_SDK and MARROW_LIB for a
# nonstandard runtime layout.
set -euo pipefail
cd "$(dirname "$0")/.."
marrow_version=$(marrow --version)
blood_version=$(blood --version)
printf '%s\n' "$marrow_version" "$blood_version"
[[ $marrow_version == 'marrow 0.3.2'[56] && $blood_version == 'blood 0.0.26 '* ]] || {
    echo 'Use Marrow 0.3.25 or 0.3.26 and Blood 0.0.26 on PATH.' >&2
    exit 2
}
runtime=$(dirname "$(dirname "$(realpath "$(command -v marrow)")")")
export MARROW_SDK=${MARROW_SDK:-"$runtime/sdk"}
export MARROW_LIB=${MARROW_LIB:-"$runtime/lib/libmarrow.so"}
test -f "$MARROW_SDK/workspace.blood"
test -f "$MARROW_LIB"
stage=$(mktemp -d)
trap 'rm -rf -- "$stage"' EXIT
mkdir -p build/verified
out="$PWD/build/verified"
python3 host/check-inputs.py
for script in host/*.sh; do bash -n "$script"; done

# Recreate the SDK package context without changing the runtime installation.
cp -R "$MARROW_SDK" "$stage/sdk"
cp -R ranged_pumps "$stage/sdk/ranged_pumps"
cp tests/transition_tests.blood "$stage/sdk/ranged_pumps/src/host/"
cp -R tests/peer "$stage/sdk/pump_peer"
cp -R tests/fault "$stage/sdk/pump_fault"
(
    cd "$stage/sdk"
    sed -i '/members: \[/a\        "ranged_pumps", "pump_peer", "pump_fault",' workspace.blood
    sed -i 's|"marrow.blood"|"ranged_pumps/marrow.blood"|' ranged_pumps/package.blood
    sed -i 's|"marrow.blood"|"pump_peer/marrow.blood"|' pump_peer/package.blood
    sed -i 's|"marrow.blood"|"pump_fault/marrow.blood"|' pump_fault/package.blood
    blood check pump_fault --db "$stage/direct"
    blood lint pump_fault --db "$stage/direct"
    blood check ranged_pumps --db "$stage/direct"
    blood check pump_peer --db "$stage/direct"
    blood lint pump_peer --db "$stage/direct"
    blood lint ranged_pumps --db "$stage/direct"
    blood test ranged_pumps --db "$stage/direct"
)
mkdir "$stage/core"
cp ranged_pumps/src/core/*.blood "$stage/core"
(
    cd "$stage/core"
    echo 'Package { name: "ranged_pumps" }' > package.blood
    blood test --db "$stage/pure" --fuzz 1000 -k 'conserve'
    blood test --db "$stage/pure" --seeds 256 -k 'spiral visits' -k 'standalone calendar'
)
marrow check . --strict-wiring --sandbox --check-textures
marrow check ranged_pumps --strict-wiring --sandbox --check-textures
marrow test ranged_pumps --sdk "$MARROW_SDK" --db "$stage/test"
marrow pack ranged_pumps --no-shrink --sdk "$MARROW_SDK" --db "$stage/pack" -o "$stage/layers"
python3 host/check-inputs.py "$stage/layers"
cp "$stage/layers/"* ranged_pumps/LICENSE ranged_pumps/LICENSE-UPSTREAM "$out/"
marrow fuse ranged_pumps --mc 26.4.1 --sdk "$MARROW_SDK" --sandbox --compile --release \
    --exclude-tests --check-sides --db "$stage/fuse" -o "$out/ranged-pumps.clot"
marrow inspect "$out/ranged-pumps.clot" --content
marrow fuzz --clot "$out/ranged-pumps.clot" --dll "$MARROW_LIB" --runs 100 --steps 80 --fault-rate 0.1
marrow e2e --scenario tests/client.json.txt --validate --strict-input --strict-logs
