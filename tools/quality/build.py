"""Build a disposable Studio-only stress place. Never edit the game checkout."""
from pathlib import Path
import shutil
import subprocess
import tempfile

root = Path(__file__).resolve().parents[2]
out = root / "build"
out.mkdir(exist_ok=True)
with tempfile.TemporaryDirectory(dir=out) as tmp:
    stage = Path(tmp)
    shutil.copytree(root / "src", stage / "src")
    shutil.copy(root / "default.project.json", stage)

    def patch(name, old, new):
        path = stage / "src" / name
        source = path.read_text(encoding="utf8")
        if source.count(old) != 1:
            raise ValueError(f"Update benchmark injection for {name}")
        path.write_text(source.replace(old, new), encoding="utf8")

    here = Path(__file__).resolve().parent
    patch("shared/Config/GameConfig.luau", "DEMO_MAX_ACTIVE_ENEMIES = 40", "DEMO_MAX_ACTIVE_ENEMIES = 100")
    patch("server/init.server.luau",
          "WaveService.Init(DummyTargetService, WeaponService, ArenaBootstrap, BossService, BeaconService)",
          (here / "server.luau").read_text(encoding="utf8"))
    patch("client/init.client.luau", 'Remotes.GetEvent("CombatClientReady"):FireServer()',
          (here / "client.luau").read_text(encoding="utf8"))
    subprocess.run(["rojo", "build", "-o", str(out / "VD-Quality-QA.rbxl")], cwd=stage, check=True)
