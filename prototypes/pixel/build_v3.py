"""Build the Studio-only integrated pixel view against the reviewed PR #17 tree."""
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import zipfile

from build import BUILD, ROOT, install_view

SPRITE_REV = "51de924a7ab547f527b3272a5c187e83f43a61f7"


def main(version="v3", customize=None):
    dest = BUILD / ("Pixel-" + version)
    dest.mkdir(parents=True, exist_ok=True)
    env = dict(os.environ)
    env["PATH"] += os.pathsep + str(Path.home() / ".rokit/bin")
    with tempfile.TemporaryDirectory(dir=BUILD) as tmp:
        stage = Path(tmp)
        archive = stage / "sprite.zip"
        subprocess.run([
            "git", "archive", "--format=zip", "-o", str(archive), SPRITE_REV,
            "src", "default.project.json", "assets/sprites/package_a",
            "tools/build_sprite_preview.py", "tools/studio_benchmark.luau",
        ], cwd=ROOT, check=True)
        with zipfile.ZipFile(archive) as files:
            files.extractall(stage)
        install_view(stage)
        if customize:
            customize(stage / "src")
        for mode, arg in (("Pixel", ""), ("Boss", "--wave5"), ("Stress", "--stress")):
            cmd = [sys.executable, "tools/build_sprite_preview.py"]
            subprocess.run(cmd + ([arg] if arg else []), cwd=stage, env=env, check=True)
            path = dest / f"VoxelDawn-2D-{mode}{'' if version == 'v3' else '-' + version}.rbxlx"
            shutil.copyfile(stage / "build" / f"VD-{mode}QA.rbxlx", path)
            print(path)


if __name__ == "__main__":
    main()
