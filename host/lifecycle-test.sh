#!/usr/bin/env bash
# The test alone adds and removes a ticket. The mod must allow the owner
# chunk to go away, then serve the same tank through new PortBus endpoints.
source "$(dirname "$0")/server-fixture.sh"
server_fixture lifecycle "${1:?Supply a comma-separated fleet host list}" peer lifecycle
args+=(--expect-log PUMP_OBSERVED_LOAD --expect-log PUMP_OBSERVED_UNLOAD
       --expect-log PUMP_OWNER_FULL --expect-log PUMP_OWNER_ABSENT --expect-log PUMP_OWNER_RESTORED)
issue 'forceload add 8200 8200'
wait_for_ticks 6
issue 'tick freeze'
issue 'fill 8195 -64 8199 8205 -60 8201 minecraft:stone'
issue 'fill 8200 -64 8200 8200 -62 8200 minecraft:water'
issue 'setblock 8196 -62 8200 minecraft:water[level=4]'
issue 'setblock 8204 -62 8200 minecraft:oak_slab[waterlogged=true]'
for x in 8196 8200 8204; do issue "setblock $x -61 8200 rangedpumps:pump"; done
issue 'tick step 2'
check 'if block 8196 -62 8200 minecraft:water[level=4]' FLOWING_IGNORED
check 'if block 8204 -62 8200 minecraft:oak_slab[waterlogged=true]' WATERLOGGED_IGNORED
check 'if block 8200 -62 8200 minecraft:andesite if block 8200 -63 8200 minecraft:water' ONE_BUCKET
issue 'tick unfreeze'
issue 'forceload remove 8200 8200'
issue 'tick sprint 400t'
wait_for_ticks 2
check 'unless loaded 8200 -61 8200' UNLOADED
issue 'forceload add 8200 8200'
wait_for_ticks 2
check 'if block 8200 -62 8200 minecraft:andesite if block 8200 -63 8200 minecraft:water' STILL_FULL
issue 'setblock 8200 -60 8200 minecraft:cauldron'
check 'if block 8200 -60 8200 minecraft:water_cauldron[level=3] if block 8200 -63 8200 minecraft:andesite if block 8200 -64 8200 minecraft:water' DRAIN_WAKE
issue 'setblock 8200 -61 8200 minecraft:air'
issue 'setblock 8200 -61 8200 rangedpumps:pump'
check 'if block 8200 -64 8200 minecraft:andesite' NEW_PUMP
marrow-fleet "${args[@]}"
