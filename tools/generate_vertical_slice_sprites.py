"""Native integer pixel-art 23-frame Vertical Slice generator for Voxel Dawn (A-007).

Produces:
  - assets/sprites/vertical_slice/atlas_walker_vs.png   (512x128, 6x2 grid of 50x50 slots = 48x48 + 1px gutter)
  - assets/sprites/vertical_slice/atlas_boss_vs.png     (1024x512, 6x2 grid of 130x130 slots = 128x128 + 1px gutter)
  - assets/sprites/vertical_slice/impact_crimson_slam.png (128x128, 1 frame, transparent outer bg)
  - assets/sprites/vertical_slice/atlas_manifest.json
  - assets/sprites/vertical_slice/preview_vertical_slice_sheet.png (3x nearest-neighbor showcase + 1:1 scale check)

Strict hand-crafted pixel rules:
  - Zero anti-aliasing, zero blur, zero soft gradients.
  - Every color belongs strictly to the curated palette (plus transparent background).
  - Layered per-part 1px dark-ink (#12141E) outlines for clean silhouette separation.
"""

from __future__ import annotations

import json
import math
from pathlib import Path
from typing import Callable

from PIL import Image, ImageDraw

RGBA = tuple[int, int, int, int]

# ---------- Curated palette (zero muddy tones) ----------
TRANSP: RGBA = (0, 0, 0, 0)
INK: RGBA = (18, 20, 30, 255)
SHADOW: RGBA = (12, 14, 22, 150)

# Walker zombie skin
Z_DARK: RGBA = (56, 86, 52, 255)
Z_MID: RGBA = (94, 138, 78, 255)
Z_HI: RGBA = (138, 186, 110, 255)

# Walker coat / pants / boots
COAT_DARK: RGBA = (32, 38, 52, 255)
COAT_MID: RGBA = (54, 64, 86, 255)
COAT_HI: RGBA = (82, 96, 122, 255)
BOOT: RGBA = (44, 34, 30, 255)

# Walker eyes & claw smear
EYE_RED: RGBA = (255, 58, 74, 255)
EYE_HOT: RGBA = (255, 220, 140, 255)
SMEAR_LIME: RGBA = (196, 255, 160, 255)
SMEAR_WHITE: RGBA = (246, 250, 255, 255)

# Crimson Warden armor
ARM_DARK: RGBA = (74, 18, 30, 255)
ARM_MID: RGBA = (138, 32, 48, 255)
ARM_HI: RGBA = (204, 62, 78, 255)

# Black iron / spikes / mace
IRON_DARK: RGBA = (26, 30, 42, 255)
IRON_MID: RGBA = (54, 62, 82, 255)
IRON_HI: RGBA = (102, 114, 138, 255)

# Ivory bone horns
HORN_DARK: RGBA = (118, 102, 92, 255)
HORN_MID: RGBA = (178, 158, 138, 255)
HORN_HI: RGBA = (232, 218, 198, 255)

# Molten core / visor / sparks
GOLD_CORE: RGBA = (255, 246, 178, 255)
GOLD_MID: RGBA = (255, 192, 54, 255)
GOLD_DARK: RGBA = (224, 96, 36, 255)

# Dust & cracks
DUST_DARK: RGBA = (92, 88, 104, 255)
DUST_MID: RGBA = (146, 142, 158, 255)
DUST_HI: RGBA = (206, 204, 218, 255)
CRACK_DARK: RGBA = (24, 20, 32, 255)

# Pure sakuga impact trio
IMP_RED: RGBA = (238, 28, 56, 255)
IMP_BLACK: RGBA = (14, 10, 20, 255)
IMP_WHITE: RGBA = (255, 255, 255, 255)

ALLOWED_COLORS: set[RGBA] = {
    TRANSP,
    INK,
    SHADOW,
    Z_DARK,
    Z_MID,
    Z_HI,
    COAT_DARK,
    COAT_MID,
    COAT_HI,
    BOOT,
    EYE_RED,
    EYE_HOT,
    SMEAR_LIME,
    SMEAR_WHITE,
    ARM_DARK,
    ARM_MID,
    ARM_HI,
    IRON_DARK,
    IRON_MID,
    IRON_HI,
    HORN_DARK,
    HORN_MID,
    HORN_HI,
    GOLD_CORE,
    GOLD_MID,
    GOLD_DARK,
    DUST_DARK,
    DUST_MID,
    DUST_HI,
    CRACK_DARK,
    IMP_RED,
    IMP_BLACK,
    IMP_WHITE,
}


class PixelCanvas:
    """Strict integer RGBA pixel buffer with crisp drawing primitives."""

    def __init__(self, w: int, h: int) -> None:
        self.w = w
        self.h = h
        self.buf: list[list[RGBA]] = [[TRANSP for _ in range(w)] for _ in range(h)]

    def px(self, x: int, y: int, c: RGBA) -> None:
        ix, iy = int(round(x)), int(round(y))
        if 0 <= ix < self.w and 0 <= iy < self.h:
            self.buf[iy][ix] = c

    def get(self, x: int, y: int) -> RGBA:
        if 0 <= x < self.w and 0 <= y < self.h:
            return self.buf[y][x]
        return TRANSP

    def rect(self, x0: int, y0: int, x1: int, y1: int, c: RGBA) -> None:
        xa, xb = min(int(round(x0)), int(round(x1))), max(int(round(x0)), int(round(x1)))
        ya, yb = min(int(round(y0)), int(round(y1))), max(int(round(y0)), int(round(y1)))
        for y in range(max(0, ya), min(self.h - 1, yb) + 1):
            row = self.buf[y]
            for x in range(max(0, xa), min(self.w - 1, xb) + 1):
                row[x] = c

    def hline(self, x0: int, x1: int, y: int, c: RGBA) -> None:
        self.rect(x0, y, x1, y, c)

    def vline(self, x: int, y0: int, y1: int, c: RGBA) -> None:
        self.rect(x, y0, x, y1, c)

    def ellipse(self, cx: float, cy: float, rx: float, ry: float, c: RGBA) -> None:
        if rx <= 0 or ry <= 0:
            return
        x0 = max(0, int(math.floor(cx - rx - 1)))
        x1 = min(self.w - 1, int(math.ceil(cx + rx + 1)))
        y0 = max(0, int(math.floor(cy - ry - 1)))
        y1 = min(self.h - 1, int(math.ceil(cy + ry + 1)))
        for y in range(y0, y1 + 1):
            dy = (y - cy) / ry
            for x in range(x0, x1 + 1):
                dx = (x - cx) / rx
                if dx * dx + dy * dy <= 1.0:
                    self.buf[y][x] = c

    def line(self, x0: float, y0: float, x1: float, y1: float, c: RGBA, thickness: float = 1.0) -> None:
        steps = max(1, int(math.ceil(max(abs(x1 - x0), abs(y1 - y0)) * 2.0)))
        rad = thickness * 0.5
        for i in range(steps + 1):
            t = i / steps
            px = x0 + (x1 - x0) * t
            py = y0 + (y1 - y0) * t
            if thickness <= 1.1:
                self.px(px, py, c)
            else:
                self.ellipse(px, py, rad, rad, c)

    def poly(self, pts: list[tuple[float, float]], c: RGBA) -> None:
        if len(pts) < 3:
            return
        ys = [p[1] for p in pts]
        y0 = max(0, int(math.floor(min(ys))))
        y1 = min(self.h - 1, int(math.ceil(max(ys))))
        n = len(pts)
        for y in range(y0, y1 + 1):
            sy = y + 0.5
            inter: list[float] = []
            for i in range(n):
                ax, ay = pts[i]
                bx, by = pts[(i + 1) % n]
                if (ay <= sy < by) or (by <= sy < ay):
                    x_hit = ax + (sy - ay) * (bx - ax) / (by - ay)
                    inter.append(x_hit)
            inter.sort()
            for j in range(0, len(inter) - 1, 2):
                xa = max(0, int(math.ceil(inter[j] - 0.5)))
                xb = min(self.w - 1, int(math.floor(inter[j + 1] - 0.5)))
                row = self.buf[y]
                for x in range(xa, xb + 1):
                    row[x] = c

    def outline(self, color: RGBA = INK) -> None:
        """Add clean 4-connected 1px outline around all opaque pixels."""
        to_paint: list[tuple[int, int]] = []
        for y in range(self.h):
            for x in range(self.w):
                if self.buf[y][x][3] != 0:
                    continue
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < self.w and 0 <= ny < self.h and self.buf[ny][nx][3] != 0:
                        to_paint.append((x, y))
                        break
        for x, y in to_paint:
            self.buf[y][x] = color

    def composite(self, other: "PixelCanvas") -> None:
        """Exact binary/pre-alpha composite (solid pixels overwrite; shadow paints only onto transp)."""
        for y in range(self.h):
            dst = self.buf[y]
            src = other.buf[y]
            for x in range(self.w):
                sc = src[x]
                if sc[3] == 255:
                    dst[x] = sc
                elif sc[3] > 0 and dst[x][3] == 0:
                    dst[x] = sc

    def layer(self, fn: Callable[["PixelCanvas"], None], outline_color: RGBA | None = INK) -> None:
        sub = PixelCanvas(self.w, self.h)
        fn(sub)
        if outline_color is not None:
            sub.outline(outline_color)
        self.composite(sub)

    def to_image(self) -> Image.Image:
        img = Image.new("RGBA", (self.w, self.h), TRANSP)
        flat = [px for row in self.buf for px in row]
        img.putdata(flat)
        return img


