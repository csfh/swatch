#!/usr/bin/env python3
# Draws the two textures Swatch.UI's soft shadow is made of (UIKit.lua's UI.Shadow), into src/Media/Textures:
#   Swatch-ShadowCorner.tga   the top-left corner: the frame's corner is at its bottom right
#   Swatch-ShadowEdge.tga     the top side: the frame's edge is along its bottom
# 32x32, white with an alpha that falls away from the frame as (1 - t)^2, t the distance over 32: the corner's falloff
# is round, and along its sides it is the same as the edge's, so the pieces meet without a seam. UI.Shadow tints them
# black and turns them (texture coordinates) for the other corners and sides.
#   python3 tools/make_shadows.py        (from the repository root)
import math
import os
import struct

N = 32
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "src", "Media", "Textures")


def falloff(t):
    t = min(max(t, 0.0), 1.0)
    return (1.0 - t) ** 2


def write(name, alpha):  # alpha(x, y) with y counted from the top
    rows = []
    for y in range(N):
        row = b""
        for x in range(N):
            a = int(round(255 * alpha(x, y)))
            row += bytes((255, 255, 255, a))  # B, G, R, A
        rows.append(row)
    header = struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, N, N, 32, 8)  # uncompressed, bottom-left origin
    with open(os.path.join(OUT, name), "wb") as f:
        f.write(header)
        for row in reversed(rows):  # the bottom row first
            f.write(row)


def corner(x, y):
    dx, dy = N - (x + 0.5), N - (y + 0.5)
    return falloff(math.sqrt(dx * dx + dy * dy) / N)


def edge(_x, y):
    return falloff((N - (y + 0.5)) / N)


write("Swatch-ShadowCorner.tga", corner)
write("Swatch-ShadowEdge.tga", edge)
