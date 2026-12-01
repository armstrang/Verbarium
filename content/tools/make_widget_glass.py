#!/usr/bin/env python3
"""Draws the rim of the widget's glass: res/drawable-xxhdpi/w_glass_rim.9.png.

A pane of glass catches the light along its edge, brightest at the upper left and fading round to the lower right
(the look of Apple's Liquid Glass). A shape drawable cannot stroke an edge with a gradient, so the rim is a nine-patch
drawn here by code, like the kingdoms' arms; never edit the PNG by hand (Josh's decision, 1 Dec 2026). The brightness
follows the edge's outward normal only, so it stays even along each straight side and the nine-patch can stretch it
to any widget size. Drawn at xxhdpi (3 px a dp) for corners of 26 dp, the radius of w_glass_fill.xml.

    python3 content/tools/make_widget_glass.py      (Pillow, numpy)
"""
import pathlib

import numpy as np
from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT = ROOT / 'mobile/android/app/src/main/res/drawable-xxhdpi/w_glass_rim.9.png'

DP = 3                  # xxhdpi
RADIUS = 26 * DP        # the glass's corner
RIM = 1.5 * DP          # the bright line
GLOW = 4 * DP           # the light that bleeds inward from it
CORNER = RADIUS + 2     # the part of each side that does not stretch
MID = 4                 # the part that stretches
SS = 4                  # supersampling
LIGHT = np.array([-1.0, -1.0]) / np.sqrt(2)   # where the light comes from: the upper left


def rim(size: int) -> np.ndarray:
    n = size * SS
    c = (np.arange(n) + 0.5) / SS
    x, y = np.meshgrid(c, c)
    r = RADIUS
    # the nearest point on the corners' centres: the rounded rectangle as a distance field
    cx = np.clip(x, r, size - r)
    cy = np.clip(y, r, size - r)
    dx, dy = x - cx, y - cy
    dist = np.hypot(dx, dy)
    corner = (dx != 0) & (dy != 0)
    inside_d = np.where(corner, r - dist, np.minimum.reduce([x, y, size - x, size - y]))
    # the outward normal: from the corner's centre, or straight out of the nearest side
    side = np.argmin(np.stack([x, y, size - x, size - y]), axis=0)
    nx = np.where(corner, dx / np.maximum(dist, 1e-9), np.select([side == 0, side == 2], [-1.0, 1.0], 0.0))
    ny = np.where(corner, dy / np.maximum(dist, 1e-9), np.select([side == 1, side == 3], [-1.0, 1.0], 0.0))
    lit = np.clip(0.5 + 0.5 * (nx * LIGHT[0] + ny * LIGHT[1]), 0, 1)
    line = (inside_d >= 0) & (inside_d <= RIM)
    alpha = np.where(line, 0.14 + 0.74 * lit ** 1.6, 0.0)
    glow = (inside_d > RIM) & (inside_d < RIM + GLOW)
    alpha = np.where(glow, 0.22 * lit ** 3 * (1 - (inside_d - RIM) / GLOW) ** 2, alpha)
    alpha = np.where(inside_d < 0, 0.0, alpha)
    return alpha.reshape(size, SS, size, SS).mean(axis=(1, 3))


def main() -> None:
    size = 2 * CORNER + MID
    a = rim(size)
    img = np.zeros((size + 2, size + 2, 4), np.uint8)
    img[1:-1, 1:-1, :3] = 255
    img[1:-1, 1:-1, 3] = np.round(a * 255).astype(np.uint8)
    # the nine-patch marks: stretch the middle, both ways
    img[0, 1 + CORNER:1 + CORNER + MID] = (0, 0, 0, 255)
    img[1 + CORNER:1 + CORNER + MID, 0] = (0, 0, 0, 255)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(img, 'RGBA').save(OUT, optimize=True)
    print(OUT.relative_to(ROOT), img.shape[1], 'x', img.shape[0])


if __name__ == '__main__':
    main()
