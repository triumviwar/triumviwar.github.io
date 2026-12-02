#!/usr/bin/env python3
"""Contact sheet of the build box pictures (tools/shot_clockwork_build_box.gd): each <kind>.png's middle band, one under
another, into <dir>/contact_sheet.png.   python3 tools/clockwork/build_box_sheet.py docs/shots/clockwork_build_box"""
import os
import sys

from PIL import Image

d = sys.argv[1]
names = sorted(f for f in os.listdir(d) if f.endswith(".png") and f != "contact_sheet.png")
bands = []
for n in names:
    im = Image.open(os.path.join(d, n)).convert("RGB")
    if im.height > 400:          # (a full 1280x720 shot; the committed ones are already cut to the band)
        im = im.crop((0, im.height // 2 - 190, im.width, im.height // 2 + 170))
    bands.append(im)
sheet = Image.new("RGB", (bands[0].width, sum(b.height for b in bands)))
y = 0
for b in bands:
    sheet.paste(b, (0, y))
    y += b.height
sheet = sheet.resize((sheet.width // 2, sheet.height // 2), Image.LANCZOS)
sheet.quantize(256).save(os.path.join(d, "contact_sheet.png"), optimize=True)
print("contact sheet", sheet.size, "from", len(names))
