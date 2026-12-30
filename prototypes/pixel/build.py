"""Build an isolated Studio place. The tracked src/ tree is read-only."""
import json
import shutil
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
HERE = Path(__file__).resolve().parent
BUILD = ROOT / "build"


def replace_once(source, marker, replacement):
    if source.count(marker) != 1:
        raise ValueError(f"Pixel preview adapter needs review. Expected one {marker!r}")
    return source.replace(marker, replacement)


def english_preview(src):
    """Adapt player text from older pinned snapshots in the staging area only."""
    changes = {
        "Sát thương vũ khí cá nhân, tốc độ nạp đạn và tỉ lệ chí mạng cao nhất.":
            "Highest weapon damage, reload speed and critical hit chance.",
        "Tăng mạnh tốc độ bắn và tỉ lệ chí mạng trong thời gian ngắn.":
            "Briefly boosts fire rate and critical hit chance.",
        "Số lượng và sát thương Turret cao nhất, giảm hồi chiêu phòng thủ.":
            "Deploy the most turrets. Turrets deal more damage and defenses recharge faster.",
        "Triệu hồi hoặc ép xung toàn bộ Sentry Turret bắn nhanh hơn.":
            "Deploy or overclock all Sentry Turrets to fire faster.",
        "Chỉ số nền cân bằng; đạn trúng đánh dấu mục tiêu giúp Turret gây thêm 35% sát thương.":
            "Balanced stats. Hits mark targets for 35% more turret damage.",
        "Cả người chơi và Turret cùng tăng tốc bắn dồn vào mục tiêu bị đánh dấu.":
            "You and your turrets fire faster at marked targets.",
        "Tách tia đạn khi trúng mục tiêu (tia phụ không tự tách lại).":
            "Shots split on impact. Secondary shots cannot split again.",
        "Đạn trúng tách thành 2 tia phụ gây 45% sát thương.":
            "Hits split into 2 shots that deal 45% damage each.",
        "Đạn trúng tách thành 2 tia phụ gây 75% sát thương và xuyên 1 mục tiêu.":
            "Hits split into 2 shots that each deal 75% damage and pierce 1 target.",
        "Tạo vụ nổ lan khi kết liễu quái hoặc trúng chí mạng.":
            "Kills and critical hits trigger an explosion.",
        "Nổ bán kính 8 studs gây 60% sát thương đòn đánh.":
            "Blast deals 60% damage within 8 studs.",
        "Nổ bán kính 12 studs gây 95% sát thương và đẩy lùi nhẹ.":
            "Blast deals 95% damage within 12 studs and slightly pushes enemies back.",
        "Cơ hội bắn thêm một phát miễn phí ngay sau phát bắn gốc.":
            "Each shot has a chance to fire a free follow-up shot.",
        "25% cơ hội bắn thêm 1 phát echo (80% sát thương).":
            "25% chance to fire an echo shot for 80% damage.",
        "50% cơ hội bắn thêm 1 phát echo (100% sát thương).":
            "50% chance to fire an echo shot for 100% damage.",
        "Hồi phục máu dựa trên sát thương gây ra.": "Heal for a portion of damage dealt.",
        "Hút 4% sát thương gây ra thành máu.": "Heal for 4% of damage dealt.",
        "Hút 8% sát thương và chuyển phần dư thành khiên tạm tối đa 30.":
            "Heal for 8% of damage dealt. Excess healing grants up to 30 temporary shield points.",
        "Đừng đánh thức Bình Minh.": "Do not wake the dawn.",
        "Thấy chưa? Ánh sáng đang chảy máu.": "See? The light is bleeding.",
        "Ta đã cố giữ ngươi lại...": "I tried to stop you...",
        "BẬT": "ON", "TẮT": "OFF",
        "Giảm chớp": "Reduce Flashes", "Giảm rung": "Reduce Shake",
        "Kẻ Gác Ngưỡng Huyết Thực": "Guardian of the Eclipse",
        "❖ KẺ GÁC NGƯỠNG HUYẾT THỰC ❖": "GUARDIAN OF THE ECLIPSE",
        "  •  KẺ GÁC NGƯỠNG": " - PHASE 1",
        "— ...một vết nứt mảnh thoáng hiện trên vầng sáng... —": "A hairline crack appears in the light...",
        "❖ DAWN RECLAIMED ❖": "DAWN RECLAIMED",
        "☄ HUYẾT NGUYỆT • +15% Speed • +30% ◆": "CRIMSON FOG / +15% Speed / +30% Diamonds",
        "☄ CRIMSON FOG  •  +15% Speed  •  +30% ◆": "CRIMSON FOG / +15% Speed / +30% Diamonds",
        "[Z] KILL ◆": "[Z] LOOT", "◆ {price}": "{price} Diamonds",
        "◆ %d": "%d Diamonds", "◆  %d": "%d Diamonds", "◆ 0": "0 Diamonds",
        "◆  0": "0 Diamonds", " ◆": " Diamonds",
        "🔥 ": "CRIT ", "▲": "^", "☀ ": "", "☠ ": "",
        "•": "/", "—": "-", "“": "", "”": "",
    }
    for path in ("client/BossHUD", "client/CombatHUD", "client/CombatVFX",
                 "client/WorldIndicatorVFX", "server/BeaconService",
                 "shared/Config/Classes", "shared/Config/Fatebounds"):
        file = src / (path + ".luau")
        if not file.exists():
            continue
        lines = file.read_text(encoding="utf8").splitlines(keepends=True)
        for i, line in enumerate(lines):
            if line.isascii() or line.lstrip().startswith("--"):
                continue
            for old, new in changes.items():
                line = line.replace(old, new)
            lines[i] = line
        file.write_text("".join(lines), encoding="utf8")


