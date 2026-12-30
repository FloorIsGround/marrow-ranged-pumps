#!/usr/bin/env bash
# Deliberately reload high sections in a burst, first running and then frozen.
source "$(dirname "$0")/server-fixture.sh"
MARROW_RUNTIME=0.3.26 server_fixture sections "${1:?Supply a fleet host}" peer sections
args+=(--expect-log PUMP_16_PRIMED --expect-log PUMP_16_RUNNING_RESTORED
       --expect-log PUMP_16_VISIBLE_FROZEN --expect-log PUMP_16_FROZEN_RESTORED
       --expect-log 'PUMP_16_ABSENT phase=2' --expect-log 'PUMP_16_ABSENT phase=4')
area='8192 8192 8255 8255'
issue 'difficulty peaceful'
issue 'forceload add 0 0'
issue 'tick rate 60'
issue "forceload add $area"
wait_for_ticks 8
issue 'tick freeze'
issue 'fill 8199 197 8199 8201 200 8201 minecraft:stone'
issue 'fill 8200 198 8200 8200 199 8200 minecraft:water'
issue 'setblock 8200 200 8200 rangedpumps:pump'
issue 'clone 8199 197 8199 8201 200 8201 8215 197 8199'
issue 'clone 8199 197 8199 8217 200 8201 8231 197 8199'
issue 'clone 8199 197 8199 8249 200 8201 8199 197 8215'
issue 'clone 8199 197 8199 8249 200 8217 8199 197 8231'
issue 'tick unfreeze'
wait_for_ticks 4
for mode in RUNNING FROZEN; do
    issue "forceload remove $area"
    issue 'tick freeze'
    issue 'tick step 1024t'
    wait_for_ticks 19
    check 'unless loaded 8200 200 8200' "ABSENT_$mode"
    if [[ $mode == RUNNING ]]; then issue 'tick unfreeze'; fi
    issue "forceload add $area"
    wait_for_ticks 4
    check 'if block 8200 200 8200 rangedpumps:pump if block 8200 199 8200 minecraft:stone if block 8200 198 8200 minecraft:water' "INTACT_$mode"
    if [[ $mode == FROZEN ]]; then
        issue 'tick step 1'
        wait_for_ticks 2
    fi
done
marrow-fleet "${args[@]}"