def draw_pixel_arc(
    c: PixelCanvas,
    cx: float,
    cy: float,
    r_inner: float,
    r_outer: float,
    a_start_deg: float,
    a_end_deg: float,
    color_outer: RGBA,
    color_mid: RGBA,
    color_tip: RGBA,
    taper_start: bool = True,
) -> None:
    """Crisp jagged pixel smear crescent (zero anti-aliasing)."""
    a0 = math.radians(a_start_deg)
    a1 = math.radians(a_end_deg)
    steps = max(48, int(abs(a_end_deg - a_start_deg) * 1.6))
    for i in range(steps + 1):
        t = i / steps
        ang = a0 + (a1 - a0) * t
        width_scale = (t ** 0.55) if taper_start else 1.0
        # Slight crisp leading bulge near the strike head
        if t > 0.85:
            width_scale *= max(0.3, (1.0 - t) / 0.15 * 0.7 + 0.3)
        thick = (r_outer - r_inner) * width_scale
        ro = r_outer
        ri = ro - max(1.0, thick)
        ca, sa = math.cos(ang), math.sin(ang)
        samples = max(2, int(math.ceil(thick * 1.5)))
        for s in range(samples + 1):
            u = s / samples  # 0 inner -> 1 outer leading edge
            rr = ri + (ro - ri) * u
            x = cx + ca * rr
            y = cy + sa * rr
            if u >= 0.72 and t > 0.32:
                col = color_tip
            elif u >= 0.35:
                col = color_mid
            else:
                col = color_outer
            c.px(x, y, col)


# ---------- 1. WALKER (48x48 inner, grounded y=45, body height ~42 px) ----------

def draw_walker_frame(
    dx: int = 0,
    dy: int = 0,
    leg_l: tuple[int, int] = (0, 0),  # (dx, dy) foot offset relative to hip
    leg_r: tuple[int, int] = (0, 0),
    arm_b: tuple[int, int] = (13, -1),  # hand offset from shoulder
    arm_f: tuple[int, int] = (15, 1),
    head_tilt: int = 0,
    jaw_open: bool = False,
    eye_flare: bool = False,
    smear_phase: int = 0,  # 0 none, 1 smear arc, 2 spark follow-through
) -> PixelCanvas:
    c = PixelCanvas(48, 48)
    ground_y = 45
    cx = 21 + dx

    # Ground shadow ellipse (crisp translucent pixel shadow)
    sh = PixelCanvas(48, 48)
    sh.ellipse(cx + 1, ground_y, 11, 2.2, SHADOW)
    c.composite(sh)

    # Back leg
    def paint_leg_back(p: PixelCanvas) -> None:
        hx, hy = cx - 3, 29 + dy
        fx, fy = cx - 4 + leg_l[0], min(ground_y, 43 + leg_l[1])
        p.line(hx, hy, fx, fy - 1, COAT_DARK, 4.2)
        p.rect(fx - 2, fy - 1, fx + 4, fy, BOOT)

    # Back arm (outstretched zombie reach)
    def paint_arm_back(p: PixelCanvas) -> None:
        sx, sy = cx + 2, 20 + dy
        ex, ey = sx + int(arm_b[0] * 0.55), sy + int(arm_b[1] * 0.4)
        hx, hy = sx + arm_b[0], sy + arm_b[1]
        p.line(sx, sy, ex, ey, COAT_DARK, 3.6)
        p.line(ex, ey, hx, hy, Z_DARK, 3.0)
        # Claw tips
        p.px(hx + 2, hy - 1, Z_MID)
        p.px(hx + 2, hy + 1, Z_MID)

    # Torso & tattered jacket
    def paint_torso(p: PixelCanvas) -> None:
        top_y = 17 + dy
        bot_y = 30 + dy
        p.poly([(cx - 6, top_y), (cx + 5, top_y), (cx + 6, bot_y), (cx - 7, bot_y)], COAT_MID)
        # Left highlight / right shade
        p.rect(cx - 6, top_y + 1, cx - 3, bot_y - 2, COAT_HI)
        p.rect(cx + 2, top_y + 1, cx + 5, bot_y - 1, COAT_DARK)
        # Exposed zombie chest tear (front-right)
        p.poly([(cx - 1, top_y + 1), (cx + 4, top_y + 2), (cx + 3, top_y + 7), (cx, top_y + 6)], Z_MID)
        p.px(cx + 1, top_y + 2, Z_HI)
        p.px(cx + 2, top_y + 5, Z_DARK)
        # Torn jacket hem
        p.rect(cx - 7, bot_y - 1, cx - 4, bot_y + 1, COAT_DARK)
        p.rect(cx - 2, bot_y - 1, cx + 1, bot_y + 2, COAT_MID)
        p.rect(cx + 3, bot_y - 1, cx + 5, bot_y + 1, COAT_DARK)
        # Dark belt pixel row
        p.hline(cx - 6, cx + 5, bot_y - 3, INK)

    # Front leg
    def paint_leg_front(p: PixelCanvas) -> None:
        hx, hy = cx + 2, 30 + dy
        fx, fy = cx + 3 + leg_r[0], min(ground_y, 43 + leg_r[1])
        p.line(hx, hy, fx, fy - 1, COAT_MID, 4.6)
        p.line(hx - 1, hy, fx - 1, fy - 2, COAT_HI, 1.4)
        p.rect(fx - 2, fy - 1, fx + 5, fy, BOOT)
        p.px(fx + 3, fy - 1, COAT_MID)  # scuffed toe cap

    # Head (large readable 3/4 zombie face like PZA / SKP!)
    def paint_head(p: PixelCanvas) -> None:
        hx = cx + 1 + head_tilt
        hy = 10 + dy
        # Rounded chunky cranium
        p.ellipse(hx, hy, 7.2, 6.6, Z_MID)
        # Top-left highlight cluster
        p.ellipse(hx - 2.5, hy - 3.0, 3.8, 2.4, Z_HI)
        # Jaw/back-neck shadow
        p.rect(hx - 6, hy + 2, hx - 3, hy + 5, Z_DARK)
        p.rect(hx - 2, hy + 4, hx + 5, hy + 6, Z_DARK)
        # Sculpted brow ridge
        p.hline(hx - 1, hx + 6, hy - 2, Z_DARK)
        # Glowing red eyes (front-right 3/4)
        eye_c = EYE_HOT if eye_flare else EYE_RED
        p.rect(hx + 0, hy - 1, hx + 1, hy, eye_c)
        p.rect(hx + 4, hy - 1, hx + 5, hy, eye_c)
        p.px(hx + 0, hy - 1, EYE_HOT)
        p.px(hx + 4, hy - 1, EYE_HOT)
        # Mouth / snarling jaw
        if jaw_open:
            p.rect(hx + 1, hy + 3, hx + 5, hy + 5, INK)
            p.px(hx + 2, hy + 3, HORN_HI)  # tooth
            p.px(hx + 4, hy + 3, HORN_HI)
        else:
            p.hline(hx + 1, hx + 5, hy + 3, INK)
            p.px(hx + 3, hy + 4, HORN_MID)
        # Tiny torn hair tuft on crown
        p.rect(hx - 5, hy - 6, hx - 2, hy - 5, COAT_DARK)
        p.px(hx - 6, hy - 5, COAT_DARK)

    # Front arm & sleeve
    def paint_arm_front(p: PixelCanvas) -> None:
        sx, sy = cx - 4, 20 + dy
        ex, ey = sx + int(arm_f[0] * 0.52), sy + int(arm_f[1] * 0.48)
        hx, hy = sx + arm_f[0], sy + arm_f[1]
        p.line(sx, sy, ex, ey, COAT_MID, 4.2)
        p.line(sx - 1, sy - 1, ex - 1, ey - 1, COAT_HI, 1.4)
        p.line(ex, ey, hx, hy, Z_MID, 3.4)
        p.px(ex + 1, ey - 1, Z_HI)
        # Hand & curved claws
        p.rect(hx - 1, hy - 1, hx + 2, hy + 1, Z_HI)
        p.px(hx + 3, hy - 2, SMEAR_WHITE if smear_phase == 1 else Z_HI)
        p.px(hx + 3, hy + 1, SMEAR_WHITE if smear_phase == 1 else Z_MID)

    c.layer(paint_leg_back)
    c.layer(paint_arm_back)
    c.layer(paint_torso)
    c.layer(paint_leg_front)
    c.layer(paint_head)
    c.layer(paint_arm_front)

    # Attack smear crescent (kept strictly inside 48x48 with 2px margin!)
    if smear_phase == 1:
        sm = PixelCanvas(48, 48)
        draw_pixel_arc(sm, cx + 0, 21 + dy, 12.5, 18.0, -68, 62, Z_HI, SMEAR_LIME, SMEAR_WHITE)
        sm.outline(INK)
        c.composite(sm)
    elif smear_phase == 2:
        sp = PixelCanvas(48, 48)
        for sx, sy, col in (
            (cx + 18, 17 + dy, SMEAR_WHITE),
            (cx + 20, 22 + dy, SMEAR_LIME),
            (cx + 16, 28 + dy, SMEAR_WHITE),
            (cx + 19, 15 + dy, SMEAR_LIME),
        ):
            sp.px(sx, sy, col)
            sp.px(sx + 1, sy, col)
        c.composite(sp)

    return c