def install_view(stage):
    english_preview(stage / "src")
    client = stage / "src/client"
    for module in HERE.glob("*.luau"):
        shutil.copyfile(module, client / module.name)
    # Use the real input/dash code. Only change the camera in the temporary copy.
    camera = client / "TopDownCamera.luau"
    source = camera.read_text(encoding="utf8")
    marker = "currentAimWorldPos = computeAimPoint(hrp)"
    source = replace_once(source, marker, """local pixel = localPlayer:GetAttribute("PixelView") == true
    activeCam.FieldOfView = if pixel then 9 else GameConfig.CAMERA_FOV
    """ + marker)
    marker = "activeCam.CFrame ="
    source = replace_once(source, marker, """if pixel then
        local focus = currentLookPos + shakeOffset * 0.25
        activeCam.CFrame = CFrame.lookAt(focus + Vector3.new(0, 244, 162), focus)
        activeCam.Focus = CFrame.new(focus)
        return
    end
    """ + marker)
    camera.write_text(source, encoding="utf8")
    init = client / "init.client.luau"
    with init.open("a", encoding="utf8") as f:
        f.write('\ntask.spawn(function() require(script.PixelView).start() end)\n')


def main():
    rojo = shutil.which("rojo") or Path.home() / ".rokit/bin/rojo.exe"
    BUILD.mkdir(exist_ok=True)
    target = BUILD / "VoxelDawn-Pixel-v2.rbxlx"
    with tempfile.TemporaryDirectory(dir=BUILD) as tmp:
        stage = Path(tmp)
        project = json.loads((ROOT / "default.project.json").read_text(encoding="utf8"))
        project["name"] = "VoxelDawnPixel"
        (stage / "default.project.json").write_text(json.dumps(project), encoding="utf8")
        shutil.copytree(ROOT / "src", stage / "src")
        install_view(stage)
        subprocess.run([str(rojo), "build", str(stage / "default.project.json"),
                        "-o", str(target)], cwd=ROOT, check=True)
    print(target)


if __name__ == "__main__":
    main()
