# Verification and compatibility

The compatibility target is [Ranged Pumps 1.3.0](https://www.curseforge.com/minecraft/mc-mods/ranged-pumps/files/5508029) for NeoForge 1.21.1. The port runs on Minecraft 26.4.1, Marrow 0.3.25 and Blood 0.0.26. See [provenance and input hashes](PROVENANCE.md).

## Verification results for 0.1.0

### Build and simulations

- Blood checked and linted the pump and both disposable test mods. It ran 34 direct tests. The copy-size advisory on the 112-byte machine record is intentional. Port transactions prepare a snapshot and commit only after the host accepts the response.
- Marrow ran all 32 tests shipped with the mod. Package and repository checks passed strict wiring, sandbox and texture validation. The packed files matched the source, including both MIT notices. Standalone and optional fuses passed side checks and inspection with one and three modules respectively.
- Both integrated provider tests passed. The 1,100-callback model checked the actual pump against the eager reference with and without the service. The larger 515-pump test used the same active IDs per tick in both modes.
- Blood ran 1,000 generated transfer sequences of 80 actions each, plus 256 seeds each for spiral coverage and calendar ordering. The generic Marrow block fuzzer completed 8,000 local steps and another 240,000 across three larger runs without traps or violations. Each additional run used 500 episodes of 160 steps. The seed and fault-rate pairs were `247496` at 0%, `5508029` at 10% and `130` at 35%.

### Minecraft fleet

| Environment | Standalone | With the real optional host |
| --- | --- | --- |
| Windows | World, ports and restart, owner lifecycle, spiral, burst, client, fuzz | World, ports and restart, owner lifecycle, spiral, burst, client |
| Linux, two hosts | World, ports and restart, client, fuzz on each | World and ports with restart on each |

The final matrix passed 26 jobs. It comprised 19 server scenarios, including six fresh-JVM restarts, four client runs and three native fuzz runs. The additional Windows server case used the deliberately faulty service in isolation. It delivered one valid wake, omitted the next, then observed one local failover with no duplicate collection or loss of the eight-tick cadence. Each fleet fuzz run exercised 8,000 steps without traps or violations.

Each standalone game session logged its mode exactly once. Real hosted sessions logged their mode and a first validated dispatch with no failover. The burst recorded `RANGED_PUMPS_SIM_DISPATCH count=130`. Matching standalone and hosted server cases reached the same checkpoints. Each client completed all 25 scenario steps and its extra strict-log check. The scenario allows three offline account and Realms log patterns. Captures showed the pump’s top and sides, held item and native energy and redstone status messages.

Config files, chunk unloads, freeze, stepping and full restarts ran in Minecraft. Hot state and config callbacks, a switch between scheduling modes across saves, damaged saves, a rejected world edit, stale chunk snapshots and the two-pump contention cases used SimHost. The live fluid cases covered water and lava. No claim is made for every third-party fluid or network.

## Black-box reference

An isolated NeoForge 21.1.269 GameTest server ran the 1.3.0 artifact. The observer used the game registry, world block states and public capabilities. The mod was present at runtime only. Each run changed one or more server settings and placed fixed source cells relative to the pump.

| Experiment | Observation in 1.3.0 |
| --- | --- |
| Default server config | Range 64, interval 8, 32,000 mB, 32,000 FE, no move charge, 100 FE per drain, energy enabled and stone replacement enabled. |
| Pump at Y −60 in a world with floor −64 | The center column is visited on ticks 1, 9, 17 and 25. The northwest column starts on tick 33, north on 65 and northeast on 97. |
| One layer, speed 1, one FE per move | At the default range the pump finishes after 17,161 moves. Sources at diagonal offsets −63, −64 and −65 become stone. The source at −66 stays put. Four drains total leave 14,439 of the initial 32,000 FE. |
| Flowing water, a waterlogged slab and mixed fluids | A level-4 water block and the slab yield nothing. The slab stays waterlogged. A different liquid remains in the world while the first is stored. |
| Redstone and output | Powered redstone stops scanning. Removing it resumes on the next eligible phase. An adjacent empty cauldron receives a bucket after collection even with the pump paused. |
| Capabilities | Energy supports insertion and extraction. The fluid handler rejects input. |
| Physical block | Hardness and blast resistance 1.9, stone sounds and an ordinary block drop. |

The [1.3.0 guide](https://refinedmods.com/ranged-pumps/v1.3.0/index.html) is useful for general operation. The range boundary above comes from the runtime observation. Later 2.0.0 behavior was outside the target.

## Intentional differences and limits

- **FE safety.** The reference collected a source with only 1 FE available against a configured 100 FE cost. This port waits for the complete move and drain charge and leaves the cursor on the source. In energy-free mode it disconnects the battery and preserves stored FE. The reference refills its energy buffer in that mode.
- **World edits.** A source must be a free-standing block that Marrow identifies as a full bucket and maps back to that exact fluid state. Water and lava were exercised in Minecraft. Other fluids depend on the host mapping. A failed replacement spends nothing. An intentional air replacement follows normal Minecraft fluid behavior and can refill. A per-tick write set prevents duplicate claims within a batch.
- **Bounds and timing.** The interval has a minimum of one tick. A pump never receives more than one scan per running tick. At most 256 pump appointments run in a tick, so a larger synchronized burst queues. Delayed work does not grant catch-up operations. Turn off redstone to resume a paused scan. A completed scan remains complete after the tank is emptied.
- **Availability.** The host must expose the pump and target through its chunk mirror. No chunk ticket is requested. A load event normally wakes the affected group. A separate bounded check covers an early or missing event, including a chunk that returns during a freeze. It checks at most 32 keys per host callback and backs off to one check per affected key every 20 callbacks. While frozen, readiness can change but gameplay cannot advance.
- **Automation.** All six faces share one tank and one energy balance. The native unit is 1/81 mB. Only successful transfers reduce the tank. Auto-output tries adjacent insertable ports and empty vanilla cauldrons. A blocked port gets a limited retry. An empty side relies on a neighbor update or another collection. Arbitrary fluid containers and manual bucket clicks are outside the port's interaction model.
- **Block identity and durability.** The block is immovable by pistons to keep coordinate-bound machine state safe. Ordinary drops contain neither tank nor energy. State uses Marrow world saves, explicit checkpoints and dirty snapshots every 100 normal ticks. Stored amounts survive a normal restart, hot state restore and config reload. A corrupt snapshot suspends operation and remains untouched. This is a new Marrow save format with no NeoForge save importer. No transactional guarantee is made across an abrupt process kill during a world save.
- **Placement.** Player hooks and neighbor events handle normal interaction. Command placement and replacement also use the bounded block-change stream. A burst exceeding the host’s retained change history can miss command-only changes. Interaction or a neighbor update can discover an untracked pump. Large arbitrary edits by other world editors have not been certified.

## Independent timing check

The [reference test](../ranged_pumps/src/host/reference_tests.blood) constructs a complete 100-cell path using nested loops. A simple normal-tick model decides when to advance and what to charge. It uses its own position list and arithmetic. The actual server hooks run against Marrow SimHost, including energy delivery, fractional fluid withdrawal, redstone changes, capacity limits, frozen ticks and owner unloads. The test compares cursor, liquid identity, amount and FE after every one of 1,100 callbacks, then checks the complete resulting field.

The [optional provider test](../host/provider-test.sh) reuses the same normal-tick reference. It first fuses the three unchanged mod folders together. It then builds an isolated SDK test workspace with a [test-only bridge](../tests/provider_bridge.blood). The bridge passes the consumer’s messages to the real service handler in a second SimHost. The test runs the provider hook before the pump on even frames and after the pump on odd ones. Every callback must match the reference, keep the service active and leave the local calendar empty. This checks the integrated algorithms in process. The live tests exercise the actual Marrow service bus. A [second in-process test](../tests/provider_checks.blood) gives 515 pumps the same initial deadline. It compares service counts for each ID against the local calendar after every tick, enforcing the 256, 256, 3 split and eight ticks between services over eight cycles.

The [standalone calendar](../ranged_pumps/src/core/calendar.blood) stores one removable FIFO appointment per ID. The [service-backed path](../ranged_pumps/src/core/deadlines.blood) uses per-ID deadlines and per-tick counts while the optional host selects due IDs. Only changed deadlines cross the service in pages of up to 128. There is no service call on a tick with no changes or due work. At most two due pages are consumed per tick. More than 4,096 changed registrations pending at once switches the session to the local calendar to bound calls. Whole responses are checked against the expected clock, count, known live registrations, uniqueness and due time before world work. An invalid response causes a single reconstruction from local records. Provider-reported elapsed time never authorizes extra scans.

## Repeatable checks

On Linux, put the requested runtime and compiler on `PATH` and set `BLOOD_CC` for the supported Clang driver. The verification script discovers the SDK and native library relative to Marrow or uses explicit `MARROW_SDK` and `MARROW_LIB`.

```sh
host/verify.sh
host/benchmark.sh
```

The verification script stages the SDK in a temporary directory. The direct Blood run includes [two extra tests](../tests/transition_tests.blood) in that temporary workspace. Three fresh SimHost instances use standalone, scripted hosted and standalone timing in sequence. They exchange saved bytes and corresponding world blocks. The first test checks a one-droplet withdrawal, 37 unloaded ticks, exact delays, cursor and FE balances. The second starts the consumer with 4,097 pending registrations. It checks that the client makes only the handshake calls and serves all 4,097 IDs locally, exactly once in 17 ticks.

The script checks Blood packages, runs the tests directly and via Marrow, checks the asset inputs, runs sandbox and strict wiring checks, packs two layers, checks their file lists, byte-compares all packaged inputs including the notices and PNGs, fuses a release clot with side checking and inspects the result. It also runs Marrow’s generic block fuzzer and validates the client scenario. Scenario validation alone does not launch Minecraft.

With compatible optional sources available locally, set `SIM_MODS` as in [the build instructions](../README.md#optional-simulated-ticks) and run `host/provider-test.sh` for the additional integration check. Marrow 0.3.25’s package sandbox disallows the host’s non-SDK dependency on its separate scheduler. The standalone consumer passes sandbox checks. The three-module fuse uses strict wiring and side checking.

For disposable fleet runs, pass a configured host list as the first argument. The scripts explicitly select runtime 0.3.25, queue jobs, reserve one slot at a time and write evidence under `build/` or `RESULTS`. Run without `SIM_MODS` for the standalone path. Set `SIM_MODS` to include both optional sources in a world, ports, lifecycle, spiral, burst or client run. The fault injection fixture uses its own scripted service in isolation. Never add the test fixtures to a gameplay pack.

| Command | Live assertion |
| --- | --- |
| `host/world-test.sh "$HOSTS"` | Freeze, step, direct redstone, strong and weak power through stone, both dimension floors, water and lava, mixing protection, cauldron output and item drop. |
| `host/ports-test.sh "$HOSTS"` | The live RecipeManager assembles the pump and returns both buckets. A different center ingredient fails. Another mod checks FE input, output and simulation, holds a source at 99 FE, pulls 1 then 80,999 native fluid units, and receives 101,000 by auto-push. A fresh JVM restores exactly 61,000 units and 41 FE and reaches the fourth source within one scan interval after 59 more FE. |
| `host/sections-test.sh "$HOSTS"` | On 0.3.26, prime 16 pumps at Y=200 with distinct FE balances and one water bucket each. Require all 16 columns to disappear from the mirror, FULL heightmap and ports. Restore once running and once frozen, with a single step to reconnect. The peer logs any transient scalar-air and unloaded-section split it sees. |
| `host/lifecycle-test.sh "$HOSTS"` | Server config, accessible and inaccessible owner chunk, registration after reload, a one-bucket tank, flowing water, a waterlogged slab, alternate replacement and placement of a fresh pump. |
| `host/spiral-test.sh "$HOSTS"` | A peer charges a one-layer pump with one FE per move. The pump stops at 4,225 cells when the next chunk is absent. It resumes at cell 4,226 and finishes at 4,761 for range 33, with exactly six buckets. |
| `host/burst-test.sh "$HOSTS"` | 130 simultaneously due machines, two more than a single service page can hold. All first sources change together. The next layer stays intact until tick nine. |
| `host/fault-test.sh "$HOSTS"` | A test service returns one valid wake and then omits a due ID. The pump must switch to local timing, keep its phase, and make no further service calls. |
| `host/client-test.sh "$HOSTS"` | Creative placement with the item, three nonblank screenshots, empty-hand status with no FE and after applying redstone, block-state assertions and strict input and log checks. |
| `host/fuzz-test.sh "$HOSTS"` | 100 runs of 80 Marrow fuzz steps at a 0.10 fault rate, separate from the domain-specific conservation tests. |

## Scheduling microbenchmark

The release-mode [benchmark](../tests/benchmark.blood) compares the standalone calendar to a [normal-tick loop](../tests/benchmark_model.blood) over every pump. It runs the same pump operations on independent initial state, checks every resulting pump for equality, excludes setup and alternates measurement order. The workload uses an eight-tick interval, a paid move, occasional synthetic source cells and 2,048 ticks. Times below are medians of seven trials after a warmup on one Linux machine. The loops contain no Minecraft world calls, service traffic or saves.

| Pumps | Active | Normal loop visits | Appointments serviced | Normal loop ms | Calendar ms |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 4,096 | 0 | 8,388,608 | 0 | 6.540 | 0.003 |
| 4,096 | 32 | 8,388,608 | 8,192 | 6.366 | 0.610 |
| 4,096 | 192 | 8,388,608 | 49,152 | 6.874 | 4.435 |
| 192 | 192 | 393,216 | 49,152 | 0.638 | 4.193 |

The calendar reduced work on sparse fields. For 192 fully active pumps, the simple loop was faster.

### Optional provider comparison

Run `host/provider-test.sh --benchmark` with `SIM_MODS` set. This [separate benchmark](../tests/provider_benchmark.blood) checks the same final pump states and number of appointments in three modes. It rotates the measurement order, runs a warmup and reports median milliseconds over seven trials of 2,048 ticks each. The local and hosted paths both call the consumer’s dispatch function. The normal loop runs as one timed block. Dispatch is timed once per simulated tick. Compare columns within a table, since these two benchmarks have different harnesses.

| Pumps | Active | Normal loop ms | Local dispatch ms | Hosted dispatch ms | Shared host tick hook ms |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 4,096 | 0 | 10.693 | 0.045 | 0.055 | 6.690 |
| 4,096 | 32 | 10.348 | 0.756 | 3.453 | 6.664 |
| 4,096 | 192 | 9.732 | 5.110 | 12.979 | 6.642 |
| 192 | 192 | 0.591 | 4.464 | 13.303 | 6.726 |

Hosted dispatch includes encoding, decoding, the in-process bridge, the real scheduler and validation. The provider’s shared tick hook is reported separately because it runs once for all consumers. Both columns exclude the artificial frame advance. All cases exclude one-time discovery, world access, disk I/O and the native service transport. The local calendar was faster than hosted dispatch in these samples. These measurements establish neither an in-game TPS change nor a performance benefit from installing the optional pair.
