#!/usr/bin/env bash
# One voxel per column. A single forced chunk keeps the center and its
# surrounding FULL chunks loaded, with the northwest edge outside that area.
source "$(dirname "$0")/server-fixture.sh"
server_fixture spiral "${1:?Supply a comma-separated fleet host list}" peer spiral
args+=(--expect-log PUMP_SPIRAL_CHARGED --expect-log PUMP_COUNT_4225
       --expect-log PUMP_COUNT_4226 --expect-log PUMP_COUNT_4761)
issue 'forceload add 4096 4096'
issue 'forceload add 4063 4063'
wait_for_ticks 6
issue 'fill 4060 -64 4060 4065 -63 4065 minecraft:stone'
issue 'fill 4094 -64 4094 4097 -63 4097 minecraft:stone'
for x in 4061 4062 4063 4064 4095 4096; do issue "setblock $x -64 $x minecraft:water"; done
issue 'setblock 4096 -64 4095 minecraft:water'
issue 'forceload remove 4063 4063'
issue 'tick sprint 400t'
wait_for_ticks 5
check 'if block 4064 -64 4064 minecraft:water unless loaded 4063 -64 4063' EDGE_ABSENT
issue 'setblock 4096 -62 4096 minecraft:redstone_block'
issue 'setblock 4096 -63 4096 rangedpumps:pump'
issue 'tick freeze'
issue 'setblock 4096 -62 4096 minecraft:air'
issue 'tick step 1'
check 'if block 4096 -64 4096 minecraft:andesite if block 4095 -64 4095 minecraft:water' CENTER
issue 'tick step 1'
check 'if block 4095 -64 4095 minecraft:andesite if block 4096 -64 4095 minecraft:water' NORTHWEST
issue 'tick step 1'
check 'if block 4096 -64 4095 minecraft:andesite' NORTH
issue 'tick unfreeze'
issue 'tick sprint 5000t'
wait_for_ticks 4
check 'if block 4064 -64 4064 minecraft:andesite unless loaded 4063 -64 4063' NO_TICKET
issue 'tick freeze'
issue 'forceload add 4063 4063'
issue 'forceload add 4063 4096'
issue 'forceload add 4096 4063'
wait_for_ticks 4
check 'if block 4063 -64 4063 minecraft:water if block 4062 -64 4062 minecraft:water' STILL_WAITING
issue 'tick step 1'
check 'if block 4063 -64 4063 minecraft:andesite if block 4062 -64 4062 minecraft:water' SAME_CELL
issue 'tick unfreeze'
issue 'tick sprint 900t'
wait_for_ticks 2
check 'if block 4062 -64 4062 minecraft:andesite if block 4061 -64 4061 minecraft:water' RANGE_LIMIT
marrow-fleet "${args[@]}"
