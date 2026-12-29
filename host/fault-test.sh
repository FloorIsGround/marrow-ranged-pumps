#!/usr/bin/env bash
# This intentionally faulty peer is the only service in this disposable run.
source "$(dirname "$0")/server-fixture.sh"
server_fixture fault "${1:?Supply a comma-separated fleet host list}" fault free
issue 'forceload add 8 8'
wait_for_ticks 6
issue 'tick freeze'
issue 'fill 7 -64 7 9 -60 9 minecraft:stone'
issue 'fill 8 -64 8 8 -61 8 minecraft:water'
issue 'setblock 8 -60 8 rangedpumps:pump'
issue 'tick step 1'
check 'if block 8 -61 8 minecraft:stone if block 8 -62 8 minecraft:water' FIRST_WAKE
issue 'tick step 7'
check 'if block 8 -62 8 minecraft:water' NO_EARLY_REPLAY
issue 'tick step 1'
check 'if block 8 -62 8 minecraft:stone if block 8 -63 8 minecraft:water' LOCAL_RESUME
issue 'tick step 8'
check 'if block 8 -63 8 minecraft:stone if block 8 -64 8 minecraft:water' LOCAL_CADENCE
issue 'tick unfreeze'
marrow-fleet "${args[@]}"
