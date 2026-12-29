#!/usr/bin/env bash
# Build the measured code directly from the shipped core, outside the mod.
set -euo pipefail
cd "$(dirname "$0")/.."
stage=$(mktemp -d)
trap 'rm -rf -- "$stage"' EXIT
cp ranged_pumps/src/core/{pump,schedule,calendar,deadlines}.blood tests/{benchmark,benchmark_model}.blood "$stage"
cd "$stage"
echo 'Package { name: "ranged_pumps" }' > package.blood
blood build ranged_pumps.main --release -o compare --db "$stage/db"
./compare > timings
python3 - <<'PY'
from collections import defaultdict
from statistics import median
samples = defaultdict(list)
for row in open('timings'):
    n, active, ticks, visits, poll_ns, wake_ns = map(int, row.split())
    samples[n, active, ticks, visits].append((poll_ns, wake_ns))
assert len(samples) == 4
print('total active ticks normal_visits scheduled_visits normal_ms scheduled_ms')
for (n, active, ticks, visits), times in samples.items():
    assert len(times) == 7
    a, b = (median(column) / 1e6 for column in zip(*times))
    print(n, active, ticks, n*ticks, visits, f'{a:.3f}', f'{b:.3f}')
PY
