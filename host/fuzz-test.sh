#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
hosts=${1:?Supply a comma-separated fleet host list}
marrow-fleet run --marrow-runtime 0.3.25 --hosts "$hosts" --schedule queue --max-concurrency 1 \
  --mod "$PWD/ranged_pumps" --kind fuzz --fuzz-runs 100 --fuzz-steps 80 --fuzz-fault-rate 0.1 \
  --out-dir "${RESULTS:-$PWD/build/fuzz}"
