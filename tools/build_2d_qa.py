#!/usr/bin/env python3
"""Build a clean disposable 2D (FOV=9) Roblox Studio QA place for PR #19 visual overhaul.

Embeds ALL atlases from assets/sprites/package_a/atlas_manifest.json via EditableImage
(including atlas_env_package_a.png and atlas_ui_package_a.png). Uses PixelArenaRenderer
for the full temple stone floor, Dong Son x Duelyst sundial seal, glow pools, and 66x48
reliquary crates — NO legacy sci-fi PixelFloor or blocky 16x16 crate frames.

Optional Studio-QA-only 2D Pixel Hero preview:
If CC0-1.0 Duelyst unit files (f1_general_skinroguelegacy.png/.plist) are available in
--hero-dir (or the local scratch cache), embeds a tiny breathing+run atlas into the
disposable temp build's StudioAtlasPreview ONLY — keeping src/ 100% Package A!

Usage:
  python tools/build_2d_qa.py --wave5 --out path/to/VD-2D-Overhaul-PR19-v5.rbxlx
"""

from __future__ import annotations

import argparse
import os
import plistlib
import re
import shutil
import subprocess
import tempfile
from itertools import groupby
from pathlib import Path

from PIL import Image

from build_sprite_preview import preview

ROOT = Path(__file__).resolve().parents[1]
DEFAULT_HERO_DIR = Path(
    os.environ.get("VOXEL_DAWN_HERO_DIR", str(ROOT / "build" / "duelyst_hero_candidates"))
)
HERO_UNIT = "f1_general_skinroguelegacy"


def _parse_rect(text: str) -> tuple[int, int, int, int]:
    nums = [int(x) for x in re.findall(r"-?\d+", text)]
    return nums[0], nums[1], nums[2], nums[3]


def _encode_image_rle(image: Image.Image) -> str:
    pixels = image.convert("RGBA").tobytes()
    values = (int.from_bytes(pixels[i : i + 4], "little") for i in range(0, len(pixels), 4))
    return "".join(f"{sum(1 for _ in seq):x}:{value:x};" for value, seq in groupby(values))


