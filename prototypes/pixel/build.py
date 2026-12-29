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
        subprocess.run([str(rojo), "build", str(stage / "default.project.json"),
                        "-o", str(target)], cwd=ROOT, check=True)
    print(target)


if __name__ == "__main__":
    main()
