"""Pure-Python retro-arcade WAV SFX synthesizer for Voxel Dawn (44.1 kHz 16-bit mono)."""

from __future__ import annotations

import math
import random
import struct
import wave
from pathlib import Path

SAMPLE_RATE = 44100


def _clamp16(sample: float) -> int:
    s = max(-1.0, min(1.0, sample))
    return int(s * 32767.0)


def _write_wav(path: Path, samples: list[float]) -> float:
    path.parent.mkdir(parents=True, exist_ok=True)
    frames = bytearray()
    for s in samples:
        frames.extend(struct.pack("<h", _clamp16(s)))
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SAMPLE_RATE)
        wf.writeframes(bytes(frames))
    return len(samples) / SAMPLE_RATE


def _sine(phase: float) -> float:
    return math.sin(2.0 * math.pi * phase)


def _square(phase: float) -> float:
    return 1.0 if (phase % 1.0) < 0.5 else -1.0


def _tri(phase: float) -> float:
    p = phase % 1.0
    return 4.0 * p - 1.0 if p < 0.5 else 3.0 - 4.0 * p


def make_rifle() -> list[float]:
    rng = random.Random(101)
    n = int(SAMPLE_RATE * 0.14)
    out: list[float] = []
    phase = 0.0
    lp = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        freq = 320.0 * math.exp(-t * 28.0) + 90.0
        phase += freq / SAMPLE_RATE
        noise = rng.uniform(-1.0, 1.0)
        lp = lp * 0.55 + noise * 0.45
        env = math.exp(-t * 26.0)
        out.append((lp * 0.65 + _square(phase) * 0.25 + _sine(phase) * 0.25) * env * 0.85)
    return out


def make_shotgun() -> list[float]:
    rng = random.Random(202)
    n = int(SAMPLE_RATE * 0.28)
    out: list[float] = []
    phase = 0.0
    lp = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        freq = 190.0 * math.exp(-t * 16.0) + 48.0
        phase += freq / SAMPLE_RATE
        noise = rng.uniform(-1.0, 1.0)
        lp = lp * 0.68 + noise * 0.32
        env = math.exp(-t * 11.5)
        punch = _sine(phase) * math.exp(-t * 18.0) * 0.55
        out.append((lp * 0.72 + punch) * env * 0.95)
    return out


def make_reload() -> list[float]:
    rng = random.Random(303)
    n = int(SAMPLE_RATE * 0.26)
    out = [0.0] * n
    # Double metallic click (mag out + mag lock)
    for offset_s, f0 in ((0.0, 620.0), (0.14, 980.0)):
        start = int(offset_s * SAMPLE_RATE)
        length = int(0.06 * SAMPLE_RATE)
        phase = 0.0
        for j in range(length):
            idx = start + j
            if idx >= n:
                break
            t = j / SAMPLE_RATE
            phase += f0 / SAMPLE_RATE
            env = math.exp(-t * 65.0)
            click = (_square(phase) * 0.35 + rng.uniform(-1.0, 1.0) * 0.45) * env
            out[idx] += click * 0.7
    return out


def make_hit() -> list[float]:
    n = int(SAMPLE_RATE * 0.07)
    out: list[float] = []
    phase = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        phase += (900.0 + 400.0 * math.exp(-t * 50.0)) / SAMPLE_RATE
        env = math.exp(-t * 52.0)
        out.append((_tri(phase) * 0.6 + _sine(phase * 1.5) * 0.3) * env * 0.7)
    return out


def make_crit() -> list[float]:
    n = int(SAMPLE_RATE * 0.16)
    out: list[float] = []
    p1 = p2 = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        p1 += 1046.5 / SAMPLE_RATE
        p2 += 1568.0 / SAMPLE_RATE
        env = math.exp(-t * 20.0)
        out.append((_tri(p1) * 0.5 + _sine(p2) * 0.5) * env * 0.8)
    return out


def make_dash() -> list[float]:
    rng = random.Random(404)
    n = int(SAMPLE_RATE * 0.19)
    out: list[float] = []
    lp = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        norm = i / n
        alpha = 0.1 + 0.55 * math.sin(norm * math.pi)
        lp = lp * (1.0 - alpha) + rng.uniform(-1.0, 1.0) * alpha
        env = math.sin(norm * math.pi) ** 1.1
        out.append(lp * env * 0.85)
    return out


