#!/usr/bin/env bash
# A second mod drives the public ports. The restart uses a new JVM and the
# same disposable world, with the normal FE and storage settings.
source "$(dirname "$0")/server-fixture.sh"
server_fixture ports "${1:?Supply a comma-separated fleet host list}" peer
args+=(--restart --expect-log PUMP_RECIPE_OK --expect-log PUMP_PORTS_READY
       --expect-log PUMP_LOW_FE_HELD --expect-log PUMP_PULL_81000
       --expect-log PUMP_PUSH_101000_REMAINDER_61000)
issue 'forceload add 8 8'
# Startup generation can buffer console commands into the same game tick.
# The peer times the pump's actual delays in normal ticks independently.
wait_for_ticks 6
issue 'fill 6 96 6 10 102 10 minecraft:stone'
issue 'fill 8 97 8 8 100 8 minecraft:water'
issue 'setblock 8 101 8 rangedpumps:pump'
check 'if block 8 100 8 minecraft:water' NO_FE
issue 'setblock 7 101 8 minecraft:gold_block'
wait_for_ticks 8
check 'if block 8 98 8 minecraft:stone if block 8 97 8 minecraft:water' THREE_DRAINS
issue 'setblock 7 101 8 minecraft:diamond_block'
issue 'save-all flush'
args+=(--restart-cmd 'forceload query 8 8')
for ((i=0; i<8; i++)); do args+=(--restart-cmd 'time query gametime'); done
args+=(--restart-cmd 'execute if block 8 97 8 minecraft:stone run say PUMP_FOURTH_DRAIN'
       --restart-expect-log PUMP_RESTORED_61000_FE41 --restart-expect-log PUMP_RESTART_CURSOR_OK
       --restart-expect-log '[Server] PUMP_FOURTH_DRAIN')
marrow-fleet "${args[@]}"
