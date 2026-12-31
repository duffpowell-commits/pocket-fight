#!/usr/bin/env python3
"""Draws the game's name (assets/art/logo.png): two inked words in tattoo dots, joined with gold, like the pets.
Usage: python3 tools/make_logo.py   (needs Pillow and numpy; font: assets/fonts/londrina, OFL)"""
import math, os, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
S = 4
W, H = 720 * S, 200 * S
INK = (0x2F, 0x24, 0x2F)
font = ImageFont.truetype(f"{ROOT}/assets/fonts/londrina/LondrinaSolid-Black.ttf", 150 * S)
gap, x0 = 20 * S, 22 * S
wide = int(font.getlength("Wild"))


def word(text, x):
    m = Image.new("L", (W, H), 0)
    ImageDraw.Draw(m).text((x, 2 * S), text, font=font, fill=255)
    return np.array(m) > 127


def grow(m, r, dx=0, dy=0):
    q = np.array(Image.fromarray((m * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(r))) > 20
    return np.roll(np.roll(q, dy, 0), dx, 1)


a, b = word("Wild", x0), word("made", x0 + wide + gap)
out = np.zeros((H, W, 4), np.uint8)
out[grow(a | b, 5 * S) | grow(a | b, 5 * S, 2 * S, 5 * S)] = (*INK, 255)
yy, xx = np.mgrid[0:H, 0:W]
top, bot = np.where((a | b).any(1))[0][[0, -1]]


def paint(m, hi, lo, dot):
    t = (yy - top) / (bot - top)
    cut = 0.60 + 0.035 * np.sin(xx / (23 * S)) + 0.02 * np.sin(xx / (9 * S) + 1)
    for c in range(3):
        out[..., c] = np.where(m, np.where(t < cut, hi[c], lo[c]), out[..., c])
    out[..., 3] = np.where(m, 255, out[..., 3])
    st = 7 * S
    for j, y in enumerate(range(top, bot + st, int(st * 0.87))):
        k = ((y - top) / (bot - top) - 0.42) / 0.58
        if k <= 0:
            continue
        r = (0.5 + 2.6 * k) * S
        for x in range(st // 2 if j % 2 else 0, W, st):
            x1, x2, y1, y2 = max(0, int(x - r - 1)), int(x + r + 2), int(y - r - 1), int(y + r + 2)
            on = ((xx[y1:y2, x1:x2] - x) ** 2 + (yy[y1:y2, x1:x2] - y) ** 2 < r * r) & m[y1:y2, x1:x2]
            out[y1:y2, x1:x2, :3][on] = dot


paint(a, (0xF2, 0x84, 0x34), (0xDD, 0x5A, 0x1E), (0x8E, 0x2F, 0x14))
paint(b, (0xFB, 0xEC, 0xCB), (0xEF, 0xCF, 0x98), (0xB9, 0x7F, 0x4C))
im = Image.fromarray(out)
d = ImageDraw.Draw(im)
random.seed(4)
seam, cracks, y = [], [], top - 8 * S
while y < bot + 12 * S:
    seam.append((x0 + wide + gap * 0.42 + random.uniform(-4, 4) * S, y))
    y += random.uniform(9, 15) * S
for p in seam[1:-1]:
    for side in (-1, 1):
        if random.random() < 0.6:
            q, ang = [p], random.uniform(-0.7, 0.7)
            for _ in range(3):
                ang += random.uniform(-0.5, 0.5)
                far = random.uniform(5, 11) * S
                q.append((q[-1][0] + side * math.cos(ang) * far, q[-1][1] + math.sin(ang) * far))
            cracks.append(q)
for w, c, cw, off in [(15, INK, 8, 0), (10, (0x81, 0x52, 0x19), 4.6, 0), (7.5, (0xDD, 0xA2, 0x3C), 3, 0), (2.4, (0xFF, 0xE7, 0xA2), 0, -1.2 * S)]:
    line = [(px + off, py + off) for px, py in seam]
    d.line(line, fill=(*c, 255), width=int(w * S), joint="curve")
    for px, py in line:
        d.ellipse([px - w * S / 2, py - w * S / 2, px + w * S / 2, py + w * S / 2], fill=(*c, 255))
    for q in cracks if cw else []:
        for i in range(3):
            d.line(q[i:i + 2], fill=(*c, 255), width=max(1, int(cw * (1 - 0.27 * i) * S)))
im = im.crop(im.getbbox())
im = im.resize((im.width // 2, im.height // 2), Image.LANCZOS)
im.save(f"{ROOT}/assets/art/logo.png")
print("LOGO", im.size)
