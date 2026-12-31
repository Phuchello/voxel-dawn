#!/usr/bin/env python3
"""Standalone verifier and repacker for the 3 repo-tracked video animation strips.

Reads ONLY from committed repository files under assets/sprites/package_a/:
  - atlas_manifest.json
  - video_strips/14_warden_idle_video_10f_128.png   -> mob_boss_crimson_warden.idle (10f, 128x128)
  - video_strips/15_warden_walk_video_8f_128.png    -> mob_boss_crimson_warden.run  (8f,  128x128)
  - video_strips/23_wolf_run_video_8f_96x64.png     -> mob_runner.run               (8f,  96x64)

No raw Nano Banana cache, no build/VD-Combat-01 directory, and no hardcoded user paths required.

Usage:
  python tools/repack_video_clips.py --verify
  python tools/repack_video_clips.py --repack
  python tools/repack_video_clips.py --root /path/to/clean/checkout --verify
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path
from typing import Any

import numpy as np
from PIL import Image

VIDEO_CLIPS: tuple[dict[str, Any], ...] = (
    {
        "entity": "mob_boss_crimson_warden",
        "clip": "idle",
        "label": "Warden idle",
        "strip": "14_warden_idle_video_10f_128.png",
        "frame_count": 10,
        "cell_size": (128, 128),
    },
    {
        "entity": "mob_boss_crimson_warden",
        "clip": "run",
        "label": "Warden run",
        "strip": "15_warden_walk_video_8f_128.png",
        "frame_count": 8,
        "cell_size": (128, 128),
    },
    {
        "entity": "mob_runner",
        "clip": "run",
        "label": "Wolf run",
        "strip": "23_wolf_run_video_8f_96x64.png",
        "frame_count": 8,
        "cell_size": (96, 64),
    },
)


def _check_gutter(arr: np.ndarray, ox: int, oy: int, fw: int, fh: int, ctx: str) -> None:
    h, w = arr.shape[:2]
    if ox < 1 or oy < 1 or ox + fw >= w or oy + fh >= h:
        raise ValueError(f"{ctx}: rect ({ox},{oy},{fw},{fh}) lacks 1px gutter in atlas ({w}x{h})")
    if np.any(arr[oy - 1, ox : ox + fw, 3] != 0):
        raise ValueError(f"{ctx}: top gutter bleed at y={oy - 1}")
    if np.any(arr[oy + fh, ox : ox + fw, 3] != 0):
        raise ValueError(f"{ctx}: bottom gutter bleed at y={oy + fh}")
    if np.any(arr[oy : oy + fh, ox - 1, 3] != 0):
        raise ValueError(f"{ctx}: left gutter bleed at x={ox - 1}")
    if np.any(arr[oy : oy + fh, ox + fw, 3] != 0):
        raise ValueError(f"{ctx}: right gutter bleed at x={ox + fw}")


def _load_clip_plan(root: Path) -> list[dict[str, Any]]:
    pkg_dir = root / "assets" / "sprites" / "package_a"
    manifest_path = pkg_dir / "atlas_manifest.json"
    strips_dir = pkg_dir / "video_strips"
    if not manifest_path.is_file():
        raise FileNotFoundError(f"Missing manifest: {manifest_path}")

    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    entities = manifest.get("entities", {})
    plan: list[dict[str, Any]] = []

    for spec in VIDEO_CLIPS:
        ent_name = spec["entity"]
        clip_name = spec["clip"]
        label = spec["label"]
        cw, ch = spec["cell_size"]
        expected_n = spec["frame_count"]

        ent_obj = entities.get(ent_name)
        if not ent_obj or clip_name not in ent_obj.get("clips", {}):
            raise KeyError(f"Missing manifest entry: entities.{ent_name}.clips.{clip_name}")
        clip_obj = ent_obj["clips"][clip_name]
        frames_meta = clip_obj.get("frames", [])
        if len(frames_meta) != expected_n:
            raise ValueError(
                f"{label}: manifest frame count {len(frames_meta)} != expected {expected_n}"
            )

        strip_path = strips_dir / spec["strip"]
        if not strip_path.is_file():
            raise FileNotFoundError(f"{label}: missing strip PNG {strip_path}")

        strip_im = Image.open(strip_path).convert("RGBA")
        expected_strip_size = (cw * expected_n, ch)
        if strip_im.size != expected_strip_size:
            raise ValueError(
                f"{label}: strip size {strip_im.size} != expected {expected_strip_size}"
            )

        atlas_name = clip_obj["atlas"]
        atlas_path = pkg_dir / atlas_name
        if not atlas_path.is_file():
            raise FileNotFoundError(f"{label}: missing atlas PNG {atlas_path}")

        rects: list[tuple[int, int, int, int]] = []
        for idx, fr in enumerate(frames_meta):
            ox, oy = fr["offset"]
            fw, fh = fr["size"]
            if (fw, fh) != (cw, ch):
                raise ValueError(
                    f"{label} F{idx + 1}: manifest size ({fw},{fh}) != expected ({cw},{ch})"
                )
            rects.append((int(ox), int(oy), int(fw), int(fh)))

        strip_arr = np.array(strip_im, dtype=np.uint8)
        plan.append(
            {
                "label": label,
                "entity": ent_name,
                "clip": clip_name,
                "strip_path": strip_path,
                "strip_arr": strip_arr,
                "atlas_name": atlas_name,
                "atlas_path": atlas_path,
                "cell_size": (cw, ch),
                "rects": rects,
                "fps": clip_obj["fps"],
            }
        )
    return plan


def verify_clips(plan: list[dict[str, Any]]) -> int:
    total_rects = 0
    matched_rects = 0
    mismatches: list[str] = []

    atlas_cache: dict[Path, np.ndarray] = {}
    for item in plan:
        ap = item["atlas_path"]
        if ap not in atlas_cache:
            atlas_cache[ap] = np.array(Image.open(ap).convert("RGBA"), dtype=np.uint8)
        atlas_arr = atlas_cache[ap]
        strip_arr = item["strip_arr"]
        cw, ch = item["cell_size"]
        clip_matched = 0
        clip_total = len(item["rects"])
        total_rects += clip_total

        for idx, (ox, oy, fw, fh) in enumerate(item["rects"]):
            ctx = f"{item['label']} F{idx + 1}"
            _check_gutter(atlas_arr, ox, oy, fw, fh, ctx)
            src = strip_arr[:, idx * cw : (idx + 1) * cw, :]
            dst = atlas_arr[oy : oy + fh, ox : ox + fw, :]
            if np.array_equal(src, dst):
                clip_matched += 1
                matched_rects += 1
            else:
                diff_px = int(np.any(src != dst, axis=-1).sum())
                mismatches.append(f"{ctx}: {diff_px} RGBA pixel(s) differ")

        print(
            f"[verify] {item['label']} ({item['atlas_name']} @ {item['fps']}fps): "
            f"{clip_matched}/{clip_total} RGBA exact match"
        )

    print(f"[verify] TOTAL: {matched_rects}/{total_rects} RGBA exact match")
    if mismatches:
        for line in mismatches:
            print(f"[FAIL] {line}", file=sys.stderr)
        return 1
    return 0


def repack_clips(plan: list[dict[str, Any]]) -> int:
    # Group operations by atlas so every other clip stays bit-for-bit untouched.
    by_atlas: dict[Path, list[dict[str, Any]]] = {}
    for item in plan:
        by_atlas.setdefault(item["atlas_path"], []).append(item)

    for atlas_path, items in by_atlas.items():
        orig = np.array(Image.open(atlas_path).convert("RGBA"), dtype=np.uint8)
        updated = orig.copy()
        target_mask = np.zeros(orig.shape[:2], dtype=bool)
        replaced = 0

        for item in items:
            strip_arr = item["strip_arr"]
            cw, _ = item["cell_size"]
            for idx, (ox, oy, fw, fh) in enumerate(item["rects"]):
                ctx = f"{item['label']} F{idx + 1}"
                _check_gutter(orig, ox, oy, fw, fh, ctx)
                src = strip_arr[:, idx * cw : (idx + 1) * cw, :]
                updated[oy : oy + fh, ox : ox + fw, :] = src
                target_mask[oy : oy + fh, ox : ox + fw] = True
                _check_gutter(updated, ox, oy, fw, fh, ctx)
                replaced += 1

        non_target_diff = int(np.any(orig != updated, axis=-1)[~target_mask].sum())
        if non_target_diff != 0:
            raise RuntimeError(
                f"{atlas_path.name}: unexpected {non_target_diff} diff px outside target rects"
            )

        Image.fromarray(updated, mode="RGBA").save(atlas_path)
        print(
            f"[repack] {atlas_path.name}: replaced {replaced} rect(s), "
            f"non_target_diff_px={non_target_diff}"
        )

    return verify_clips(plan)


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Verify or repack the 3 committed video strips without raw caches."
    )
    parser.add_argument(
        "--root",
        type=Path,
        default=Path(__file__).resolve().parents[1],
        help="Repository root directory (defaults to parent of tools/).",
    )
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument(
        "--verify",
        action="store_true",
        help="Verify all 26 manifest rects match the committed strips RGBA pixel-by-pixel (default).",
    )
    mode.add_argument(
        "--repack",
        action="store_true",
        help="Repack the 3 strips into the approved atlases without touching any other clips.",
    )
    args = parser.parse_args()

    try:
        plan = _load_clip_plan(args.root.resolve())
        if args.repack:
            return repack_clips(plan)
        return verify_clips(plan)
    except Exception as exc:
        print(f"[ERROR] {exc}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
