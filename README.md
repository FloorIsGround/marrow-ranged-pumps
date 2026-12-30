# Ranged Pumps for Marrow

An unofficial port of Refined Mods’ [Ranged Pumps 1.3.0](https://www.curseforge.com/minecraft/mc-mods/ranged-pumps/files/5508029). Built for Minecraft 26.4.1, Marrow 0.3.26 and Blood 0.0.26. The mod adds a single block and item, `rangedpumps:pump`. It needs no other mod to load.

<!-- release-gallery -->
![The pump replaced the lava source with stone and moved one bucket to the adjacent cauldron.](docs/media/transfer.png)

[Download 0.1.3](https://github.com/FloorIsGround/marrow-ranged-pumps/releases/tag/v0.1.3) · Install on both client and server · [Release checks](release/README.md)

<details>
<summary>More gameplay screenshots</summary>

![The redstone block pauses the pump above a lava source. The cauldron is empty.](docs/media/paused.png)

The redstone block pauses the pump above a lava source. The cauldron is empty.

</details>

<!-- /release-gallery -->

## Reload fix in 0.1.2

Back up your world before upgrading. A pump now waits for its section and target cell to be readable, so partial loads do not erase stored resources or spend FE on an unavailable target. Redstone is sampled on demand. The old watch could keep columns resident after the last chunk ticket was removed. Restore a backup if a previous version already lost data.

## Heightmaps in 0.1.1

The pump now counts toward motion heightmaps, including when redstone has paused it. The tag adds to Minecraft’s defaults. In an existing world, an old heightmap can persist until a block update causes the column to be recalculated.

## Using a pump

Craft the pump with this shaped recipe or find it under Ranged Pumps in the creative inventory.

| Left | Middle | Right |
| --- | --- | --- |
| Obsidian | Iron pickaxe | Obsidian |
| Lava bucket | Diamond block | Water bucket |
| Obsidian | Iron pickaxe | Obsidian |

Place it above the liquid, connect an FE source and leave the redstone signal off. Right-click with an empty main hand for the stored liquid, charge and current state. A redstone signal pauses scanning. Output can keep running.

- The pump starts directly below itself, visits every Y down through the dimension’s floor, then moves to the northwest corner of the next square and proceeds clockwise. A completed pass stops. Place a fresh pump to start over.
- Eligible sources yield one bucket each. Waterlogged blocks, flowing liquid and a different fluid from the current tank contents stay intact. With less than a full bucket of free space, the scanner waits.
- The default tank holds 32 buckets. Take liquid through a compatible Marrow fluid port or place a receiving tank beside the pump. An adjacent empty vanilla cauldron can also accept a full bucket of water or lava.
- Keep the pump and the area being scanned loaded. The pump requests no chunk tickets. Missing terrain pauses the scan at that cell. Frozen ticks and unloaded time earn no extra work.
- Breaking the pump drops the ordinary item. Drain the tank and extract any remaining FE first if you want to keep them.

## Configuration

Use [the example](examples/ranged-pumps.bcfg) as `config/ranged-pumps.bcfg` in the game or server directory. The server owns the settings. The mod handles Marrow’s config reload hook. Restarting the world also applies changes.

| Setting | Default | Meaning |
| --- | --- | --- |
| `range` | 64 | Configured range, 0–1024. The measured final ring is `range + 1`. |
| `speed` | 8 | Normal game ticks per cell, clamped to 1–1024. |
| `tankCapacity` | 32000 | Millibuckets, minimum 1000. |
| `energyCapacity` | 32000 | Maximum stored FE. |
| `energyUsagePerMove` | 0 | FE per cell visited, including dry cells. |
| `energyUsagePerDrain` | 100 | Additional FE for each successful drain. |
| `useEnergy` | true | Set false to disable the energy requirement and energy port. |
| `replaceLiquidWithBlock` | true | Set false to leave air in place of a collected source. |
| `blockIdToReplaceLiquidsWith` | minecraft:stone | A registered non-fluid block without a block entity. Invalid or unsafe choices fall back to stone. |

The [versioned guide](https://refinedmods.com/ranged-pumps/v1.3.0/index.html) describes a default range of 64. The measured 1.3.0 implementation actually visits 131 × 131 columns, including ring 65. The port follows that observed boundary. Range zero still covers the center and its eight neighbors. Reducing storage limits preserves existing contents and prevents further intake beyond the new limits.

## Building

Put the 0.3.26 runtime and Blood 0.0.26 on `PATH` and set `BLOOD_CC` to the supported Clang driver. These Linux commands use the SDK next to that runtime. If your SDK lives elsewhere, set `MARROW_SDK` to the directory containing its `workspace.blood`. An older default SDK can lack the required tick and block hooks. Run commands from the repository root. Build [`ranged_pumps/`](ranged_pumps) for gameplay. The two mods under `tests/` are disposable fixtures. Keep both out of gameplay packs.

```sh
runtime=$(dirname "$(dirname "$(realpath "$(command -v marrow)")")")
export MARROW_SDK="$runtime/sdk"
mkdir -p build
marrow check ranged_pumps --sandbox --strict-wiring --check-textures
marrow test ranged_pumps --sdk "$MARROW_SDK" --db build/test-db
marrow pack ranged_pumps --sdk "$MARROW_SDK" --db build/pack-db --no-shrink -o build/package
marrow fuse ranged_pumps --sdk "$MARROW_SDK" --db build/fuse-db --mc 26.4.1 --sandbox --compile --release --check-sides --exclude-tests -o build/ranged-pumps.clot
marrow inspect build/ranged-pumps.clot --content
```

Build a compiled clot on the target platform, or add the source directory to a Marrow pack and fuse the pack together. Keep the two MIT notices with any distribution. See [provenance](docs/PROVENANCE.md) for texture credits and source details.

## Optional simulated ticks

The standalone build uses its own deadline calendar. It needs no simulator, kit, governor, service download or network connection.

### Single-package setup ([Pulse](https://github.com/FloorIsGround/marrow-pulse))

Install the optional server-only **[Pulse](https://github.com/FloorIsGround/marrow-pulse)** package (`pulse` `0.1.0+`) alongside Ranged Pumps in your server or single-player pack and rebuild. The mod probes `pulse.sim.v1` automatically on the first running tick (with backwards-compatible fallback to `blood_marrow.sim_sched_host.v1`). No client add-on, separate scheduler library, kit or governor is needed. Use only one copy of the host. To switch back, leave Pulse out of the next build.

The service schedules work in loaded chunks. It never loads chunks or grants extra work for time away. The cost of service calls depends on the workload.

### Alternative setup for developers with split sources

To opt in with compatible sources, add `marrow_sim_host` (0.1.0) and `marrow_sim_sched` (0.2.0) as unchanged siblings of `ranged_pumps` before fusing. The host supplies `blood_marrow.sim_sched_host.v1`. Export `SIM_MODS` with the parent directory holding both folders. Keep `MARROW_SDK` set as above.

```sh
mkdir -p build
stage=$(mktemp -d)
cp -R ranged_pumps "$SIM_MODS/marrow_sim_host" "$SIM_MODS/marrow_sim_sched" "$stage/"
marrow check "$stage" --strict-wiring --check-textures
marrow fuse "$stage" --sdk "$MARROW_SDK" --db build/host-db --mc 26.4.1 --compile --release --check-sides -o build/pumps-with-host.clot
```

Run `host/provider-test.sh` to check this optional combination against a normal-tick reference. Add `--benchmark` for a timing comparison. The [verification guide](docs/VERIFICATION.md#repeatable-checks) explains how the checks differ for multi-module builds.

On the first running server tick, the log reports `RANGED_PUMPS_MODE_STANDALONE` or `RANGED_PUMPS_MODE_SIM_HOST`. With the host loaded, the first validated batch also logs `RANGED_PUMPS_SIM_DISPATCH`. On a missing, early, repeated or invalid wake, `RANGED_PUMPS_SIM_FAILOVER` signals that the local calendar has taken over for the rest of that session. Pump contents, world edits and save data always belong to the pump. It is safe to add or remove the provider between server runs.

## Integration and testing

One dynamic PortBus endpoint per resource serves all six faces. Energy accepts and supplies FE using `marrow:energy`. Fluid is extraction-only and uses 81,000 native units per bucket. A simulated transfer changes no balances. Pulling a single droplet from one bucket leaves exactly 80,999 droplets. A blocked connected receiver is retried at most once per 20 normal ticks in the absence of other changes.

Run `host/verify.sh` for the full Linux check, build and fuzz sequence. Run `host/benchmark.sh` for a standalone comparison against a normal-tick loop. See [verification and limits](docs/VERIFICATION.md) for the tests on Minecraft servers and clients, source observations and intentional differences.
