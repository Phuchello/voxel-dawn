"""Studio experiment. All patches apply to the temporary PR 17 checkout only."""
import shutil
from build import HERE, replace_once
from build_v3 import main


def customize(src):
    def patch(path, *changes):
        file = src / (path + ".luau")
        code = file.read_text(encoding="utf8")
        for old, new in changes:
            code = replace_once(code, old, new)
        file.write_text(code, encoding="utf8")

    shutil.copy(HERE / "v4/Duel.luau", src / "client")
    patch("client/PixelView", ("local unit = view.Y / 46",
          "local unit = view.Y / (2 * 292.88 * math.tan(math.rad(camera.FieldOfView / 2)))"))
    patch("client/TopDownCamera",
          ("activeCam.FieldOfView = if pixel then 9 else GameConfig.CAMERA_FOV",
           "if not pixel then activeCam.FieldOfView = GameConfig.CAMERA_FOV end"),
          ("local TopDownCamera = {}", "local Duel = require(script.Parent.Duel)\nlocal TopDownCamera = {}"),
          ("local focus = currentLookPos + shakeOffset * 0.25",
           "local focus = Duel.frame(currentLookPos, dt, activeCam) + shakeOffset * 0.25"))
    patch("client/PixelSpriteRenderer",
          ("local PixelAtlasData =", "local Duel = require(script.Parent.Duel)\nlocal PixelAtlasData ="),
          ("local entry: SpriteEntry = {", """if entityId == "mob_boss_crimson_warden" then
        Duel.track(model, root)
    end
    local entry: SpriteEntry = {"""),
          ("bb.AlwaysOnTop = false\n\tbb.LightInfluence = 0\n\tbb.ResetOnSpawn = false",
           'bb.AlwaysOnTop = entityId == "mob_boss_crimson_warden" or entityId == "dawn_beacon"\n\tbb.LightInfluence = 0\n\tbb.ResetOnSpawn = false'))
    patch("server/BeaconService",
          ("entry.InteractRing.Color = Color3.fromRGB(238, 244, 255)",
           "entry.InteractRing.Color = Color3.fromRGB(48, 162, 207)"),
          ("entry.InteractRing.Transparency = 0.55", "entry.InteractRing.Transparency = 0.84"))
    patch("shared/Config/PixelAtlasData",
          ("RecommendedDisplayScale = 1.53,", "RecommendedDisplayScale = 2.24,"),
          ("RecommendedDisplayScale = 0.84,", "RecommendedDisplayScale = 1.08,"),
          ("RecommendedDisplayScale = 1.31,", "RecommendedDisplayScale = 1.56,"))
    patch("client/BossHUD",
          ("container.Position = UDim2.new(0.5, 0, 0, 82)", "container.Position = UDim2.new(0.5, 0, 0, 10)"),
          ("hpFill.Parent = hpBg", """hpFill.Parent = hpBg
    local spectrum = Instance.new("UIGradient")
    spectrum.Color = ColorSequence.new(Color3.fromHex("FF68C1"), Color3.fromHex("FFFFBB"))
    spectrum.Parent = hpFill
    for i = 1, 9 do
        local notch = Instance.new("Frame")
        notch.Size = UDim2.new(0, if i == 5 then 4 else 2, 1, 0)
        notch.Position = UDim2.fromScale(i/10, 0)
        notch.BackgroundColor3 = Color3.fromHex("210E25")
        notch.BorderSizePixel = 0
        notch.Parent = hpBg
    end"""))
    patch("client/BossTelegraphVFX",
          ('event.OnClientEvent:Connect(function(payload: any)',
           'event.OnClientEvent:Connect(function(payload: any)\n\t\trequire(script.Parent.Duel).attack(payload)'))
    # Raise both layers above the decorative floor without changing XZ hit geometry.
    vfx = src / "client/BossTelegraphVFX.luau"
    code = vfx.read_text(encoding="utf8").replace(", 1.06,", ", 1.16,").replace(", 1.09,", ", 1.22,")
    vfx.write_text(code, encoding="utf8")
    patch("server/BossService",
          ("local RECOVERY_WINDOW_SECONDS = 0.8", """local RECOVERY_WINDOW_SECONDS = 1.25
local function recover(model: Model)
    model:SetAttribute("ExposedUntil", Workspace:GetServerTimeNow() + RECOVERY_WINDOW_SECONDS)
    task.wait(RECOVERY_WINDOW_SECONDS)
end"""),
          ("task.wait(RECOVERY_WINDOW_SECONDS)\nend\n\n-- Sweep", "recover(snap.Model)\nend\n\n-- Sweep"),
          ("task.wait(RECOVERY_WINDOW_SECONDS)\nend\n\nlocal function performBloodRain",
           "recover(snap.Model)\nend\n\nlocal function performBloodRain"),
          ("local lastAttackTime = os.clock()", "local lastAttackTime = os.clock() - 2.55\n\tlocal opening = true"),
          ("local pick = chooseNextAttack()", """local pick = if opening then 2 elseif dist > 12 and lastAttackIndex ~= 3 then 3 else chooseNextAttack()
                opening = false
                lastAttackIndex = pick"""))
    patch("server/DummyTargetService",
          ("local finalAmount = amount", """local finalAmount = amount
    if entry.Def.IsBoss and Workspace:GetServerTimeNow() < (entry.Model:GetAttribute("ExposedUntil") or 0) then
        finalAmount = math.floor(finalAmount * 1.5 + 0.5)
    end"""))


if __name__ == "__main__":
    main("v4.1", customize)