def build_walker_frames() -> tuple[list[PixelCanvas], list[PixelCanvas]]:
    walk = [
        draw_walker_frame(dx=0, dy=0, leg_l=(-6, 0), leg_r=(5, 0), arm_b=(11, -2), arm_f=(14, 1)),
        draw_walker_frame(dx=0, dy=2, leg_l=(-4, 0), leg_r=(3, 0), arm_b=(12, 0), arm_f=(13, 3)),
        draw_walker_frame(dx=0, dy=-1, leg_l=(0, -1), leg_r=(1, -3), arm_b=(13, -3), arm_f=(15, -1)),
        draw_walker_frame(dx=0, dy=0, leg_l=(5, 0), leg_r=(-6, 0), arm_b=(14, 1), arm_f=(11, -2)),
        draw_walker_frame(dx=0, dy=2, leg_l=(3, 0), leg_r=(-4, 0), arm_b=(13, 3), arm_f=(12, 0)),
        draw_walker_frame(dx=0, dy=-1, leg_l=(1, -3), leg_r=(0, -1), arm_b=(15, -1), arm_f=(13, -3)),
    ]
    attack = [
        # F0 Anticipation
        draw_walker_frame(
            dx=-3, dy=1, leg_l=(-5, 0), leg_r=(4, 0), arm_b=(4, -9), arm_f=(1, -8),
            head_tilt=-1, jaw_open=True, eye_flare=True,
        ),
        # F1 Smear / Strike
        draw_walker_frame(
            dx=2, dy=1, leg_l=(-6, 0), leg_r=(6, 0), arm_b=(13, 1), arm_f=(15, 2),
            head_tilt=2, jaw_open=True, eye_flare=True, smear_phase=1,
        ),
        # F2 Follow-through
        draw_walker_frame(
            dx=2, dy=2, leg_l=(-6, 0), leg_r=(6, 0), arm_b=(13, 4), arm_f=(15, 5),
            head_tilt=1, jaw_open=True, smear_phase=2,
        ),
        # F3 Recovery
        draw_walker_frame(
            dx=1, dy=0, leg_l=(-4, 0), leg_r=(4, 0), arm_b=(11, 0), arm_f=(13, 1),
            head_tilt=0, jaw_open=False,
        ),
    ]
    return walk, attack


# ---------- 2. CRIMSON WARDEN BOSS (128x128 inner, body ~106 px, grounded y=122) ----------

def draw_mace(
    p: PixelCanvas,
    hand_x: float,
    hand_y: float,
    angle_deg: float,
    shaft_len: float = 25.0,
    head_r: float = 8.5,
    glint: bool = False,
) -> tuple[float, float]:
    rad = math.radians(angle_deg)
    dx, dy = math.cos(rad), math.sin(rad)
    nx, ny = -dy, dx

    # Handle pommel behind hand
    px0, py0 = hand_x - dx * 8, hand_y - dy * 8
    hx, hy = hand_x + dx * shaft_len, hand_y + dy * shaft_len

    # Shaft (iron with crisp top highlight)
    p.line(px0, py0, hx, hy, IRON_DARK, 4.2)
    p.line(px0 + nx * 1.0, py0 + ny * 1.0, hx + nx * 1.0, hy + ny * 1.0, IRON_HI, 1.3)
    # Pommel cap
    p.ellipse(px0, py0, 2.8, 2.8, GOLD_MID)
    # Grip bands
    for g in (0.18, 0.36, 0.72):
        gx, gy = hand_x + dx * (shaft_len * g), hand_y + dy * (shaft_len * g)
        p.line(gx - nx * 2.3, gy - ny * 2.3, gx + nx * 2.3, gy + ny * 2.3, ARM_MID, 1.6)

    # Flanged spiked warhead
    for i in range(6):
        sa = rad + math.radians(i * 60 + 30)
        sx0 = hx + math.cos(sa) * (head_r * 0.65)
        sy0 = hy + math.sin(sa) * (head_r * 0.65)
        sx1 = hx + math.cos(sa) * (head_r + 5.0)
        sy1 = hy + math.sin(sa) * (head_r + 5.0)
        perp_x, perp_y = -math.sin(sa) * 2.5, math.cos(sa) * 2.5
        p.poly([(sx0 - perp_x, sy0 - perp_y), (sx0 + perp_x, sy0 + perp_y), (sx1, sy1)], IRON_MID)
        p.line(sx0, sy0, sx1, sy1, IRON_HI, 1.2)

    p.ellipse(hx, hy, head_r, head_r, ARM_DARK)
    p.ellipse(hx - 1.5, hy - 1.5, head_r * 0.80, head_r * 0.80, ARM_MID)
    p.ellipse(hx - 2.6, hy - 2.6, head_r * 0.48, head_r * 0.48, ARM_HI)
    # Molten band rivet center
    p.ellipse(hx, hy, 3.2, 3.2, GOLD_DARK)
    p.ellipse(hx - 0.5, hy - 0.5, 1.8, 1.8, GOLD_CORE if glint else GOLD_MID)

    # Telegraph warning glint star on mace tip
    if glint:
        p.hline(hx - 10, hx + 10, hy, GOLD_CORE)
        p.vline(hx, hy - 10, hy + 10, GOLD_CORE)
        p.line(hx - 5, hy - 5, hx + 5, hy + 5, GOLD_MID, 1.6)
        p.line(hx - 5, hy + 5, hx + 5, hy - 5, GOLD_MID, 1.6)
        p.ellipse(hx, hy, 3.2, 3.2, IMP_WHITE)

    return (hx, hy)


