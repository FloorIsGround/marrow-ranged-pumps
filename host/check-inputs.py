"""Check licensing inputs, declarative recipe and optional Marrow layers."""

import hashlib
import json
from pathlib import Path
import sys
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]
MOD = ROOT / "ranged_pumps"
PNG = "assets/rangedpumps/textures/block"
EXPECTED = {
    "src/host/wake_client.blood": "2e26613922aeb18944158b6563b0e0d42f93b6422ed30d4c9ca7199e4fa2c425",
    "src/host/wake_client_tests.blood": "e3d03ecf67321f5732c29aee914c1b0d9c2db0a46ad0bb153d9cb9789e5b0e41",
    "LICENSE-UPSTREAM": "e751507dccac2d29c4016cd56473905f3be197a885e88e5c89113549972a3bb4",
    "LICENSE": "e67a20632e6b6e2fc36d3b6fa9384d10e879ae9afd9175d62e46a99a58a4f831",
    f"{PNG}/pump_bottom.png": "a8e5404ed268a765fcc09b7ba763a7cec07137f1883fb8d65a460dcbfba3c9d9",
    f"{PNG}/pump_side.png": "0b743bfcb01ef1641f3ed7b1d107808ea0e5dd396d79799b5a9ab2b3ce275d78",
    f"{PNG}/pump_top.png": "f7c35d068976a5ad33f3a385cc54d6d0c18c7e3eb1873f2b9ecac154680c1da4",
}


def verify(read):
    for path, digest in EXPECTED.items():
        data = read(path)
        if hashlib.sha256(data).hexdigest() != digest:
            raise ValueError(f"Unexpected content in {path}")


verify(lambda name: (MOD / name).read_bytes())
for filename, before in {
    "wake_client.blood": "cbf8368ef7cabf890358bf124c755884773dc0c24b0063c9168896aa4d106018",
    "wake_client_tests.blood": "79fd0e778e81321b41648cc6f28a59f4a4af75ca6dbd45d6e641b4077302df6a",
}.items():
    src = (MOD / "src/host" / filename).read_bytes()
    original = src.replace(b"namespace ranged_pumps\n", b"namespace wake_probe\n", 1)
    if hashlib.sha256(original).hexdigest() != before:
        raise ValueError(f"Unexpected source for {filename}")
if {p.relative_to(MOD).as_posix() for p in MOD.rglob("*.png")} != {
    name for name in EXPECTED if name.endswith(".png")
}:
    raise ValueError("Unexpected images")
for path in MOD.rglob("*.json"):
    json.loads(path.read_text())
motion = json.loads((MOD / "data/minecraft/tags/block/blocks_motion_no_leaves.json").read_text())
if motion != {"replace": False, "values": ["rangedpumps:pump"]}:
    raise ValueError("Pump motion heightmap tag changed")
recipe = json.loads((MOD / "data/rangedpumps/recipe/pump.json").read_text())
if (
    recipe["type"] != "minecraft:crafting_shaped"
    or recipe["pattern"] != ["OPO", "LDW", "OPO"]
    or recipe["key"] != {
        "O": "minecraft:obsidian", "P": "minecraft:iron_pickaxe",
        "L": "minecraft:lava_bucket", "D": "minecraft:diamond_block", "W": "minecraft:water_bucket",
    }
    or recipe["result"] != {"id": "rangedpumps:pump", "count": 1}
):
    raise ValueError("Unexpected shaped recipe")
if len(sys.argv) == 2:
    layers = Path(sys.argv[1])
    code_path, = layers.glob("*.marrow")
    assets_path, = layers.glob("*.zip")
    with ZipFile(code_path) as code, ZipFile(assets_path) as assets:
        verify(lambda name: (assets if name.startswith("assets/") else code).read(name))
        sources = {p.relative_to(MOD).as_posix() for p in MOD.rglob("*") if p.is_file()}
        resources = {path for path in sources if path.startswith(("assets/", "data/"))}
        for layer, names in [(assets, resources), (code, sources - resources | {"content.mcnt"})]:
            if sorted(layer.namelist()) != sorted(names):
                raise ValueError(f"Unexpected files in {layer.filename}")
            for name in names - {"content.mcnt"}:
                if layer.read(name) != (MOD / name).read_bytes():
                    raise ValueError(f"Pack changed the bytes of {name}")
        if code.getinfo("content.mcnt").file_size == 0:
            raise ValueError("Missing exported content")
print("Verified declared inputs and recipe.")
