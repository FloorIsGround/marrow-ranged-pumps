#!/usr/bin/env bash
source "$(dirname "$0")/fleet-package.sh"
stage_package solo
hosts=${1:?Supply a comma-separated fleet host list}
marrow e2e --scenario tests/client.json.txt --validate --strict-input --strict-logs
marrow-fleet run --marrow-runtime 0.3.25 --hosts "$hosts" --schedule queue --max-concurrency 1 --kind client --timeout 420 \
  --mod "$source_dir" --scenario "$PWD/tests/client.json.txt" \
  --out-dir "${RESULTS:-$PWD/build/client}" --expect-shot pump.png --expect-shot status.png --expect-shot signal.png \
  --expect-log 'Ranged Pumps 0.1.1 initialized' --expect-log 'Insufficient energy.' --expect-log 'Paused by redstone.' \
  --expect-log "$mode_log" --forbid-log "$other_log" --forbid-log RANGED_PUMPS_SIM_FAILOVER \
  --forbid-log TRAP_ --forbid-log CMD_EXEC_FAIL --forbid-log 'Unable to load model' --forbid-log 'Missing texture'