def draw_dust_cloud(c: PixelCanvas, cx: float, cy: float, rx: float, ry: float, lobes: int = 4) -> None:
    d = PixelCanvas(128, 128)
    for i in range(lobes):
        ox = (i - (lobes - 1) * 0.5) * (rx * 0.65)
        oy = -abs(math.sin(i * 1.4)) * (ry * 0.45)
        lr = ry * (0.95 - abs(i - (lobes - 1) * 0.5) * 0.14)
        d.ellipse(cx + ox, cy + oy, lr * 1.2, lr, DUST_DARK)
    for i in range(lobes):
        ox = (i - (lobes - 1) * 0.5) * (rx * 0.65)
        oy = -abs(math.sin(i * 1.4)) * (ry * 0.45) - 1.5
        lr = ry * (0.76 - abs(i - (lobes - 1) * 0.5) * 0.12)
        d.ellipse(cx + ox, cy + oy, lr * 1.1, lr * 0.88, DUST_MID)
    for i in range(lobes):
        ox = (i - (lobes - 1) * 0.5) * (rx * 0.65) - 1.0
        oy = -abs(math.sin(i * 1.4)) * (ry * 0.45) - 3.5
        lr = ry * 0.42
        d.ellipse(cx + ox, cy + oy, lr, lr * 0.72, DUST_HI)
    d.outline(INK)
    c.composite(d)


def draw_floor_cracks(c: PixelCanvas, cx: int, cy: int, radius: float, glowing: bool = False) -> None:
    cr = PixelCanvas(128, 128)
    angles = (-158, -125, -48, -18, 14, 156, 168)
    for deg in angles:
        rad = math.radians(deg)
        x0, y0 = cx + math.cos(rad) * 4, cy + math.sin(rad) * 2
        x1 = max(6.0, min(121.0, cx + math.cos(rad) * radius))
        y1 = max(98.0, min(123.0, cy + math.sin(rad) * (radius * 0.22)))
        mx = (x0 + x1) * 0.5 + (2 if deg % 2 == 0 else -2)
        my = max(98.0, min(123.0, (y0 + y1) * 0.5 - 1))
        col = GOLD_DARK if glowing else CRACK_DARK
        cr.line(x0, y0, mx, my, col, 2.0)
        cr.line(mx, my, x1, y1, col, 1.3)
        if glowing:
            cr.line(x0, y0, mx, my, GOLD_CORE, 1.0)
    c.composite(cr)


def draw_impact_star(c: PixelCanvas, cx: float, cy: float, r_outer: float, r_inner: float) -> None:
    st = PixelCanvas(128, 128)
    pts: list[tuple[float, float]] = []
    for i in range(16):
        ang = math.radians(i * 22.5 - 90)
        rr = r_outer * (1.0 if i % 4 == 0 else 0.78) if i % 2 == 0 else r_inner
        pts.append((cx + math.cos(ang) * rr, cy + math.sin(ang) * rr))
    st.poly(pts, GOLD_MID)
    pts_in = [
        (cx + (px - cx) * 0.62, cy + (py - cy) * 0.62) for px, py in pts
    ]
    st.poly(pts_in, IMP_WHITE)
    st.outline(IMP_BLACK)
    c.composite(st)


