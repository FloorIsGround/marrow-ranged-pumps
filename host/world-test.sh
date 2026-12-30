#!/usr/bin/env bash
# Disposable worlds only. The test harness keeps its two fixture chunks resident.
source "$(dirname "$0")/server-fixture.sh"
server_fixture world "${1:?Supply a comma-separated fleet host list}" solo free
issue 'forceload add 8 8'
issue 'execute in minecraft:the_nether run forceload add 8 8'
wait_for_ticks 6
issue 'tick freeze'
issue 'fill 6 -64 6 10 -59 10 minecraft:stone'
issue 'setblock 8 -61 8 minecraft:water'
issue 'setblock 8 -64 8 minecraft:water'
issue 'setblock 7 -61 7 minecraft:lava'
issue 'setblock 8 -59 8 minecraft:redstone_block'
issue 'setblock 8 -60 8 rangedpumps:pump'
issue 'execute in minecraft:the_nether run fill 7 0 7 9 3 9 minecraft:basalt'
issue 'execute in minecraft:the_nether run setblock 8 0 8 minecraft:lava'
issue 'execute in minecraft:the_nether run setblock 8 1 8 minecraft:lava'
issue 'execute in minecraft:the_nether run setblock 8 2 8 rangedpumps:pump'
check 'in minecraft:the_nether if block 8 1 8 minecraft:lava' FROZEN
# A floor lever powers its support strongly. A redstone block above a
# second support emits only weak power and must not stop that pump.
issue 'fill 1 198 7 12 200 9 minecraft:stone'
for x in 2 10; do
    issue "setblock $x 199 8 minecraft:water"
    issue "setblock $x 200 8 rangedpumps:pump"
done
issue 'setblock 3 201 8 minecraft:lever[face=floor,powered=true]'
issue 'setblock 11 201 8 minecraft:redstone_block'
issue 'tick step 2'
check 'if block 2 199 8 minecraft:water if block 10 199 8 minecraft:stone' CONDUCTION
issue 'setblock 3 201 8 minecraft:air'
issue 'setblock 2 201 8 minecraft:glass'
check 'if block 8 -61 8 minecraft:water' REDSTONE
check 'in minecraft:the_nether if block 8 1 8 minecraft:stone if block 8 0 8 minecraft:lava' FIRST
issue 'setblock 8 -59 8 minecraft:air'
issue 'tick step 6'
check 'if block 8 -61 8 minecraft:water' PHASE
issue 'tick step 1'
check 'if block 8 -61 8 minecraft:stone if block 8 -64 8 minecraft:water' RESUMED
check 'in minecraft:the_nether if block 8 0 8 minecraft:stone' NETHER_FLOOR
check 'if block 2 199 8 minecraft:stone' CONDUCTION_OFF
issue 'tick step 8'
issue 'tick step 8'
issue 'tick step 8'
check 'if block 8 -64 8 minecraft:stone' OVERWORLD_FLOOR
issue 'tick step 8'
check 'if block 7 -61 7 minecraft:lava' NO_MIX
issue 'setblock 8 -59 8 minecraft:cauldron'
issue 'tick step 2'
check 'if block 8 -59 8 minecraft:water_cauldron[level=3]' WATER_OUT
issue 'execute in minecraft:the_nether run setblock 8 3 8 minecraft:cauldron'
issue 'tick step 2'
check 'in minecraft:the_nether if block 8 3 8 minecraft:lava_cauldron' LAVA_OUT
issue 'setblock 8 -60 8 minecraft:air destroy'
check 'positioned 8.5 -59.5 8.5 if items entity @e[type=minecraft:item,distance=..2,limit=1] contents rangedpumps:pump' DROP
issue 'tick unfreeze'
marrow-fleet "${args[@]}"