def _build_studio_hero_preview(hero_dir: Path) -> tuple[str, str] | None:
    png_path = hero_dir / f"{HERO_UNIT}.png"
    plist_path = hero_dir / f"{HERO_UNIT}.plist"
    if not png_path.exists() or not plist_path.exists():
        return None

    sheet = Image.open(png_path).convert("RGBA")
    frames = plistlib.loads(plist_path.read_bytes())["frames"]
    all_keys = sorted(frames.keys())
    idle_keys = [k for k in all_keys if "breathing" in k][:10]
    run_keys = [k for k in all_keys if "run" in k][:8]
    if not idle_keys or not run_keys:
        return None

    def extract(key: str) -> Image.Image:
        info = frames[key]
        fx, fy, fw, fh = _parse_rect(info["frame"])
        if info.get("rotated", False):
            return sheet.crop((fx, fy, fx + fh, fy + fw)).rotate(90, expand=True)
        return sheet.crop((fx, fy, fx + fw, fy + fh))

    raw_idle = [extract(k) for k in idle_keys]
    raw_run = [extract(k) for k in run_keys]
    # Shared union bounding box keeps feet completely anchored between breathing & run
    min_x = min((im.getbbox() or (0, 0, im.width, im.height))[0] for im in raw_idle + raw_run)
    min_y = min((im.getbbox() or (0, 0, im.width, im.height))[1] for im in raw_idle + raw_run)
    max_x = max((im.getbbox() or (0, 0, im.width, im.height))[2] for im in raw_idle + raw_run)
    max_y = max((im.getbbox() or (0, 0, im.width, im.height))[3] for im in raw_idle + raw_run)

    cw, ch = max_x - min_x, max_y - min_y
    gutter = 1
    atlas_w, atlas_h = 512, 512
    atlas = Image.new("RGBA", (atlas_w, atlas_h), (0, 0, 0, 0))

    def pack_seq(seq: list[Image.Image], start_x: int, start_y: int) -> tuple[list[tuple[int, int, int, int]], int, int]:
        rects = []
        x, y = start_x, start_y
        for im in seq:
            crop = im.crop((min_x, min_y, max_x, max_y))
            if x + cw + gutter > atlas_w:
                x = gutter
                y += ch + gutter
            if y + ch + gutter > atlas_h:
                raise RuntimeError("studio_hero_preview.png overflowed 512x256")
            atlas.alpha_composite(crop, (x, y))
            rects.append((x, y, cw, ch))
            x += cw + gutter
        return rects, x, y

    idle_rects, nx, ny = pack_seq(raw_idle, gutter, gutter)
    run_rects, _, _ = pack_seq(raw_run, gutter, ny + ch + gutter)

    def luau_rects(rs: list[tuple[int, int, int, int]]) -> str:
        return "{ " + ", ".join(f"{{ {a}, {b}, {c}, {d} }}" for a, b, c, d in rs) + " }"

    # Target ~48px tall hero display at 12 px/stud -> scale height slightly up cleanly
    world_h = round((ch / 43.0) * 4.4, 2)
    world_w = round(world_h * (cw / ch), 2)

    add_line = f'add("studio_hero_preview.png",{atlas_w},{atlas_h},"{_encode_image_rle(atlas)}")'
    module_luau = f"""--!nocheck
-- Disposable Studio-QA-only 2D Pixel Hero preview (CC0-1.0 Duelyst {HERO_UNIT}).
-- Injected ONLY by tools/build_2d_qa.py; NOT part of src/ or Package A PR commits.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local assets = require(script.Parent.PixelSpriteAssets)
local StudioHeroPreview = {{}}

local ATLAS = "studio_hero_preview.png"
local IDLE_FRAMES = {luau_rects(idle_rects)}
local RUN_FRAMES = {luau_rects(run_rects)}
local WORLD_W = {world_w}
local WORLD_H = {world_h}

local entries = {{}}

local function hidePart(e, inst)
\tif inst:IsA("BasePart") and e.Hidden[inst] == nil then
\t\te.Hidden[inst] = inst.LocalTransparencyModifier
\t\tinst.LocalTransparencyModifier = 1
\tend
end

local function attach(char, camApi)
\tlocal hrp = char:WaitForChild("HumanoidRootPart", 10)
\tlocal hum = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 5)
\tif not hrp or not hum or entries[char] or not char.Parent then
\t\treturn
\tend
\tlocal e = {{
\t\tChar = char,
\t\tRoot = hrp,
\t\tHum = hum,
\t\tHidden = {{}},
\t\tTime = 0,
\t\tFlip = false,
\t\tClip = "",
\t\tFrame = 0,
\t}}
\tfor _, d in ipairs(char:GetDescendants()) do
\t\thidePart(e, d)
\tend
\te.Conn = char.DescendantAdded:Connect(function(d)
\t\thidePart(e, d)
\tend)

\tlocal bb = Instance.new("BillboardGui")
\tbb.Name = "StudioHero2D"
\tbb.Adornee = hrp
\tbb.Size = UDim2.fromScale(WORLD_W, WORLD_H)
\tbb.StudsOffset = Vector3.new(0, 0.25, 0)
\tbb.AlwaysOnTop = false
\tbb.LightInfluence = 0
\tbb.MaxDistance = 0
\tbb.ResetOnSpawn = false
\tbb.Parent = hrp

\tlocal img = Instance.new("ImageLabel")
\timg.AnchorPoint = Vector2.new(0.5, 1)
\timg.Position = UDim2.fromScale(0.5, 1)
\timg.Size = UDim2.fromScale(1, 1)
\timg.BackgroundTransparency = 1
\timg.BorderSizePixel = 0
\timg.ResampleMode = Enum.ResamplerMode.Pixelated
\timg.Parent = bb
\tassets.assign(img, ATLAS)
\te.Billboard = bb
\te.Image = img

\tlocal sh = Instance.new("Part")
\tsh.Name = "StudioHeroShadow"
\tsh.Shape = Enum.PartType.Cylinder
\tsh.Size = Vector3.new(0.02, 3.0, 2.2)
\tsh.CFrame = CFrame.new(hrp.Position.X + 0.25, 1.018, hrp.Position.Z + 0.22) * CFrame.Angles(0, 0, math.rad(90))
\tsh.Color = Color3.fromRGB(8, 10, 16)
\tsh.Material = Enum.Material.SmoothPlastic
\tsh.Transparency = 0.45
\tsh.Anchored = true
\tsh.CanCollide = false
\tsh.CanQuery = false
\tsh.CanTouch = false
\tsh.CastShadow = false
\tsh.Parent = Workspace
\te.Shadow = sh
\tentries[char] = e
end

function StudioHeroPreview.Init(camApi)
\tlocal deadline = os.clock() + 8
\twhile not assets.ready(ATLAS) and os.clock() < deadline do
\t\ttask.wait(0.05)
\tend
\tif not assets.ready(ATLAS) then
\t\treturn
\tend

\tlocal function hook(p)
\t\tp.CharacterAdded:Connect(function(c)
\t\t\tattach(c, camApi)
\t\tend)
\t\tif p.Character then
\t\t\ttask.spawn(attach, p.Character, camApi)
\t\tend
\tend
\tfor _, p in ipairs(Players:GetPlayers()) do
\t\thook(p)
\tend
\tPlayers.PlayerAdded:Connect(hook)

\tRunService.RenderStepped:Connect(function(dt)
\t\tlocal localPlayer = Players.LocalPlayer
\t\tlocal aimPos = camApi and camApi.GetAimPosition and camApi.GetAimPosition() or nil
\t\tfor char, e in pairs(entries) do
\t\t\tif not char.Parent or not e.Root.Parent then
\t\t\t\tif e.Conn then e.Conn:Disconnect() end
\t\t\t\tif e.Shadow then e.Shadow:Destroy() end
\t\t\t\tentries[char] = nil
\t\t\telse
\t\t\t\t-- Continuously enforce hidden 3D character parts (catches late accessories/weapons)
\t\t\t\tfor _, d in ipairs(char:GetDescendants()) do
\t\t\t\t\tif d:IsA("BasePart") and d.LocalTransparencyModifier < 1 then
\t\t\t\t\t\td.LocalTransparencyModifier = 1
\t\t\t\t\tend
\t\t\t\tend
\t\t\t\tlocal moving = e.Hum.MoveDirection.Magnitude > 0.1
\t\t\t\tlocal clipName = if moving then "run" else "idle"
\t\t\t\tlocal frames = if moving then RUN_FRAMES else IDLE_FRAMES
\t\t\t\tlocal fps = if moving then 12 else 8
\t\t\t\tif e.Clip ~= clipName then
\t\t\t\t\te.Clip = clipName
\t\t\t\t\te.Time = 0
\t\t\t\telse
\t\t\t\t\te.Time += dt
\t\t\t\tend
\t\t\t\tlocal idx = (math.floor(e.Time * fps) % #frames) + 1
\t\t\t\tif char == localPlayer.Character and aimPos then
\t\t\t\t\te.Flip = aimPos.X < e.Root.Position.X
\t\t\t\telseif moving then
\t\t\t\t\te.Flip = e.Hum.MoveDirection.X < -0.1
\t\t\t\tend
\t\t\t\tlocal r = frames[idx]
\t\t\t\tif e.Flip then
\t\t\t\t\te.Image.ImageRectOffset = Vector2.new(r[1] + r[3], r[2])
\t\t\t\t\te.Image.ImageRectSize = Vector2.new(-r[3], r[4])
\t\t\t\telse
\t\t\t\t\te.Image.ImageRectOffset = Vector2.new(r[1], r[2])
\t\t\t\t\te.Image.ImageRectSize = Vector2.new(r[3], r[4])
\t\t\t\tend
\t\t\t\te.Shadow.CFrame = CFrame.new(e.Root.Position.X + 0.25, 1.018, e.Root.Position.Z + 0.22) * CFrame.Angles(0, 0, math.rad(90))
\t\t\t\t-- Matching 60 FPS "nhún nhún" squash-and-stretch + bouncy hop
\t\t\t\tlocal clockT = os.clock()
\t\t\t\tif moving then
\t\t\t\t\tlocal hop = math.abs(math.sin(clockT * 9.5))
\t\t\t\t\te.Image.Size = UDim2.fromScale(1 + (0.5 - hop) * 0.14, 1 + (hop - 0.5) * 0.16)
\t\t\t\t\te.Image.Position = UDim2.fromScale(0.5, 1 - hop * 0.08)
\t\t\t\t\te.Image.Rotation = math.sin(clockT * 9.5) * 4.0
\t\t\t\t\tlocal sd = 3.2 * (1 - hop * 0.16)
\t\t\t\t\te.Shadow.Size = Vector3.new(0.03, sd, sd)
\t\t\t\telse
\t\t\t\t\tlocal b = math.sin(clockT * 4.2)
\t\t\t\t\te.Image.Size = UDim2.fromScale(1 - b * 0.045, 1 + b * 0.055)
\t\t\t\t\te.Image.Position = UDim2.fromScale(0.5, 1)
\t\t\t\t\te.Image.Rotation = 0
\t\t\t\t\te.Shadow.Size = Vector3.new(0.03, 3.2, 3.2)
\t\t\t\tend
\t\t\tend
\t\tend
\tend)
end

return table.freeze(StudioHeroPreview)
"""
    return add_line, module_luau


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--wave5", action="store_true", help="Start directly at Wave 5 Blood Moon")
    parser.add_argument("--godmode", action="store_true", help="Attach invisible ForceField for visual-only inspection")
    parser.add_argument("--hero-dir", type=Path, default=DEFAULT_HERO_DIR)
    parser.add_argument(
        "--out",
        type=Path,
        default=ROOT / "build/VD-2D-Overhaul-PR19.rbxlx",
    )
    args = parser.parse_args()
    out: Path = args.out
    out.parent.mkdir(parents=True, exist_ok=True)

    with tempfile.TemporaryDirectory() as temp:
        folder = Path(temp)
        shutil.copytree(ROOT / "src", folder / "src")
        shutil.copy(ROOT / "default.project.json", folder)
        if (ROOT / "rokit.toml").exists():
            shutil.copy(ROOT / "rokit.toml", folder)

        # Embed ALL 8 Package A atlases into Studio-only StudioAtlasPreview.luau
        preview_src = preview()
        hero_bundle = _build_studio_hero_preview(args.hero_dir)
        if hero_bundle is not None:
            add_line, hero_module = hero_bundle
            preview_src = preview_src.replace("return images\n", add_line + "\nreturn images\n")
            (folder / "src/client/StudioHeroPreview.luau").write_text(hero_module, encoding="utf-8")
            client_init = folder / "src/client/init.client.luau"
            ci_txt = client_init.read_text(encoding="utf-8")
            ci_txt += (
                "\ntask.spawn(function()\n"
                "\trequire(script:WaitForChild(\"StudioHeroPreview\")).Init(TopDownCamera)\n"
                "end)\n"
            )
            client_init.write_text(ci_txt, encoding="utf-8")
            print(f"Embedded Studio-QA-only 2D Hero preview ({HERO_UNIT})")
        else:
            print("Skipped StudioHeroPreview (local Duelyst hero candidate not found)")

        (folder / "src/client/StudioAtlasPreview.luau").write_text(preview_src, encoding="utf-8")

        # True 2.5D Pixel ARPG perspective (~49.8 deg pitch, real wall/pillar/parallax depth!)
        cfg_path = folder / "src/shared/Config/GameConfig.luau"
        cfg2 = cfg_path.read_text(encoding="utf-8")
        cfg2 = re.sub(r"CAMERA_HEIGHT\s*=\s*[\d.]+", "CAMERA_HEIGHT = 90", cfg2)
        cfg2 = re.sub(r"CAMERA_BACK_OFFSET\s*=\s*[\d.]+", "CAMERA_BACK_OFFSET = 76", cfg2)
        cfg2 = re.sub(r"CAMERA_FOV\s*=\s*[\d.]+", "CAMERA_FOV = 24", cfg2)
        cfg_path.write_text(cfg2, encoding="utf-8")

        if args.wave5:
            wave_path = folder / "src/server/WaveService.luau"
            code = wave_path.read_text(encoding="utf-8")
            assert code.count("currentWave = 1") == 3, f"Expected 3 currentWave=1, got {code.count('currentWave = 1')}"
            wave_path.write_text(code.replace("currentWave = 1", "currentWave = 5"), encoding="utf-8")

        if args.godmode:
            # Optional visual-only invulnerability guard (OFF by default so real damage/dodge tests run!)
            server_init = folder / "src/server/init.server.luau"
            guard = """assert(game:GetService("RunService"):IsStudio())
game.Players.PlayerAdded:Connect(function(player)
\tplayer.CharacterAdded:Connect(function(char)
\t\tlocal ff = Instance.new("ForceField")
\t\tff.Visible = false
\t\tff.Parent = char
\tend)
end)
"""
            server_init.write_text(guard + server_init.read_text(encoding="utf-8"), encoding="utf-8")

        rojo_exe = shutil.which("rojo") or str(Path.home() / ".rokit/bin/rojo.exe")
        subprocess.run(
            [rojo_exe, "build", str(folder / "default.project.json"), "-o", str(out)],
            check=True,
            cwd=str(folder),
        )
    print(f"OK {out} ({out.stat().st_size} B)")


if __name__ == "__main__":
    main()
