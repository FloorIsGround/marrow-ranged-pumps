# Provenance

This is an independently written, unofficial Blood implementation of Refined Mods’ Ranged Pumps for Marrow. Refined Mods created the original mod and the pump textures. This project has no affiliation with or endorsement by Refined Mods or MarrowMC.

## Behavior reference

The target is [Ranged Pumps 1.3.0 on CurseForge](https://www.curseforge.com/minecraft/mc-mods/ranged-pumps/files/5508029) for NeoForge and Minecraft 1.21.1. The reference JAR has SHA-256 `3ed1392e19b76168541e7441cdf7f5739651d72778ed631c405146e2691c0676`. See the [versioned guide](https://refinedmods.com/ranged-pumps/v1.3.0/index.html) and [project description](https://www.curseforge.com/minecraft/mc-mods/ranged-pumps).

Inputs were public documentation and metadata, declarative recipe, model, loot and English text data, a generated default server config, and observations from a separate test world. A black-box GameTest fixture placed ordinary blocks, queried public fluid and energy capabilities, supplied FE and redstone, and recorded block states and balances at specified ticks. No upstream Java, class files, translated implementation or decompiled code were used. No upstream JAR or test world is distributed. [Verification](VERIFICATION.md) describes the measurements and intentional differences.

## Original artwork and notice

Three unmodified block textures are included under [the complete upstream MIT notice](../ranged_pumps/LICENSE-UPSTREAM), copyright © 2016–2024 Refined Mods. The bytes match [the release tree](https://github.com/refinedmods/rangedpumps/tree/58aaea64af18421613df873ea7f9e9252997fff9/src/main/resources/assets/rangedpumps/textures/block) at commit `58aaea64af18421613df873ea7f9e9252997fff9`. The notice matches [LICENSE.md at that commit](https://github.com/refinedmods/rangedpumps/blob/58aaea64af18421613df873ea7f9e9252997fff9/LICENSE.md). The local texture directory is [here](../ranged_pumps/assets/rangedpumps/textures/block).

| File | SHA-256 | Git blob |
| --- | --- | --- |
| pump_bottom.png | `a8e5404ed268a765fcc09b7ba763a7cec07137f1883fb8d65a460dcbfba3c9d9` | `b8b91204e0039f1b6d8dd373f7767d09d471afac` |
| pump_side.png | `0b743bfcb01ef1641f3ed7b1d107808ea0e5dd396d79799b5a9ab2b3ce275d78` | `25ea3e33b697b1224e005eacc61e30fcea659ff4` |
| pump_top.png | `f7c35d068976a5ad33f3a385cc54d6d0c18c7e3eb1873f2b9ecac154680c1da4` | `9975c4622f791ec7b1c02e4ad6a6d842b813ebab` |
| LICENSE-UPSTREAM | `e751507dccac2d29c4016cd56473905f3be197a885e88e5c89113549972a3bb4` | `4e49080024d294e3946fdc5ba395916c1600f59e` |

Vanilla models, blocks and ingredients are referenced by Minecraft resource ID. There are no bundled vanilla textures, game libraries or logos. Keep both notices with distributions, including pairs of code and asset layers.

## Port and scheduling

The port and its standalone deadline calendar are original Blood code, copyright © 2026 FloorIsGround, distributed under the [MIT license](../LICENSE). No scheduler library source or binary is included.

The two MIT service client files below come from FloorIsGround’s wake probe. Only their namespace declaration changed from `wake_probe` to `ranged_pumps`. They encode and validate messages for the optional service. They include no scheduling engine. The original [MIT notice](../ranged_pumps/LICENSE) accompanies the source.

| File | SHA-256 before namespace change | SHA-256 in this project |
| --- | --- | --- |
| [wake_client.blood](../ranged_pumps/src/host/wake_client.blood) | `cbf8368ef7cabf890358bf124c755884773dc0c24b0063c9168896aa4d106018` | `2e26613922aeb18944158b6563b0e0d42f93b6422ed30d4c9ca7199e4fa2c425` |
| [wake_client_tests.blood](../ranged_pumps/src/host/wake_client_tests.blood) | `79fd0e778e81321b41648cc6f28a59f4a4af75ca6dbd45d6e641b4077302df6a` | `e3d03ecf67321f5732c29aee914c1b0d9c2db0a46ad0bb153d9cb9789e5b0e41` |

Run `python3 host/check-inputs.py` to check the pinned files and verify the recipe. The full verification script also checks both package layers with asset optimization disabled via `--no-shrink` to preserve the original PNGs byte for byte.
