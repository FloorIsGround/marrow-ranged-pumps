#!/usr/bin/env bash
# Place 130 independent pumps for an initial batch wider than one service page.
source "$(dirname "$0")/server-fixture.sh"
server_fixture burst "${1:?Supply a comma-separated fleet host list}" solo free
if [[ -n ${SIM_MODS:-} ]]; then args+=(--expect-log 'RANGED_PUMPS_SIM_DISPATCH count=130'); fi
issue 'forceload add 8 8'
wait_for_ticks 6
issue 'tick freeze'
issue 'fill 0 97 0 14 102 11 minecraft:stone'
issue 'fill 1 99 1 13 100 10 minecraft:water'
issue 'fill 1 101 1 13 101 10 rangedpumps:pump'
wait_for_ticks 2
check 'if blocks 1 99 1 13 99 10 1 100 1 all' ALL_FROZEN
issue 'tick step 1'
check 'if blocks 1 100 1 13 100 10 1 98 1 all if block 13 99 10 minecraft:water' ALL_FIRST
issue 'tick step 7'
check 'if block 1 99 1 minecraft:water if block 13 99 10 minecraft:water' STILL_SECOND
issue 'tick step 1'
check 'if blocks 1 99 1 13 99 10 1 98 1 all' ALL_SECOND
issue 'tick unfreeze'
marrow-fleet "${args[@]}"
