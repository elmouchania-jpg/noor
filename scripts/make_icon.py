#!/usr/bin/env python3
"""Tekent het Noor app-icoon (1024x1024) met alleen Pillow.

Gebruikt door de GitHub Actions-build en lokaal:
    python3 scripts/make_icon.py
"""

import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

S = 1024
SS = 2  # supersampling voor gladde randen
N = S * SS
OUT = Path(__file__).resolve().parent.parent / "Noor/Assets.xcassets/AppIcon.appiconset/AppIcon.png"


def lerp(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(3))


def gradient(size, top, bottom):
    img = Image.new("RGB", (1, size))
    px = img.load()
    for y in range(size):
        px[0, y] = lerp(top, bottom, y / (size - 1))
    return img.resize((size, size))


def main():
    # Achtergrond: donker smaragdgroen met lichte gloed linksboven.
    bg = gradient(N, (28, 92, 76), (12, 52, 44)).convert("RGBA")

    glow = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse((-N * 0.25, -N * 0.35, N * 0.75, N * 0.55), fill=(60, 140, 115, 90))
    glow = glow.filter(ImageFilter.GaussianBlur(120 * SS))
    bg = Image.alpha_composite(bg, glow)

    # Islamitische sterrenlijn (subtiel).
    pat = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    pd = ImageDraw.Draw(pat)
    cx, cy = N // 2, int(N * 0.52)
    for radius in (int(N * 0.36), int(N * 0.24)):
        for rot in (0, 45):
            corners = []
            for i in range(4):
                ang = math.radians(rot + 45 + i * 90)
                corners.append((cx + radius * math.sqrt(2) * math.cos(ang), cy + radius * math.sqrt(2) * math.sin(ang)))
            pd.polygon(corners, outline=(64, 150, 124, 70), width=10 * SS)
    pat = pat.filter(ImageFilter.GaussianBlur(1 * SS))
    bg = Image.alpha_composite(bg, pat)

    # Goudgradient voor maansikkel, wijzer en ster.
    gold = gradient(N, (249, 231, 166), (201, 146, 60)).convert("RGBA")

    # Maansikkel: grote cirkel min verschoven cirkel.
    mask = Image.new("L", (N, N), 0)
    md = ImageDraw.Draw(mask)
    ocx, ocy, orad = N * 0.495, N * 0.505, N * 0.275
    ccx, ccy, crad = N * 0.600, N * 0.455, N * 0.250
    md.ellipse((ocx - orad, ocy - orad, ocx + orad, ocy + orad), fill=255)
    md.ellipse((ccx - crad, ccy - crad, ccx + crad, ccy + crad), fill=0)
    crescent = Image.composite(gold, Image.new("RGBA", (N, N), (0, 0, 0, 0)), mask)

    # Zachte slagschaduw onder de maansikkel.
    shadow = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    shadow.paste((0, 0, 0, 110), (0, 0), mask)
    shadow = shadow.filter(ImageFilter.GaussianBlur(14 * SS))
    bg = Image.alpha_composite(bg, shadow)
    bg = Image.alpha_composite(bg, crescent)

    # Klokwijzer en ster als extra goudlaag.
    extra_mask = Image.new("L", (N, N), 0)
    ed = ImageDraw.Draw(extra_mask)

    hx, hy = N * 0.505, N * 0.505
    tip = (N * 0.685, N * 0.330)
    dx, dy = tip[0] - hx, tip[1] - hy
    length = math.hypot(dx, dy)
    nx, ny = -dy / length, dx / length
    w0, w1 = N * 0.016, N * 0.001
    ed.polygon([
        (hx + nx * w0, hy + ny * w0),
        (tip[0] + nx * w1, tip[1] + ny * w1),
        (tip[0] - nx * w1, tip[1] - ny * w1),
        (hx - nx * w0, hy - ny * w0),
    ], fill=255)
    hr = N * 0.028
    ed.ellipse((hx - hr, hy - hr, hx + hr, hy + hr), fill=255)

    sx, sy, sr = N * 0.705, N * 0.500, N * 0.060
    star = []
    for i in range(8):
        ang = math.radians(-90 + i * 45)
        rr = sr if i % 2 == 0 else sr * 0.24
        star.append((sx + rr * math.cos(ang), sy + rr * math.sin(ang)))
    ed.polygon(star, fill=255)

    extra = Image.composite(gold, Image.new("RGBA", (N, N), (0, 0, 0, 0)), extra_mask)
    bg = Image.alpha_composite(bg, extra)

    out = bg.convert("RGB").resize((S, S), Image.LANCZOS)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    out.save(OUT, "PNG", optimize=True)
    print(f"Wrote {OUT} ({OUT.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
