#!/usr/bin/env python3
"""Blank what no triangle uses on a baked pet's sheets, a few pixels away from the skin. The picture on the animal is the same; the files are a lot smaller.

Usage: python3 tools/trim_sheets.py BAKE_DIR PET_DIR [size of colour and ink2] [size of ink]
Reads BAKE_DIR/pet.bin + pet.json and its sheets, writes the pet's six sheets into PET_DIR.
"""
import json, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

src, dst = sys.argv[1:3]
small, big = (int(v) for v in (sys.argv[3:5] + ["1024", "2048"])[:2]) if len(sys.argv) > 4 else (1024, 2048)
raw = open(src + "/pet.bin", "rb").read()
at = 0
for s in json.load(open(src + "/pet.json"))["surfaces"]:
    n, f = s["nv"], s["nf"]
    uv = np.frombuffer(raw, "<f4", n * 2, at + n * 40).reshape(-1, 2)
    tri = np.frombuffer(raw, "<i4", f * 3, at + n * (12 + 12 + 16 + 8 + 16 + 16 + 16)).reshape(-1, 3)
    at += n * 96 + f * 12
    if s["name"] not in ("body", "head"):
        continue
    k = 0 if s["name"] == "body" else 1
    m = Image.new("L", (2048, 2048), 0)
    d = ImageDraw.Draw(m)
    for t in tri:
        d.polygon([tuple(uv[i] * 2048) for i in t], fill=255, outline=255)
    near = m.filter(ImageFilter.MaxFilter(33))                     # 16 pixels of skin colour past every edge, for the smaller mip levels
    for name, size, blank in (("color", small, (96, 64, 48)), ("ink", big, (0, 255, 128, 255)), ("ink2", small, (0, 0, 0, 0))):
        im = Image.open("%s/pet_%d_%s.png" % (src, k, name))
        keep = near.resize(im.size)
        im = Image.composite(im, Image.new(im.mode, im.size, blank), keep)
        im.resize((size, size), Image.LANCZOS).save("%s/pet_%d_%s.png" % (dst, k, name), optimize=True)
    print("%s sheets: %d%% of the square is skin" % (s["name"], 100 * np.asarray(m).mean() / 255))
