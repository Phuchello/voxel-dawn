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
    parser.add_argument("--benchmark", action="store_true", help="Spawn 40 active enemies (24 Pilgrim + 15 Wolf + 1 Boss) and measure 20s FPS/P50/P95/SimStepMs")
    parser.add_argument("--verify-p0", action="store_true", help="Run automated mortal Studio self-test for BossIntro invulnerability and P0-2 wave-end orb cleanup")
    parser.add_argument("--hero-dir", type=Path, default=DEFAULT_HERO_DIR)
    parser.add_argument(
        "--out",
        type=Path,
        default=ROOT / "build/VD-2D-Overhaul-PR19.rbxlx",
    )
    args = parser.parse_args()
    out: Path = args.out.resolve()  # Rojo runs inside the temporary project.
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

        if args.benchmark:
            cfg_b = cfg_path.read_text(encoding="utf-8")
            cfg_b = re.sub(r"DEMO_MAX_ACTIVE_ENEMIES\s*=\s*\d+", "DEMO_MAX_ACTIVE_ENEMIES = 60", cfg_b)
            cfg_path.write_text(cfg_b, encoding="utf-8")

            wave_path = folder / "src/server/WaveService.luau"
            w_txt = wave_path.read_text(encoding="utf-8")
            w_txt = re.sub(r"INITIAL_INTERMISSION\s*=\s*\d+", "INITIAL_INTERMISSION = 1", w_txt)
            w_txt = w_txt.replace(
                "Walkers = 6,\n\t\tRunners = 4,\n\t\tSpawnInterval = 1.1,",
                "Walkers = 24,\n\t\tRunners = 15,\n\t\tSpawnInterval = 0.05,",
            )
            wave_path.write_text(w_txt, encoding="utf-8")

            bench_client = """--!nocheck
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local Workspace = game:GetService("Workspace")

local lp = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "StudioBenchmark40HUD"
gui.ResetOnSpawn = false
gui.Parent = lp:WaitForChild("PlayerGui")

local lbl = Instance.new("TextLabel")
lbl.Size = UDim2.fromOffset(560, 28)
lbl.Position = UDim2.fromOffset(14, 14)
lbl.BackgroundColor3 = Color3.fromRGB(14, 18, 30)
lbl.BackgroundTransparency = 0.15
lbl.TextColor3 = Color3.fromRGB(255, 224, 138)
lbl.Font = Enum.Font.Code
lbl.TextSize = 13
lbl.TextXAlignment = Enum.TextXAlignment.Left
lbl.Text = " BENCHMARK40 | Waiting for 40 active enemies..."
lbl.Parent = gui

local function countSprites()
\tlocal enemies = Workspace:FindFirstChild("VoxelDawnEnemies")
\tlocal ghosts = Workspace:FindFirstChild("VoxelDawnPixelGhosts")
\tlocal alive = enemies and #enemies:GetChildren() or 0
\tlocal halos, walkers, runners, bosses = 0, 0, 0, 0
\tif enemies then
\t\tfor _, m in ipairs(enemies:GetChildren()) do
\t\t\tlocal k = m:GetAttribute("EnemyKind")
\t\t\tif k == "Walker" then walkers += 1
\t\t\telseif k == "Runner" then runners += 1
\t\t\telseif k == "CrimsonWarden" then bosses += 1 end
\t\tend
\tend
\tif ghosts then
\t\tfor _, ch in ipairs(ghosts:GetChildren()) do
\t\t\tlocal bb = ch:FindFirstChild("PixelSpriteBB")
\t\t\tif bb and bb:FindFirstChild("PilgrimHaloImg") then halos += 1 end
\t\tend
\tend
\tlocal simMs = enemies and (enemies:GetAttribute("SimStepMs") or 0) or 0
\treturn alive, walkers, runners, bosses, halos, simMs
end

local waitStart = os.clock()
local alive, walkers, runners, bosses, halos, simMs = 0, 0, 0, 0, 0, 0
repeat
\ttask.wait(0.25)
\talive, walkers, runners, bosses, halos, simMs = countSprites()
\tlbl.Text = string.format(" BENCHMARK40 | Spawning %d/40 (P=%d W=%d B=%d) | Halos=%d", alive, walkers, runners, bosses, halos)
until alive >= 40 or (os.clock() - waitStart) > 15

task.wait(1.0)
alive, walkers, runners, bosses, halos, simMs = countSprites()
print(string.format("[VoxelDawn][Benchmark40] START Alive=%d (Pilgrim=%d Wolf=%d Boss=%d) PilgrimHalos=%d SimStepMs=%.3f", alive, walkers, runners, bosses, halos, simMs))

local samples = {}
local elapsed = 0
local printedHalf = false
while elapsed < 20.0 do
\tlocal dt = RunService.RenderStepped:Wait()
\telapsed += dt
\ttable.insert(samples, dt * 1000)
\tif not printedHalf and elapsed >= 10.0 then
\t\tprintedHalf = true
\t\tlocal a2, w2, r2, b2, h2, s2 = countSprites()
\t\tprint(string.format("[VoxelDawn][Benchmark40] MID 10s Alive=%d (P=%d W=%d B=%d) Halos=%d SimStepMs=%.3f Frames=%d", a2, w2, r2, b2, h2, s2, #samples))
\tend
\tif #samples % 15 == 0 then
\t\tlbl.Text = string.format(" BENCHMARK40 | Sampling %.1f/20.0s | Alive=%d Halos=%d | Sim=%.2fms", elapsed, alive, halos, simMs)
\tend
end

table.sort(samples)
local p50 = samples[math.max(1, math.ceil(#samples * 0.50))]
local p95 = samples[math.max(1, math.ceil(#samples * 0.95))]
local maxMs = samples[#samples]
local avgFps = #samples / math.max(0.001, elapsed)
local memMb = Stats:GetTotalMemoryUsageMb()
local aEnd, wEnd, rEnd, bEnd, hEnd, sEnd = countSprites()
local summary = string.format(
\t"[VoxelDawn][Benchmark40] DONE Alive=%d (P=%d W=%d B=%d) Halos=%d | AvgFPS=%.1f | P50=%.1fms | P95=%.1fms | Max=%.1fms | SimStepMs=%.3f | Mem=%.0fMB",
\taEnd, wEnd, rEnd, bEnd, hEnd, avgFps, p50, p95, maxMs, sEnd, memMb
)
print(summary)
lbl.Text = string.format(" 40 MOBS | %.1f FPS | p50 %.1f / p95 %.1f ms | Sim %.2fms | %.0f MB", avgFps, p50, p95, sEnd, memMb)
"""
            (folder / "src/client/StudioBenchmark40.client.luau").write_text(bench_client, encoding="utf-8")

        if args.verify_p0:
            wave_path = folder / "src/server/WaveService.luau"
            w_txt = wave_path.read_text(encoding="utf-8")
            w_txt = re.sub(r"INITIAL_INTERMISSION\s*=\s*\d+", "INITIAL_INTERMISSION = 1", w_txt)
            w_txt = w_txt.replace(
                "Walkers = 6,\n\t\tRunners = 4,\n\t\tSpawnInterval = 1.1,",
                "Walkers = 4,\n\t\tRunners = 2,\n\t\tSpawnInterval = 0.1,",
            )
            wave_path.write_text(w_txt, encoding="utf-8")

            verify_client = """--!nocheck
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))

local orbsSeen = 0
local clearedAllSeen = false
local victorySeen = false
local wolfTelegraphsSeen = 0
local wolfMaxOvershoot = 0
local wolfMaxProj = 0

local function trackWolfPounce(payload)
\tlocal origin = payload.Origin
\tlocal dir = payload.Direction
\tlocal maxReach = (payload.Length or 11.02)
\tlocal dur = (payload.Duration or 0.36) + 0.30
\tlocal targetName = "Zombie_Runner_" .. tostring(payload.EnemyId or "")
\tif typeof(origin) ~= "Vector3" or typeof(dir) ~= "Vector3" then return end
\tlocal flatDir = Vector3.new(dir.X, 0, dir.Z)
\tif flatDir.Magnitude < 0.01 then return end
\tflatDir = flatDir.Unit
\twolfTelegraphsSeen += 1
\ttask.spawn(function()
\t\tlocal tEnd = os.clock() + dur
\t\twhile os.clock() < tEnd do
\t\t\tlocal enemies = Workspace:FindFirstChild("VoxelDawnEnemies")
\t\t\tlocal m = enemies and enemies:FindFirstChild(targetName)
\t\t\tlocal root = m and m.PrimaryPart
\t\t\tif root then
\t\t\t\tlocal rel = root.Position - origin
\t\t\t\tlocal proj = rel.X * flatDir.X + rel.Z * flatDir.Z
\t\t\t\tif proj > wolfMaxProj then
\t\t\t\t\twolfMaxProj = proj
\t\t\t\tend
\t\t\t\tlocal over = proj - (maxReach - 1.9)
\t\t\t\tif over > wolfMaxOvershoot then
\t\t\t\t\twolfMaxOvershoot = over
\t\t\t\tend
\t\t\tend
\t\t\ttask.wait(0.03)
\t\tend
\tend)
end

Remotes.GetEvent("MobAbilityEffect").OnClientEvent:Connect(function(payload)
\tif typeof(payload) ~= "table" then return end
\tif payload.Type == "OrbSpawn" then
\t\torbsSeen += 1
\telseif payload.Type == "ClearAll" then
\t\tclearedAllSeen = true
\telseif payload.Type == "WolfPounceTelegraph" then
\t\ttrackWolfPounce(payload)
\tend
end)

Remotes.GetEvent("WaveStateChanged").OnClientEvent:Connect(function(ws)
\tif typeof(ws) == "table" and ws.Phase == "Victory" and not victorySeen then
\t\tvictorySeen = true
\t\ttask.delay(0.25, function()
\t\t\tlocal ghosts = Workspace:FindFirstChild("VoxelDawnPixelGhosts")
\t\t\tlocal activeOrbs = 0
\t\t\tif ghosts then
\t\t\t\tfor _, c in ipairs(ghosts:GetChildren()) do
\t\t\t\t\tif c.Name:match("^EclipseOrb_") then activeOrbs += 1 end
\t\t\t\tend
\t\t\tend
\t\t\tprint(string.format("[VoxelDawn][VerifyP0][Client] orbsSeen=%d clearedAllSeen=%s activeOrbsAfterClear=%d wolfTelegraphs=%d wolfMaxProj=%.3f wolfMaxOvershoot=%.4f", orbsSeen, tostring(clearedAllSeen), activeOrbs, wolfTelegraphsSeen, wolfMaxProj, wolfMaxOvershoot))
\t\t\tRemotes.GetEvent("StudioVerifyP0Ack"):FireServer({
\t\t\t\torbsSeen = orbsSeen,
\t\t\t\tclearedAllSeen = clearedAllSeen,
\t\t\t\tactiveOrbsAfterClear = activeOrbs,
\t\t\t\twolfTelegraphsSeen = wolfTelegraphsSeen,
\t\t\t\twolfMaxProj = wolfMaxProj,
\t\t\t\twolfMaxOvershoot = wolfMaxOvershoot,
\t\t\t})
\t\tend)
\tend
end)
"""
            (folder / "src/client/StudioVerifyP0Client.client.luau").write_text(verify_client, encoding="utf-8")

            verify_server = """
task.spawn(function()
\tlocal Players = game:GetService("Players")
\tlocal Workspace = game:GetService("Workspace")
\tlocal ackEvent = Remotes.GetEvent("StudioVerifyP0Ack")
\tlocal clientAck = nil
\tackEvent.OnServerEvent:Connect(function(_plr, data)
\t\tif typeof(data) == "table" then clientAck = data end
\tend)

\tlocal p = Players:GetPlayers()[1] or Players.PlayerAdded:Wait()
\tlocal char = p.Character or p.CharacterAdded:Wait()
\tlocal hum = char:WaitForChild("Humanoid", 10)
\tlocal noFF = (char:FindFirstChildOfClass("ForceField") == nil)

\tlocal t0 = os.clock()
\twhile not BossService.IsIntroActive() and (os.clock() - t0) < 12 do
\t\ttask.wait(0.05)
\tend
\tlocal enemies = Workspace:WaitForChild("VoxelDawnEnemies", 10)
\tlocal bossModel = nil
\tlocal bossCount = 0
\tif enemies then
\t\tfor _, m in ipairs(enemies:GetChildren()) do
\t\t\tif m:GetAttribute("EnemyKind") == "CrimsonWarden" then
\t\t\t\tbossCount += 1
\t\t\t\tbossModel = m
\t\t\tend
\t\tend
\tend
\tlocal singleBossPass = (bossCount == 1)
\tlocal hpBefore = bossModel and (bossModel:GetAttribute("HP") or -1) or -1
\tif bossModel then
\t\tDummyTargetService.ApplyDamage(bossModel, 500)
\tend
\tlocal hpAfter = bossModel and (bossModel:GetAttribute("HP") or -1) or -1
\tlocal introPass = (bossModel ~= nil and hpBefore > 0 and hpAfter == hpBefore)

\twhile BossService.IsIntroActive() and (os.clock() - t0) < 15 do
\t\ttask.wait(0.05)
\tend
\t-- Wait so all 7 enemies spawn and Pilgrims fire orbs; keep player alive at full HP (no ForceField!)
\tlocal tPost = os.clock()
\twhile (os.clock() - tPost) < 4.2 do
\t\tif hum and hum.Health > 0 and hum.Health < 40 then hum.Health = hum.MaxHealth end
\t\ttask.wait(0.1)
\tend
\tif hum then hum.Health = hum.MaxHealth end
\tlocal aliveBefore = enemies and #enemies:GetChildren() or 0
\tif enemies then
\t\tfor _, m in ipairs(enemies:GetChildren()) do
\t\t\tDummyTargetService.ApplyDamage(m, 99999)
\t\tend
\tend
\tlocal tVic = os.clock()
\twhile WaveService.GetPhase() ~= "Victory" and (os.clock() - tVic) < 4 do
\t\ttask.wait(0.05)
\tend
\tlocal phaseAtClear = WaveService.GetPhase()
\tlocal serverProjAfter = DummyTargetService.GetActiveProjectileCount()
\tlocal hpAtVictory = hum and hum.Health or -1
\ttask.wait(1.6)
\tlocal hpAfter1600 = hum and hum.Health or -1
\tlocal tAck = os.clock()
\twhile clientAck == nil and (os.clock() - tAck) < 1.5 do
\t\ttask.wait(0.05)
\tend
\tlocal serverClearPass = (phaseAtClear == "Victory" and serverProjAfter == 0 and hpAfter1600 >= hpAtVictory)
\tlocal clientClearPass = (clientAck ~= nil and (clientAck.orbsSeen or 0) > 0 and clientAck.clearedAllSeen == true and (clientAck.activeOrbsAfterClear or -1) == 0)
\tlocal wolfOvershootPass = (clientAck ~= nil and (clientAck.wolfTelegraphsSeen or 0) > 0 and (clientAck.wolfMaxOvershoot or 999) <= 0.01)

\tprint(string.format("[VoxelDawn][VerifyP0] SingleBoss=%s (bossCount=%d)", singleBossPass and "PASS" or "FAIL", bossCount))
\tprint(string.format("[VoxelDawn][VerifyP0] BossIntroInvulnerable=%s (hpBefore=%d hpAfter=%d)", introPass and "PASS" or "FAIL", hpBefore, hpAfter))
\tprint(string.format("[VoxelDawn][VerifyP0] NoForceField=%s", noFF and "PASS" or "FAIL"))
\tprint(string.format("[VoxelDawn][VerifyP0] ServerClearProjectiles=%s (aliveBefore=%d phase=%s serverProj=%d hpAtVictory=%.1f hpAfter1600ms=%.1f)", serverClearPass and "PASS" or "FAIL", aliveBefore, phaseAtClear, serverProjAfter, hpAtVictory, hpAfter1600))
\tprint(string.format("[VoxelDawn][VerifyP0] ClientClearProjectiles=%s (ack=%s orbsSeen=%d clearedAll=%s activeOrbs=%d)", clientClearPass and "PASS" or "FAIL", tostring(clientAck ~= nil), clientAck and clientAck.orbsSeen or -1, tostring(clientAck and clientAck.clearedAllSeen), clientAck and clientAck.activeOrbsAfterClear or -1))
\tprint(string.format("[VoxelDawn][VerifyP0] WolfOvershoot=%s (telegraphs=%d maxProj=%.3f maxOvershoot=%.4f)", wolfOvershootPass and "PASS" or "FAIL", clientAck and clientAck.wolfTelegraphsSeen or 0, clientAck and clientAck.wolfMaxProj or -1, clientAck and clientAck.wolfMaxOvershoot or -1))
\tprint(string.format("[VoxelDawn][VerifyP0] SUMMARY=%s", (singleBossPass and introPass and noFF and serverClearPass and clientClearPass and wolfOvershootPass) and "ALL_PASS" or "FAILED"))
end)
"""
            server_init = folder / "src/server/init.server.luau"
            server_init.write_text(server_init.read_text(encoding="utf-8") + verify_server, encoding="utf-8")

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
