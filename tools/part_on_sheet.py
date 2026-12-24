#!/usr/bin/env python3
"""Paint a part (wings) onto a free square of the pet's own sheet, so the part costs no texture of its own.

Usage: python3 tools/part_on_sheet.py SHEET.png PART_color.png X Y SIZE
Prints the Rect2 for `room` in the part's .res (scripts/pet_part.gd). Pick a square no triangle of the pet uses, with a
few pixels to spare all round: the part's colours are carried out to the edge of it so smaller mip levels don't bleed.
"""
import sys
from PIL import Image

sheet, part = sys.argv[1:3]
x, y, n = map(int, sys.argv[3:6])
im = Image.open(sheet).convert("RGB")
im.paste(Image.open(part).convert("RGB").resize((n, n), Image.LANCZOS), (x, y))
im.save(sheet, optimize=True)
w, h = im.size
print("room = Rect2(%.8f, %.8f, %.8f, %.8f)" % (x / w, y / h, n / w, n / h))