def draw_boss_frame(
    dx: int = 0,
    dy: int = 0,
    crouch: int = 0,        # squashes torso down while keeping boots planted
    leg_spread: int = 0,    # widens stance during slams
    lean_x: int = 0,        # shifts torso/head relative to hips
    core_flare: int = 0,    # 0 normal, 1 bright, 2 blazing
    mace_hand: tuple[int, int] = (20, 4),  # offset from right shoulder
    mace_angle: float = 38.0,
    mace_glint: bool = False,
    left_arm: tuple[int, int] = (-18, 12),
    mace_behind: bool = False,
    shadow_scale: float = 1.0,
    speed_lines: int = 0,   # 0 none, 1 high drop, 2 plunge
    smear_arc: bool = False,
    impact_slam: tuple[int, int] | None = None,  # (ix, iy) floor impact point
    dust_spread: int = 0,   # 0 none, 1 burst, 2 wide billow, 3 fading
    cracks_mode: int = 0,   # 0 none, 1 dark, 2 glowing
    chips: bool = False,
) -> PixelCanvas:
    c = PixelCanvas(128, 128)
    ground_y = 122
    cx = 60 + dx
    hips_y = 84 + dy + crouch
    torso_y = 48 + dy + crouch
    head_cy = 34 + dy + crouch
    tcx = cx + lean_x

    # Ground shadow (always grounded at y=122)
    sh = PixelCanvas(128, 128)
    sh.ellipse(cx, ground_y - 1, 28 * shadow_scale, 5.2 * shadow_scale, SHADOW)
    c.composite(sh)

    # Floor cracks behind feet
    if cracks_mode > 0:
        draw_floor_cracks(c, cx + (14 if impact_slam else 0), ground_y - 2, 46, glowing=(cracks_mode == 2))

    # Optional speed lines above falling boss
    if speed_lines > 0:
        sl = PixelCanvas(128, 128)
        lx_list = (28, 42, 86, 98) if speed_lines == 1 else (24, 38, 90, 102)
        ln = 18 if speed_lines == 1 else 26
        for lx in lx_list:
            sl.vline(lx, max(2, torso_y - 34), max(8, torso_y - 34 + ln), ARM_HI if speed_lines == 2 else DUST_HI)
            sl.vline(lx + 1, max(4, torso_y - 28), max(10, torso_y - 28 + ln - 6), IMP_WHITE)
        c.composite(sl)

    # Mace behind body when cocked overhead
    if mace_behind:
        def paint_mace_bg(p: PixelCanvas) -> None:
            sx, sy = tcx + 22, torso_y + 8
            hx, hy = sx + mace_hand[0], sy + mace_hand[1]
            draw_mace(p, hx, hy, mace_angle, shaft_len=24, head_r=8.5, glint=mace_glint)
        c.layer(paint_mace_bg)

    # Tattered crimson war cape / tabard behind legs
    def paint_cape(p: PixelCanvas) -> None:
        p.poly([
            (tcx - 20, torso_y + 4),
            (tcx + 20, torso_y + 4),
            (cx + 26 + leg_spread // 2, ground_y - 8),
            (cx + 12, ground_y - 12),
            (cx + 2, ground_y - 7),
            (cx - 10, ground_y - 13),
            (cx - 25 - leg_spread // 2, ground_y - 7),
        ], ARM_DARK)
        p.poly([
            (tcx - 14, torso_y + 8),
            (tcx + 12, torso_y + 8),
            (cx + 8, ground_y - 15),
            (cx - 12, ground_y - 16),
        ], ARM_MID)

    c.layer(paint_cape)

    # Heavy armored legs & iron boots (grounded at y=122 when dy <= 0 -> flying)
    boot_y = min(ground_y, 122 + dy)
    def paint_leg(p: PixelCanvas, side: int) -> None:
        lx0 = cx + side * (12 + leg_spread)
        hip_x = tcx + side * 11
        # Thigh armor
        p.line(hip_x, hips_y, lx0, boot_y - 16, ARM_DARK, 15.0)
        p.line(hip_x - 2, hips_y, lx0 - 2, boot_y - 17, ARM_MID if side < 0 else ARM_DARK, 10.0)
        # Iron knee guard
        p.ellipse(lx0 + side * 1, boot_y - 18, 6.2, 5.2, IRON_MID)
        p.ellipse(lx0 - 1 + side * 1, boot_y - 19, 3.2, 2.2, IRON_HI)
        # Greave / shin
        p.rect(lx0 - 7, boot_y - 14, lx0 + 7, boot_y - 5, IRON_DARK)
        p.rect(lx0 - 5, boot_y - 13, lx0 - 1, boot_y - 6, IRON_MID)
        # Crimson shin stripe
        p.rect(lx0 + side * 2, boot_y - 12, lx0 + side * 4, boot_y - 6, ARM_MID)
        # Heavy sabaton boot
        toe_l = lx0 - (11 if side < 0 else 7)
        toe_r = lx0 + (7 if side < 0 else 11)
        p.poly([(toe_l, boot_y), (toe_r, boot_y), (toe_r - 2, boot_y - 7), (toe_l + 2, boot_y - 7)], IRON_DARK)
        p.hline(toe_l + 3, toe_r - 3, boot_y - 6, IRON_HI)

    c.layer(lambda p: paint_leg(p, -1))
    c.layer(lambda p: paint_leg(p, 1))

    # Broad armored torso & waist belt
    def paint_torso(p: PixelCanvas) -> None:
        # Chest trapezoid
        p.poly([
            (tcx - 26, torso_y),
            (tcx + 26, torso_y),
            (tcx + 17, hips_y + 2),
            (tcx - 17, hips_y + 2),
        ], ARM_DARK)
        p.poly([
            (tcx - 22, torso_y + 3),
            (tcx + 20, torso_y + 3),
            (tcx + 13, hips_y - 4),
            (tcx - 14, hips_y - 4),
        ], ARM_MID)
        # Upper-left chest armor bevel highlight
        p.poly([
            (tcx - 21, torso_y + 4),
            (tcx - 4, torso_y + 4),
            (tcx - 6, torso_y + 18),
            (tcx - 16, torso_y + 15),
        ], ARM_HI)
        # Center vertical iron sternum rib
        p.rect(tcx - 2, torso_y + 3, tcx + 2, hips_y - 4, IRON_DARK)
        # Diagonal armor ribs
        p.line(tcx - 17, torso_y + 20, tcx - 5, torso_y + 25, IRON_DARK, 2.2)
        p.line(tcx + 17, torso_y + 20, tcx + 5, torso_y + 25, IRON_DARK, 2.2)
        # Waist belt + iron buckle + front loin guard
        p.rect(tcx - 18, hips_y - 6, tcx + 18, hips_y + 2, IRON_DARK)
        p.hline(tcx - 16, tcx + 16, hips_y - 5, IRON_MID)
        p.rect(tcx - 6, hips_y - 6, tcx + 6, hips_y + 3, IRON_MID)
        p.rect(tcx - 4, hips_y - 4, tcx + 4, hips_y + 1, GOLD_MID)
        # Front tabard tongue
        p.poly([(tcx - 7, hips_y + 3), (tcx + 7, hips_y + 3), (tcx + 5, hips_y + 17), (tcx, hips_y + 22), (tcx - 5, hips_y + 17)], ARM_MID)
        p.hline(tcx - 5, tcx + 5, hips_y + 16, GOLD_DARK)
        # Molten golden chest reactor core
        r_out = 7.5 + core_flare * 1.5
        p.ellipse(tcx, torso_y + 17, r_out + 2.2, r_out + 2.2, IRON_DARK)
        p.ellipse(tcx, torso_y + 17, r_out, r_out, GOLD_DARK)
        p.ellipse(tcx, torso_y + 17, r_out * 0.72, r_out * 0.72, GOLD_MID)
        p.ellipse(tcx - 1, torso_y + 16, r_out * 0.42, r_out * 0.42, GOLD_CORE)
        if core_flare >= 2:
            p.hline(tcx - 14, tcx + 14, torso_y + 17, GOLD_CORE)
            p.vline(tcx, torso_y + 6, torso_y + 28, GOLD_CORE)

    c.layer(paint_torso)

    # Massive spiked black-iron pauldrons
    def paint_pauldron(p: PixelCanvas, side: int) -> None:
        px = tcx + side * 27
        py = torso_y + 6
        p.ellipse(px, py, 14.5, 11.5, IRON_DARK)
        p.ellipse(px - side * 1.5, py - 2, 11.5, 8.2, IRON_MID)
        p.ellipse(px - 2.5, py - 4, 6.2, 4.0, IRON_HI)
        # Crimson trim band
        p.hline(px - 10, px + 10, py + 4, ARM_MID)
        # 3 crisp menacing spikes pointing outward/upward
        spikes = [
            (px + side * 2, py - 9, px + side * 6, py - 21),
            (px + side * 10, py - 4, px + side * 20, py - 14),
            (px + side * 12, py + 4, px + side * 21, py + 2),
        ]
        for x0, y0, x1, y1 in spikes:
            vx, vy = x1 - x0, y1 - y0
            ln = max(1.0, math.hypot(vx, vy))
            nx, ny = -vy / ln * 3.2, vx / ln * 3.2
            p.poly([(x0 - nx, y0 - ny), (x0 + nx, y0 + ny), (x1, y1)], HORN_MID)
            p.line(x0, y0, x1, y1, HORN_HI, 1.3)

    c.layer(lambda p: paint_pauldron(p, -1))
    c.layer(lambda p: paint_pauldron(p, 1))

    # Horned greathelm (top ~y=18..20, horns tips y=6..10!)
    def paint_helm(p: PixelCanvas) -> None:
        # Curved sweeping ivory bull horns (strictly inside y >= 3!)
        for side in (-1, 1):
            pts_horn = [
                (tcx + side * 10, head_cy - 6),
                (tcx + side * 22, head_cy - 10),
                (tcx + side * 25, max(4, head_cy - 24)),
                (tcx + side * 17, max(8, head_cy - 19)),
                (tcx + side * 16, head_cy - 12),
                (tcx + side * 8, head_cy - 12),
            ]
            p.poly(pts_horn, HORN_DARK)
            p.line(tcx + side * 12, head_cy - 10, tcx + side * 22, max(6, head_cy - 22), HORN_MID, 3.8)
            p.line(tcx + side * 13, head_cy - 11, tcx + side * 23, max(5, head_cy - 23), HORN_HI, 1.4)
        # Main greathelm dome
        p.poly([
            (tcx - 13, head_cy - 11),
            (tcx + 13, head_cy - 11),
            (tcx + 15, head_cy + 2),
            (tcx + 10, head_cy + 15),
            (tcx, head_cy + 18),
            (tcx - 10, head_cy + 15),
            (tcx - 15, head_cy + 2),
        ], ARM_DARK)
        p.poly([
            (tcx - 10, head_cy - 9),
            (tcx + 10, head_cy - 9),
            (tcx + 11, head_cy + 1),
            (tcx + 7, head_cy + 13),
            (tcx - 7, head_cy + 13),
            (tcx - 11, head_cy + 1),
        ], ARM_MID)
        # Upper crown ridge & highlight
        p.rect(tcx - 2, head_cy - 12, tcx + 2, head_cy - 2, IRON_MID)
        p.vline(tcx - 1, head_cy - 11, head_cy - 3, IRON_HI)
        # Dark recessed T-visor cavity
        p.rect(tcx - 10, head_cy - 1, tcx + 10, head_cy + 4, INK)
        p.rect(tcx - 3, head_cy + 3, tcx + 3, head_cy + 13, INK)
        # Glowing golden-amber eyes inside visor
        eye_c = IMP_WHITE if core_flare >= 2 else GOLD_CORE
        p.rect(tcx - 8, head_cy + 1, tcx - 4, head_cy + 2, GOLD_MID)
        p.rect(tcx + 4, head_cy + 1, tcx + 8, head_cy + 2, GOLD_MID)
        p.rect(tcx - 7, head_cy + 1, tcx - 5, head_cy + 1, eye_c)
        p.rect(tcx + 5, head_cy + 1, tcx + 7, head_cy + 1, eye_c)

    c.layer(paint_helm)

    # Left armored arm & gauntlet
    def paint_left_arm(p: PixelCanvas) -> None:
        sx, sy = tcx - 24, torso_y + 11
        gx, gy = sx + left_arm[0], sy + left_arm[1]
        p.line(sx, sy, gx, gy, ARM_DARK, 11.5)
        p.line(sx - 2, sy - 1, gx - 2, gy - 1, ARM_MID, 6.5)
        p.ellipse(gx, gy, 7.2, 6.6, IRON_MID)
        p.ellipse(gx - 1.5, gy - 2, 3.6, 2.4, IRON_HI)

    c.layer(paint_left_arm)

    # Right armored arm + Crimson Spiked Mace (in front)
    def paint_right_arm_and_mace(p: PixelCanvas) -> None:
        sx, sy = tcx + 22, torso_y + 10
        hx, hy = sx + mace_hand[0], sy + mace_hand[1]
        p.line(sx, sy, hx, hy, ARM_DARK, 11.5)
        p.line(sx - 1, sy - 1, hx - 1, hy - 1, ARM_MID, 6.5)
        if not mace_behind:
            draw_mace(p, hx, hy, mace_angle, shaft_len=24, head_r=8.5, glint=mace_glint)
        # Gauntlet gripping shaft
        p.ellipse(hx, hy, 7.0, 6.4, IRON_MID)
        p.ellipse(hx - 1.5, hy - 2, 3.4, 2.2, IRON_HI)
        # Knuckle ridges
        p.hline(hx - 3, hx + 3, hy + 3, IRON_DARK)

    c.layer(paint_right_arm_and_mace)

    # Dramatic Crimson Slam smear crescent (cleanly inside x <= 124!)
    if smear_arc:
        sm = PixelCanvas(128, 128)
        draw_pixel_arc(sm, cx + 2, torso_y + 22, 24.0, 40.0, -76, 84, ARM_HI, GOLD_MID, IMP_WHITE)
        sm.outline(IMP_BLACK)
        c.composite(sm)

    # Floor impact starburst
    if impact_slam is not None:
        draw_impact_star(c, impact_slam[0], impact_slam[1], 19, 7)

    # Rolling twin dust clouds (comfortably inside x=4..123!)
    if dust_spread == 1:
        draw_dust_cloud(c, cx - 22, ground_y - 7, 13, 9, lobes=4)
        draw_dust_cloud(c, cx + 26, ground_y - 7, 13, 9, lobes=4)
    elif dust_spread == 2:
        draw_dust_cloud(c, cx - 28, ground_y - 9, 14, 10, lobes=4)
        draw_dust_cloud(c, cx + 32, ground_y - 9, 14, 10, lobes=4)
    elif dust_spread == 3:
        draw_dust_cloud(c, cx - 32, ground_y - 6, 9, 6, lobes=3)
        draw_dust_cloud(c, cx + 36, ground_y - 6, 9, 6, lobes=3)

    # Flying pixel stone chips on slam
    if chips:
        cp = PixelCanvas(128, 128)
        for bx, by, col in (
            (cx - 22, ground_y - 30, IRON_MID),
            (cx + 38, ground_y - 34, ARM_MID),
            (cx + 42, ground_y - 18, DUST_HI),
            (cx - 32, ground_y - 16, DUST_MID),
        ):
            cp.rect(bx, by, bx + 4, by + 4, col)
            cp.px(bx, by, DUST_HI)
        cp.outline(INK)
        c.composite(cp)

    return c


def build_boss_frames() -> tuple[list[PixelCanvas], list[PixelCanvas]]:
    intro_slam = [
        # F0 Sky drop (tight tuck, horns & mace comfortably inside frame!)
        draw_boss_frame(
            dy=-10, crouch=2, leg_spread=2, core_flare=1,
            mace_hand=(4, -10), mace_angle=-74, left_arm=(-8, -6),
            shadow_scale=0.58, speed_lines=1,
        ),
        # F1 Final plunge
        draw_boss_frame(
            dy=-4, crouch=4, leg_spread=5, core_flare=1,
            mace_hand=(4, -4), mace_angle=58, left_arm=(-10, 4),
            shadow_scale=0.90, speed_lines=2,
        ),
        # F2 GROUND CRASH!
        draw_boss_frame(
            dy=0, crouch=10, leg_spread=9, core_flare=2,
            mace_hand=(-14, 12), mace_angle=82, left_arm=(-12, 20),
            shadow_scale=1.18, impact_slam=(60, 103), dust_spread=1, cracks_mode=1, chips=True,
        ),
        # F3 Shockwave billow
        draw_boss_frame(
            dy=0, crouch=7, leg_spread=8, core_flare=2,
            mace_hand=(-14, 12), mace_angle=78, left_arm=(-14, 18),
            shadow_scale=1.14, dust_spread=2, cracks_mode=2,
        ),
        # F4 Heaving upright
        draw_boss_frame(
            dy=0, crouch=3, leg_spread=4, core_flare=1,
            mace_hand=(8, 12), mace_angle=58, left_arm=(-14, 12),
            shadow_scale=1.04, dust_spread=3, cracks_mode=2,
        ),
        # F5 Towering combat stance (~106 px body height!)
        draw_boss_frame(
            dy=0, crouch=0, leg_spread=0, core_flare=0,
            mace_hand=(10, 10), mace_angle=44, left_arm=(-12, 14),
            shadow_scale=1.0, cracks_mode=1,
        ),
    ]

    crimson_slam = [
        # F0 Wind-up start
        draw_boss_frame(
            dx=-4, crouch=2, leg_spread=2, lean_x=-3, core_flare=1,
            mace_hand=(8, -6), mace_angle=-52, left_arm=(-10, 2),
        ),
        # F1 Peak anticipation (hold frame during 1.1s / 0.9s telegraph!)
        draw_boss_frame(
            dx=-2, crouch=4, leg_spread=4, lean_x=-2, core_flare=2,
            mace_hand=(4, -12), mace_angle=-98, mace_glint=True, mace_behind=True,
            left_arm=(-12, -10),
        ),
        # F2 Dramatic smear arc strike!
        draw_boss_frame(
            dx=2, crouch=5, leg_spread=6, lean_x=4, core_flare=2,
            mace_hand=(6, 12), mace_angle=52, left_arm=(-14, 16),
            smear_arc=True,
        ),
        # F3 Slam impact! (damage tick + 40-60ms local hitstop)
        draw_boss_frame(
            dx=3, crouch=10, leg_spread=9, lean_x=5, core_flare=2,
            mace_hand=(6, 20), mace_angle=74, left_arm=(-12, 20),
            shadow_scale=1.18, impact_slam=(86, 104), dust_spread=1, cracks_mode=2, chips=True,
        ),
        # F4 Heavy follow-through
        draw_boss_frame(
            dx=2, crouch=8, leg_spread=8, lean_x=4, core_flare=1,
            mace_hand=(6, 18), mace_angle=70, left_arm=(-12, 18),
            shadow_scale=1.12, dust_spread=2, cracks_mode=2,
        ),
        # F5 Recovery pull-up
        draw_boss_frame(
            dx=0, crouch=2, leg_spread=2, lean_x=1, core_flare=0,
            mace_hand=(8, 12), mace_angle=52, left_arm=(-12, 14),
            shadow_scale=1.02, dust_spread=3, cracks_mode=1,
        ),
    ]
    return intro_slam, crimson_slam


# ---------- 3. IMPACT FRAME (128x128, pure 3-color sakuga burst, transparent outer bg) ----------

def build_impact_frame() -> PixelCanvas:
    c = PixelCanvas(128, 128)
    cx, cy = 64, 64

    # Sharp jagged radial wedges (outer ink rim -> crimson -> blinding white)
    ray_angles = [
        (-90, 58, 14), (-48, 52, 12), (-12, 60, 15), (24, 48, 11),
        (56, 56, 13), (92, 54, 14), (128, 50, 12), (162, 60, 15),
        (-152, 49, 11), (-122, 56, 13),
    ]
    for deg, length, spread in ray_angles:
        r0 = math.radians(deg)
        rl = math.radians(deg - spread)
        rr = math.radians(deg + spread)
        c.poly([
            (cx + math.cos(rl) * 8, cy + math.sin(rl) * 8),
            (cx + math.cos(r0) * length, cy + math.sin(r0) * length),
            (cx + math.cos(rr) * 8, cy + math.sin(rr) * 8),
        ], IMP_BLACK)
    for deg, length, spread in ray_angles:
        r0 = math.radians(deg)
        rl = math.radians(deg - spread * 0.68)
        rr = math.radians(deg + spread * 0.68)
        c.poly([
            (cx + math.cos(rl) * 7, cy + math.sin(rl) * 7),
            (cx + math.cos(r0) * (length - 6), cy + math.sin(r0) * (length - 6)),
            (cx + math.cos(rr) * 7, cy + math.sin(rr) * 7),
        ], IMP_RED)

    # Outer starburst core
    pts_w: list[tuple[float, float]] = []
    for i in range(16):
        ang = math.radians(i * 22.5 - 90)
        rr = (42 if i % 4 == 0 else 30) if i % 2 == 0 else 13
        pts_w.append((cx + math.cos(ang) * rr, cy + math.sin(ang) * rr))
    c.poly(pts_w, IMP_BLACK)
    pts_mid = [(cx + (px - cx) * 0.84, cy + (py - cy) * 0.84) for px, py in pts_w]
    c.poly(pts_mid, IMP_RED)
    pts_in = [(cx + (px - cx) * 0.56, cy + (py - cy) * 0.56) for px, py in pts_w]
    c.poly(pts_in, IMP_WHITE)

    # Crisp jagged pixel crack lightning shards
    shards = [
        [(64, 48), (58, 30), (66, 20), (62, 6)],
        [(78, 62), (96, 56), (104, 62), (120, 54)],
        [(50, 68), (32, 74), (24, 68), (8, 76)],
        [(66, 78), (74, 96), (66, 106), (72, 121)],
    ]
    for path in shards:
        for i in range(len(path) - 1):
            c.line(path[i][0], path[i][1], path[i + 1][0], path[i + 1][1], IMP_WHITE, 2.2)
    return c


# ---------- Packing, Verification & Preview Showcase ----------

def pack_atlas(
    rows: list[list[PixelCanvas]],
    atlas_w: int,
    atlas_h: int,
    cell_w: int,
    cell_h: int,
    gutter: int = 1,
) -> tuple[Image.Image, list[list[dict[str, int]]]]:
    atlas = Image.new("RGBA", (atlas_w, atlas_h), TRANSP)
    slot_w = cell_w + gutter * 2
    slot_h = cell_h + gutter * 2
    rects: list[list[dict[str, int]]] = []
    for r_idx, frames in enumerate(rows):
        row_rects: list[dict[str, int]] = []
        for c_idx, canvas in enumerate(frames):
            ox = c_idx * slot_w + gutter
            oy = r_idx * slot_h + gutter
            assert ox + cell_w + gutter <= atlas_w, f"Atlas overflow X: {ox + cell_w + gutter} > {atlas_w}"
            assert oy + cell_h + gutter <= atlas_h, f"Atlas overflow Y: {oy + cell_h + gutter} > {atlas_h}"
            atlas.paste(canvas.to_image(), (ox, oy))
            row_rects.append({"x": ox, "y": oy, "w": cell_w, "h": cell_h})
        rects.append(row_rects)
    return atlas, rects


def bbox_opaque(img: Image.Image) -> tuple[int, int, int, int] | None:
    w, h = img.size
    data = img.load()
    xs: list[int] = []
    ys: list[int] = []
    for y in range(h):
        for x in range(w):
            if data[x, y][3] == 255:  # exclude soft shadow
                xs.append(x)
                ys.append(y)
    if not xs:
        return None
    return (min(xs), min(ys), max(xs), max(ys))


def build_preview_sheet(
    walker_walk: list[PixelCanvas],
    walker_atk: list[PixelCanvas],
    boss_intro: list[PixelCanvas],
    boss_slam: list[PixelCanvas],
    impact: PixelCanvas,
) -> Image.Image:
    scale = 2
    bg = (24, 28, 42, 255)
    card_bg = (34, 40, 58, 255)
    border = (62, 72, 98, 255)
    floor_col = (84, 96, 128, 255)
    txt = (232, 238, 250, 255)
    sub = (152, 168, 198, 255)

    pw, ph = 1640, 960
    sheet = Image.new("RGBA", (pw, ph), bg)
    draw = ImageDraw.Draw(sheet)

    draw.text((28, 18), "VOXEL DAWN // A-007 VERTICAL SLICE (23 NATIVE PIXEL FRAMES, 12 PX/STUD, 0% AI)", fill=txt)
    draw.text((28, 38), "Curated palette | 1px #12141E outlines | Integer pixels | 1px transparent gutters | Strict ResampleMode.Pixelated", fill=sub)

    # Helper to paste a strip of frames
    def draw_strip(label: str, frames: list[PixelCanvas], x0: int, y0: int, cell_w: int, cell_h: int, f_scale: int, baseline_y: int) -> None:
        draw.text((x0, y0 - 20), label, fill=txt)
        gap = 12
        for i, fr in enumerate(frames):
            bx = x0 + i * (cell_w * f_scale + gap)
            by = y0
            bw, bh = cell_w * f_scale, cell_h * f_scale
            draw.rectangle([bx, by, bx + bw - 1, by + bh - 1], fill=card_bg, outline=border)
            gy = by + baseline_y * f_scale
            draw.line([(bx + 4, gy), (bx + bw - 5, gy)], fill=floor_col, width=1)
            up = fr.to_image().resize((bw, bh), Image.Resampling.NEAREST)
            sheet.alpha_composite(up, (bx, by))
            draw.text((bx + 4, by + bh + 3), f"F{i}", fill=sub)

    # Row 1: Walker Walk (6f) + Attack (4f) at 3x scale for easy pixel inspection
    draw_strip("WALKER - WALK (6f | 48x48 | 10 FPS | FlipX=true)", walker_walk, 28, 86, 48, 48, 3, 45)
    draw_strip("WALKER - ATTACK (4f | 48x48 | 12 FPS | Smear)", walker_atk, 976, 86, 48, 48, 3, 45)

    # Row 2: Boss Intro Slam (6f) at 2x
    draw_strip("CRIMSON WARDEN - INTRO SLAM (6f | 128x128 | 0.4-0.9s at (0,1,-34) | FlipX=false)", boss_intro, 28, 286, 128, 128, 2, 122)

    # Row 3: Boss Crimson Slam (6f) at 2x
    draw_strip("CRIMSON WARDEN - CRIMSON SLAM (6f | 128x128 | Telegraph 1.1s / 0.9s | FlipX=true)", boss_slam, 28, 594, 128, 128, 2, 122)

    # Right-bottom panel: Impact Frame (1f) + 1:1 Scale Comparison (2x zoom shared baseline)
    draw.text((28, 892), "IMPACT FRAME (1f | 128x128 | Local burst, ReduceFlashes-safe)", fill=txt)
    # Show compact Impact Frame & 1:1 scale box on far right of row 1/3? Move neatly to right side below Walker Attack
    # Actually place dedicated showcase boxes cleanly on bottom right area? Row 2/3 width is 6*256 + 5*12 = 1596!
    # So extend canvas height to 1240 for generous uncrowded Row 4!
    pw2, ph2 = 1640, 1260
    sheet2 = Image.new("RGBA", (pw2, ph2), bg)
    sheet2.paste(sheet.crop((0, 0, pw, 880)), (0, 0))
    draw2 = ImageDraw.Draw(sheet2)

    # Row 4: Impact Frame + 1:1 Scale Check (both zoomed 2x on EXACT SAME ground line!)
    r4_y = 924
    draw2.text((28, r4_y - 22), "IMPACT FRAME (1f | 128x128 | 3-color sakuga)", fill=txt)
    draw2.rectangle([28, r4_y, 28 + 256, r4_y + 256], fill=(44, 24, 34, 255), outline=border)
    imp_up = impact.to_image().resize((256, 256), Image.Resampling.NEAREST)
    sheet2.alpha_composite(imp_up, (28, r4_y))

    # Shared baseline 1:1 Texel-Density Scale Comparison (exact 2x zoom for BOTH Walker & Boss)
    cx0 = 360
    draw2.text((cx0, r4_y - 22), "1:1 TEXEL-DENSITY SCALE CHECK (exact 2x zoom | shared floor line | Boss body ~106px vs Walker ~42px)", fill=txt)
    draw2.rectangle([cx0, r4_y, cx0 + 700, r4_y + 256], fill=card_bg, outline=border)
    shared_gy = r4_y + 236
    draw2.line([(cx0 + 18, shared_gy), (cx0 + 682, shared_gy)], fill=floor_col, width=2)

    # Walker F0 (48x48 -> 96x96 at 2x, feet y=45 -> bottom offset 90)
    w_up = walker_walk[0].to_image().resize((96, 96), Image.Resampling.NEAREST)
    sheet2.alpha_composite(w_up, (cx0 + 130, shared_gy - 45 * scale))
    draw2.text((cx0 + 130, shared_gy + 6), "Walker (Scale 1.0)", fill=sub)

    # Boss Intro F5 (128x128 -> 256x256 at 2x, feet y=122 -> bottom offset 244)
    b_up = boss_intro[5].to_image().resize((256, 256), Image.Resampling.NEAREST)
    sheet2.alpha_composite(b_up, (cx0 + 300, shared_gy - 122 * scale))
    draw2.text((cx0 + 364, shared_gy + 6), "Crimson Warden (Scale 2.2)", fill=sub)

    # Palette strip on bottom-right
    pal_x = 1100
    draw2.text((pal_x, r4_y - 22), "CURATED PALETTE (zero gradients)", fill=txt)
    draw2.rectangle([pal_x, r4_y, pal_x + 510, r4_y + 256], fill=card_bg, outline=border)
    swatches = [
        ("INK", INK), ("Z_DARK", Z_DARK), ("Z_MID", Z_MID), ("Z_HI", Z_HI),
        ("COAT_D", COAT_DARK), ("COAT_M", COAT_MID), ("COAT_H", COAT_HI), ("EYE_RED", EYE_RED),
        ("ARM_D", ARM_DARK), ("ARM_M", ARM_MID), ("ARM_H", ARM_HI), ("IRON_D", IRON_DARK),
        ("IRON_M", IRON_MID), ("IRON_H", IRON_HI), ("HORN_M", HORN_MID), ("HORN_H", HORN_HI),
        ("GOLD_D", GOLD_DARK), ("GOLD_M", GOLD_MID), ("GOLD_C", GOLD_CORE), ("IMP_RED", IMP_RED),
    ]
    for idx, (name, col) in enumerate(swatches):
        sc = idx % 4
        sr = idx // 4
        sx = pal_x + 18 + sc * 122
        sy = r4_y + 18 + sr * 46
        draw2.rectangle([sx, sy, sx + 32, sy + 32], fill=col, outline=border)
        draw2.text((sx + 38, sy + 10), name, fill=sub)

    return sheet2


def main() -> None:
    root = Path(__file__).resolve().parent.parent
    out_dir = root / "assets" / "sprites" / "vertical_slice"
    out_dir.mkdir(parents=True, exist_ok=True)

    walker_walk, walker_atk = build_walker_frames()
    boss_intro, boss_slam = build_boss_frames()
    impact = build_impact_frame()

    walker_atlas, walker_rects = pack_atlas([walker_walk, walker_atk], 512, 128, 48, 48, gutter=1)
    boss_atlas, boss_rects = pack_atlas([boss_intro, boss_slam], 1024, 512, 128, 128, gutter=1)
    impact_img = impact.to_image()

    walker_atlas.save(out_dir / "atlas_walker_vs.png", optimize=True)
    boss_atlas.save(out_dir / "atlas_boss_vs.png", optimize=True)
    impact_img.save(out_dir / "impact_crimson_slam.png", optimize=True)

    preview = build_preview_sheet(walker_walk, walker_atk, boss_intro, boss_slam, impact)
    preview.save(out_dir / "preview_vertical_slice_sheet.png", optimize=True)

    manifest = {
        "schemaVersion": 1,
        "topic": "A-007-vertical-slice",
        "texelDensityPxPerStud": 12,
        "gutterPx": 1,
        "resampleMode": "Pixelated",
        "totalFrames": 23,
        "assets": {
            "mob_walker": {
                "file": "atlas_walker_vs.png",
                "atlasSize": [512, 128],
                "cellSize": [48, 48],
                "groundBaselineY": 45,
                "animations": {
                    "Walk": {"fps": 10, "loop": True, "flipXAllowed": True, "frames": walker_rects[0]},
                    "Attack": {"fps": 12, "loop": False, "flipXAllowed": True, "frames": walker_rects[1]},
                },
            },
            "mob_boss_crimson_warden": {
                "file": "atlas_boss_vs.png",
                "atlasSize": [1024, 512],
                "cellSize": [128, 128],
                "groundBaselineY": 122,
                "animations": {
                    "IntroSlam": {
                        "fps": 12,
                        "loop": False,
                        "flipXAllowed": False,
                        "syncNote": "Plays across 0.4-0.9s of 1.8s server-synced Boss Entrance at (0, 1, -34)",
                        "frames": boss_rects[0],
                    },
                    "CrimsonSlam": {
                        "fps": 10,
                        "loop": False,
                        "flipXAllowed": True,
                        "syncNote": "Hold F1 for 1.1s / Phase 2 0.9s telegraph; F3 triggers damage + 40-60ms local hitstop",
                        "frames": boss_rects[1],
                    },
                },
            },
            "impact_crimson_slam": {
                "file": "impact_crimson_slam.png",
                "atlasSize": [128, 128],
                "cellSize": [128, 128],
                "durationSec": 0.05,
                "reduceFlashesSafe": True,
                "note": "Local burst around Boss only; disable when ReduceFlashes is enabled",
            },
        },
    }
    (out_dir / "atlas_manifest.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")

    # ---------- Automated Pixel Integrity & Proportion Checks ----------
    def check_collection(name: str, frames: list[PixelCanvas], w: int, h: int, expected_colors: set[RGBA]) -> None:
        for i, fr in enumerate(frames):
            img = fr.to_image()
            data = img.load()
            for y in range(h):
                for x in range(w):
                    assert data[x, y] in expected_colors, f"{name} F{i} stray color {data[x, y]} at ({x},{y})"
            bb = bbox_opaque(img)
            assert bb is not None, f"{name} F{i} empty"
            bh = bb[3] - bb[1] + 1
            clipped = bb[0] <= 1 or bb[1] <= 1 or bb[2] >= w - 2 or bb[3] >= h - 2
            flag = " [EDGE!]" if clipped else ""
            print(f"  {name:18s} F{i} | bbox=({bb[0]:3d},{bb[1]:3d})-({bb[2]:3d},{bb[3]:3d}) | h={bh:3d}px | w={bb[2]-bb[0]+1:3d}px{flag}")

    print("=== Automated Frame Bounds & Palette Checks ===")
    check_collection("Walker Walk", walker_walk, 48, 48, ALLOWED_COLORS)
    check_collection("Walker Attack", walker_atk, 48, 48, ALLOWED_COLORS)
    check_collection("Boss IntroSlam", boss_intro, 128, 128, ALLOWED_COLORS)
    check_collection("Boss CrimsonSlam", boss_slam, 128, 128, ALLOWED_COLORS)
    check_collection("Impact Frame", [impact], 128, 128, ALLOWED_COLORS)

    # Verify 1px transparent gutters around every cell in both atlases
    for fname, atlas_img, cw, ch, n_cols, n_rows in (
        ("atlas_walker_vs.png", walker_atlas, 48, 48, 6, 2),
        ("atlas_boss_vs.png", boss_atlas, 128, 128, 6, 2),
    ):
        px = atlas_img.load()
        sw, sh = cw + 2, ch + 2
        for r in range(n_rows):
            for c_i in range(n_cols):
                x0, y0 = c_i * sw, r * sh
                for x in range(x0, x0 + sw):
                    assert px[x, y0][3] == 0, f"{fname} gutter top bleed ({x},{y0})"
                    assert px[x, y0 + sh - 1][3] == 0, f"{fname} gutter bottom bleed ({x},{y0 + sh - 1})"
                for y in range(y0, y0 + sh):
                    assert px[x0, y][3] == 0, f"{fname} gutter left bleed ({x0},{y})"
                    assert px[x0 + sw - 1, y][3] == 0, f"{fname} gutter right bleed ({x0 + sw - 1},{y})"

    print("\nALL CHECKS PASSED: 23 frames, 0 gutter bleed, 0 stray anti-aliased pixels.")
    print(f"Walker atlas: {walker_atlas.size}, Boss atlas: {boss_atlas.size}, Impact: {impact_img.size}")


if __name__ == "__main__":
    main()
