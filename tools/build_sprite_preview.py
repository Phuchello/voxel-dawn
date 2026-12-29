"""Build a local Studio preview from the six PNGs without changing src or uploading.
Usage: python tools/build_sprite_preview.py [--wave5] (requires Pillow and Rojo).
"""
import argparse
from itertools import groupby
import json
from pathlib import Path
import shutil
import subprocess
import tempfile

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
ATLAS = ROOT / "assets/sprites/package_a"
DECODER = """--!nocheck
assert(game:GetService("RunService"):IsStudio())
local service = game:GetService("AssetService")
local images = {}
local function add(name,w,h,packed)
    local raw = buffer.create(w*h*4)
    local offset = 0
    for count,rgba in packed:gmatch("(%x+):(%x+);") do
        local value = tonumber(rgba,16)
        local limit = offset+tonumber(count,16)*4
        if value ~= 0 then
            for i=offset,limit-4,4 do buffer.writeu32(raw,i,value) end
        end
        offset=limit
    end
    assert(offset == buffer.len(raw))
    local img = service:CreateEditableImage({Size=Vector2.new(w,h)})
    assert(img, "Insufficient memory for "..name)
    img:WritePixelsBuffer(Vector2.zero,Vector2.new(w,h),raw)
    images[name] = img
end
"""


def preview():
    lines = [DECODER]
    for name in json.loads((ATLAS / "atlas_manifest.json").read_text())["atlases"]:
        with Image.open(ATLAS / name) as image:
            pixels = image.convert("RGBA").tobytes()
            values = (int.from_bytes(pixels[i:i+4], "little") for i in range(0, len(pixels), 4))
            runs = "".join(f"{sum(1 for _ in seq):x}:{value:x};" for value, seq in groupby(values))
            lines.append(f'add("{name}",{image.width},{image.height},"{runs}")')
    return "\n".join(lines + ["return images\n"])


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--wave5", action="store_true", help="Start and restart at Blood Moon")
    parser.add_argument("--stress", action="store_true", help="Studio only, 50 Walkers + Boss with a protected player")
    args = parser.parse_args()
    out = ROOT / "build" / ("VD-BossQA.rbxlx" if args.wave5 else "VD-PixelQA.rbxlx")
    if args.stress:
        out = ROOT / "build/VD-StressQA.rbxlx"
    out.parent.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory() as temp:
        folder = Path(temp)
        shutil.copytree(ROOT / "src", folder / "src")
        shutil.copy(ROOT / "default.project.json", folder)
        (folder / "src/client/StudioAtlasPreview.luau").write_text(preview(), encoding="utf-8")
        if args.wave5 or args.stress:
            wave = folder / "src/server/WaveService.luau"
            code = wave.read_text(encoding="utf-8")
            assert code.count("currentWave = 1") == 3
            if args.stress:
                original = "Walkers = 6,\n\t\tRunners = 4,\n\t\tSpawnInterval = 1.1,"
                assert code.count(original) == 1
                code = code.replace(original, "Walkers = 50, Runners = 0, SpawnInterval = 0.01,")
                config = folder / "src/shared/Config/GameConfig.luau"
                data = config.read_text(encoding="utf8")
                assert "DEMO_MAX_ACTIVE_ENEMIES = 40" in data
                config.write_text(data.replace("DEMO_MAX_ACTIVE_ENEMIES = 40", "DEMO_MAX_ACTIVE_ENEMIES = 51"), encoding="utf8")
                server = folder / "src/server/init.server.luau"
                guard = """assert(game:GetService("RunService"):IsStudio())
game.Players.PlayerAdded:Connect(function(player)
    player.CharacterAdded:Connect(function(char)
        local field = Instance.new("ForceField")
        field.Visible = false
        field.Parent = char
    end)
end)
"""
                server.write_text(guard + server.read_text(encoding="utf8"), encoding="utf8")
                with (folder / "src/client/init.client.luau").open("a", encoding="utf8") as f:
                    f.write("\n" + (ROOT / "tools/studio_benchmark.luau").read_text(encoding="utf8"))
            wave.write_text(code.replace("currentWave = 1", "currentWave = 5"), encoding="utf-8")
        subprocess.run(["rojo", "build", str(folder / "default.project.json"), "-o", str(out)],
                       check=True, cwd=ROOT)
    print(out)
