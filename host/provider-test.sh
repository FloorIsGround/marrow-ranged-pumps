#!/usr/bin/env bash
# Optional Linux integration check. No provider is needed by the regular
# verification script, release package or standalone test suite.
set -euo pipefail
cd "$(dirname "$0")/.."
root=$PWD
runtime=$(dirname "$(dirname "$(realpath "$(command -v marrow)")")")
sdk=${MARROW_SDK:-"$runtime/sdk"}
peers=${SIM_MODS:?Set SIM_MODS to the parent of marrow_sim_host and marrow_sim_sched}
stage=$(mktemp -d)
trap 'rm -rf -- "$stage"' EXIT
mkdir "$stage/mods"
cp -R ranged_pumps "$peers/marrow_sim_host" "$peers/marrow_sim_sched" "$stage/mods/"
marrow check "$stage/mods" --strict-wiring --check-textures
marrow fuse "$stage/mods" --mc 26.4.1 --compile --release --check-sides \
    --sdk "$sdk" --db "$stage/fuse" -o "$stage/hosted.clot"
marrow inspect "$stage/hosted.clot" --content

# Adapt only the temporary SDK workspace to Blood's workspace-relative
# package paths. Keep the three complete mod folders above unchanged.
cp -R "$sdk" "$stage/sdk"
cp -R ranged_pumps "$stage/sdk/"
cp tests/provider_bridge.blood "$stage/sdk/ranged_pumps/src/host/"
cp tests/provider_checks.blood "$stage/sdk/ranged_pumps/src/host/provider_tests.blood"
cd "$stage/sdk"
for mod in marrow_sim_sched marrow_sim_host; do
    mkdir "$mod"
    for src in "$stage/mods/$mod/"*.blood; do
        case "${src##*/}" in package.blood|marrow.blood) continue ;; esac
        cp "$src" "$mod/"
    done
    sed '/unloaded:/d' "$stage/mods/$mod/package.blood" >"$mod/package.blood"
done
sed -i '/members: \[/a\        "ranged_pumps", "marrow_sim_host", "marrow_sim_sched",' workspace.blood
sed -i 's|"marrow.blood"|"ranged_pumps/marrow.blood"|; /deps: \[/a\        Dep { name: "marrow_sim_host", caps: [] },' ranged_pumps/package.blood

if [[ ${1:-} == --benchmark ]]; then
    # Only the temporary benchmark executable writes to stdout. The consumer
    # manifest and the two unmodified provider packages require no Stdio.
    sed -i 's/^    caps: \[\]$/    caps: [.Stdio]/' ranged_pumps/package.blood
    cp "$root"/tests/{benchmark_model,provider_benchmark}.blood ranged_pumps/
    blood build ranged_pumps.main --release -o "$stage/compare" --db "$stage/measure"
    "$stage/compare" >"$stage/timings"
    python3 - "$stage/timings" <<'PY'
from collections import defaultdict
from pathlib import Path
from statistics import median
import sys
samples = defaultdict(list)
for row in Path(sys.argv[1]).read_text().splitlines():
    n, active, ticks, visits, poll, local, service, clock = map(int, row.split())
    samples[n, active, ticks, visits].append((poll, local, service, clock))
assert len(samples) == 4
print('total active ticks visits normal_ms local_ms service_ms clock_ms')
for key, rows in samples.items():
    assert len(rows) == 7
    print(*key, *(f'{median(c) / 1e6:.3f}' for c in zip(*rows)))
PY
    exit
fi

# Reuse the standalone oracle verbatim, changing only the clock driver.
python3 - <<'PY'
from pathlib import Path
path = Path("ranged_pumps/src/host/reference_tests.blood")
source = path.read_text()
setup = "    let s = marrow.sim_new()"
driver = "            run_ticks(1u64)"
if source.count(setup) != 1 or source.count(driver) != 1:
    raise ValueError("The reference test driver changed. Check the adapter.")
source = source.replace(setup, """    let peer = marrow.sim_new()
    defer marrow.sim_close(move peer)
    host_init(peer)
    defer host_close(peer)
""" + setup)
path.write_text(source.replace(driver, "            hosted_tick(peer, ts, tick)"))
PY
blood test ranged_pumps --db "$stage/direct" -k 'every scheduled tick' -k 'provider burst' 2>&1 | tee "$stage/result"
grep -q 'executed=2 passed=2 failed=0' "$stage/result"