def make_zombie_death() -> list[float]:
    rng = random.Random(505)
    n = int(SAMPLE_RATE * 0.24)
    out: list[float] = []
    phase = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        freq = 280.0 * math.exp(-t * 9.0) + 60.0
        phase += freq / SAMPLE_RATE
        env = math.exp(-t * 10.5)
        out.append((_square(phase) * 0.25 + rng.uniform(-1.0, 1.0) * 0.45 + _sine(phase) * 0.3) * env * 0.72)
    return out


def make_beacon_on() -> list[float]:
    notes = [523.25, 659.25, 783.99, 1046.50]  # Warm C-major ascending chime
    n = int(SAMPLE_RATE * 0.65)
    out = [0.0] * n
    for idx_n, freq in enumerate(notes):
        start = int(idx_n * 0.09 * SAMPLE_RATE)
        phase = 0.0
        for j in range(n - start):
            t = j / SAMPLE_RATE
            phase += freq / SAMPLE_RATE
            env = math.exp(-t * 4.5) * min(1.0, t / 0.01)
            out[start + j] += (_sine(phase) * 0.45 + _tri(phase * 2.0) * 0.12) * env
    return [s * 0.65 for s in out]


def make_boss_slam() -> list[float]:
    rng = random.Random(606)
    n = int(SAMPLE_RATE * 0.55)
    out: list[float] = []
    phase = 0.0
    lp = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        freq = 120.0 * math.exp(-t * 8.0) + 34.0
        phase += freq / SAMPLE_RATE
        lp = lp * 0.85 + rng.uniform(-1.0, 1.0) * 0.15
        env = math.exp(-t * 5.2)
        out.append((_sine(phase) * 0.75 + lp * 0.55) * env * 0.92)
    return out


def make_boss_defeat() -> list[float]:
    rng = random.Random(707)
    n = int(SAMPLE_RATE * 0.95)
    out = [0.0] * n
    p_sub = 0.0
    p_chord1 = p_chord2 = p_chord3 = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        p_sub += (140.0 * math.exp(-t * 4.0) + 40.0) / SAMPLE_RATE
        boom = (_sine(p_sub) * 0.5 + rng.uniform(-1.0, 1.0) * 0.25) * math.exp(-t * 3.8)
        # Rising Dawn triad
        ch = 0.0
        if t > 0.12:
            tc = t - 0.12
            p_chord1 += 392.0 / SAMPLE_RATE
            p_chord2 += 493.88 / SAMPLE_RATE
            p_chord3 += 587.33 / SAMPLE_RATE
            env_c = math.exp(-tc * 2.4) * min(1.0, tc / 0.08)
            ch = (_sine(p_chord1) + _sine(p_chord2) + _sine(p_chord3)) * 0.22 * env_c
        out[i] = (boom + ch) * 0.85
    return out


PACKAGE_A_SFX = {
    "sfx_zombie_death": make_zombie_death,
    "sfx_beacon_on": make_beacon_on,
    "sfx_boss_slam": make_boss_slam,
    "sfx_boss_defeat": make_boss_defeat,
}

PACKAGE_B_SFX = {
    "sfx_rifle": make_rifle,
    "sfx_shotgun": make_shotgun,
    "sfx_reload": make_reload,
    "sfx_hit": make_hit,
    "sfx_crit": make_crit,
    "sfx_dash": make_dash,
}

SFX_BUILDERS = {**PACKAGE_A_SFX, **PACKAGE_B_SFX}


def generate_all_sfx(root_dir: Path, include_all: bool = False) -> list[tuple[str, float, int]]:
    audio_dir = root_dir / "assets" / "audio"
    selected = SFX_BUILDERS if include_all else PACKAGE_A_SFX
    results: list[tuple[str, float, int]] = []
    for name, builder in selected.items():
        path = audio_dir / f"{name}.wav"
        dur = _write_wav(path, builder())
        results.append((path.name, dur, path.stat().st_size))
    return results


if __name__ == "__main__":
    import sys

    base = Path(__file__).resolve().parent.parent
    include_all = "--all" in sys.argv[1:]
    for fname, dur, size in generate_all_sfx(base, include_all=include_all):
        print(f"{fname:24s} | {dur:.2f}s | {size:6d} bytes")
