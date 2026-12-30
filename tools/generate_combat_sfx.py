#!/usr/bin/env python3
"""Generate 7 punchy 44.1 kHz 16-bit mono PCM combat & ritual SFX for Voxel Dawn (Package A).

Uses only Python standard library (wave, math, struct, random) so results are 100% deterministic
and reproducible with zero external dependencies.
"""

from __future__ import annotations

import math
import random
import struct
import wave
from pathlib import Path

SR = 44100


def write_wav(path: Path, samples: list[float]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    peak = max((abs(s) for s in samples), default=1.0)
    norm = 0.88 / max(peak, 1e-6)
    pcm = bytearray()
    for s in samples:
        v = max(-1.0, min(1.0, s * norm))
        pcm.extend(struct.pack("<h", int(v * 32767)))
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm)


def sfx_boss_drum_intro() -> list[float]:
    dur = 1.25
    n = int(SR * dur)
    rng = random.Random(101)
    out: list[float] = []
    phase1 = 0.0
    phase2 = 0.0
    for i in range(n):
        t = i / SR
        freq = 92.0 * math.exp(-t * 2.2) + 38.0
        phase1 += 2 * math.pi * freq / SR
        phase2 += 2 * math.pi * (freq * 1.498) / SR  # eerie bronze fifth
        env = math.exp(-t * 2.1) * min(1.0, t / 0.012)
        noise = (rng.random() * 2 - 1) * math.exp(-t * 14.0) * 0.25
        body = math.sin(phase1) * 0.85 + math.sin(phase2) * 0.32
        out.append((body + noise) * env)
    return out


def sfx_boss_pillar_slam() -> list[float]:
    dur = 0.78
    n = int(SR * dur)
    rng = random.Random(202)
    out: list[float] = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        freq = 160.0 * math.exp(-t * 5.2) + 34.0
        phase += 2 * math.pi * freq / SR
        boom = math.sin(phase) * math.exp(-t * 3.6)
        crack = (rng.random() * 2 - 1) * math.exp(-t * 10.5) * 0.65
        whoosh = (rng.random() * 2 - 1) * math.sin(min(1.0, t / 0.14) * math.pi) * 0.28
        out.append((boom * 0.85 + crack + whoosh) * min(1.0, t / 0.006))
    return out


def sfx_boss_scythe_charge() -> list[float]:
    dur = 0.45
    n = int(SR * dur)
    rng = random.Random(303)
    out: list[float] = []
    phase = 0.0
    lp = 0.0
    for i in range(n):
        t = i / SR
        u = t / dur
        freq = 360.0 + 780.0 * math.sin(u * math.pi)
        phase += 2 * math.pi * freq / SR
        whistle = math.sin(phase) * 0.32
        raw = rng.random() * 2 - 1
        lp = lp * 0.72 + raw * 0.28
        env = math.sin(u * math.pi) ** 0.75
        out.append((whistle + lp * 0.75) * env)
    return out


def sfx_boss_rain_burst() -> list[float]:
    dur = 0.34
    n = int(SR * dur)
    rng = random.Random(404)
    out: list[float] = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        freq = 280.0 * math.exp(-t * 9.0) + 60.0
        phase += 2 * math.pi * freq / SR
        env = math.exp(-t * 9.5) * min(1.0, t / 0.004)
        pop = math.sin(phase) * 0.75 + (rng.random() * 2 - 1) * 0.55
        out.append(pop * env)
    return out


def sfx_boss_phase2_crack() -> list[float]:
    dur = 0.92
    n = int(SR * dur)
    rng = random.Random(505)
    out: list[float] = []
    p1 = p2 = p3 = 0.0
    for i in range(n):
        t = i / SR
        # Metallic armor crack -> rising golden-crimson fifth chord
        crack = (rng.random() * 2 - 1) * math.exp(-t * 16.0) * 0.85
        f_base = 110.0 + 110.0 * min(1.0, t / 0.55)
        p1 += 2 * math.pi * f_base / SR
        p2 += 2 * math.pi * (f_base * 1.5) / SR
        p3 += 2 * math.pi * (f_base * 2.0) / SR
        chord_env = min(1.0, t / 0.08) * math.exp(-max(0.0, t - 0.15) * 2.4)
        chord = (math.sin(p1) * 0.5 + math.sin(p2) * 0.3 + math.sin(p3) * 0.22) * chord_env
        out.append(crack + chord)
    return out


def sfx_dawn_reclaimed() -> list[float]:
    dur = 1.45
    n = int(SR * dur)
    notes = [293.66, 369.99, 440.00, 587.33, 739.99]  # D major sunrise arpeggio
    out = [0.0] * n
    for idx, freq in enumerate(notes):
        start_i = int(idx * 0.11 * SR)
        for i in range(start_i, n):
            lt = (i - start_i) / SR
            env = min(1.0, lt / 0.015) * math.exp(-lt * 2.4)
            tone = math.sin(2 * math.pi * freq * lt) * 0.65 + math.sin(2 * math.pi * freq * 2 * lt) * 0.22
            out[i] += tone * env * 0.45
    return out


def sfx_hit_confirm() -> list[float]:
    dur = 0.085
    n = int(SR * dur)
    out: list[float] = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        freq = 920.0 * math.exp(-t * 20.0) + 260.0
        phase += 2 * math.pi * freq / SR
        env = math.exp(-t * 36.0) * min(1.0, t / 0.002)
        out.append(math.sin(phase) * env)
    return out


def main() -> None:
    audio_dir = Path("assets/audio")
    jobs = {
        "sfx_boss_drum_intro.wav": sfx_boss_drum_intro,
        "sfx_boss_pillar_slam.wav": sfx_boss_pillar_slam,
        "sfx_boss_scythe_charge.wav": sfx_boss_scythe_charge,
        "sfx_boss_rain_burst.wav": sfx_boss_rain_burst,
        "sfx_boss_phase2_crack.wav": sfx_boss_phase2_crack,
        "sfx_dawn_reclaimed.wav": sfx_dawn_reclaimed,
        "sfx_hit_confirm.wav": sfx_hit_confirm,
    }
    for fname, fn in jobs.items():
        samples = fn()
        write_wav(audio_dir / fname, samples)
        print(f"Generated {audio_dir / fname} ({len(samples) / SR:.2f}s)")


if __name__ == "__main__":
    main()
