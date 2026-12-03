"""Generates the UI frame textures (dark brushed metal, chamfered corners, engraved
inner line, cyan accents) used as 9-slice StyleBoxTextures in Godot.

Run from the repository root:  python3 tools/generate_ui_frames.py
Output: game/assets/ui/*.png
"""
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parent.parent / "game" / "assets" / "ui"
SS = 4  # supersampling factor

CYAN = (63, 240, 224)
MAGENTA = (255, 61, 139)
STEEL = (96, 116, 132)
STEEL_DARK = (44, 58, 70)
EDGE = (6, 9, 12)


def chamfer_poly(x0, y0, x1, y1, c):
    return [(x0 + c, y0), (x1 - c, y0), (x1, y0 + c), (x1, y1 - c),
            (x1 - c, y1), (x0 + c, y1), (x0, y1 - c), (x0, y0 + c)]


def metal_fill(w, h, top, bottom, seed):
    """Vertical gradient with brushed-metal streaks and fine grain."""
    rnd = random.Random(seed)
    img = Image.new("RGB", (w, h))
    px = img.load()
    streaks = [rnd.uniform(-6, 6) for _ in range(h)]
    for y in range(h):
        t = y / max(h - 1, 1)
        base = [top[i] + (bottom[i] - top[i]) * t for i in range(3)]
        for x in range(w):
            g = streaks[y] + rnd.uniform(-5, 5)
            px[x, y] = tuple(int(max(0, min(255, c + g))) for c in base)
    return img.filter(ImageFilter.GaussianBlur(0.6))


def diamond(draw, cx, cy, r, fill, outline=None):
    draw.polygon([(cx, cy - r), (cx + r, cy), (cx, cy + r), (cx - r, cy)], fill=fill, outline=outline)


def plate(w, h, chamfer, top, bottom, line, gem=None, glow=None, inset=False, seed=1, studs=True):
    W, H, C = w * SS, h * SS, chamfer * SS
    pad = 0
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    shape = chamfer_poly(pad, pad, W - 1 - pad, H - 1 - pad, C)

    mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask).polygon(shape, fill=255)
    fill = metal_fill(W // 2, H // 2, top, bottom, seed).resize((W, H), Image.BICUBIC)
    img.paste(fill, (0, 0), mask)

    d = ImageDraw.Draw(img)
    s = SS
    # Bevel: light top/left edge, dark bottom/right edge (inverted when inset).
    hi, lo = (STEEL + (200,)), (EDGE + (255,))
    if inset:
        hi, lo = lo, (STEEL_DARK + (200,))
    d.line([shape[7], shape[0], shape[1]], fill=hi, width=2 * s)
    d.line([shape[1], shape[2], shape[3]], fill=lo, width=2 * s)
    d.line([shape[3], shape[4], shape[5], shape[6]], fill=lo, width=2 * s)
    d.line([shape[6], shape[7]], fill=hi, width=2 * s)
    d.polygon(shape, outline=EDGE + (255,), width=s)

    # Engraved inner line, optionally glowing.
    m = 5 * s
    inner = chamfer_poly(m, m, W - 1 - m, H - 1 - m, max(C - 2 * s, s))
    if glow:
        g = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        ImageDraw.Draw(g).polygon(inner, outline=glow + (210,), width=3 * s)
        g = g.filter(ImageFilter.GaussianBlur(3 * s))
        img.alpha_composite(g)
    d.polygon(inner, outline=line + (255,), width=s)

    # Corner studs: small diamonds inside each chamfered corner.
    if studs:
        r = 2.2 * s
        off = m + C * 0.55
        for cx, cy in [(off, off), (W - off, off), (off, H - off), (W - off, H - off)]:
            diamond(d, cx, cy, r, fill=(gem or STEEL) + (255,), outline=EDGE + (255,))
    return img.resize((w, h), Image.LANCZOS)


def save(img, name):
    OUT.mkdir(parents=True, exist_ok=True)
    img.save(OUT / name)
    print("ok", name, img.size)


def main():
    dark_top, dark_bot = (30, 40, 50), (14, 20, 27)
    teal_top, teal_bot = (18, 58, 62), (8, 30, 34)

    # Panels (128x128, texture margins 30).
    save(plate(128, 128, 12, (22, 31, 40), (10, 15, 21), STEEL_DARK, seed=3), "panel.png")
    save(plate(128, 128, 12, (22, 31, 40), (10, 15, 21), (40, 150, 142), gem=CYAN, glow=CYAN, seed=4), "panel_glow.png")

    # Buttons (128x48, texture margins 16).
    save(plate(128, 48, 9, dark_top, dark_bot, STEEL_DARK, seed=5), "button.png")
    save(plate(128, 48, 9, (36, 50, 62), (18, 26, 34), CYAN, gem=CYAN, glow=CYAN, seed=6), "button_hover.png")
    save(plate(128, 48, 9, (12, 18, 24), (24, 34, 44), CYAN, gem=CYAN, glow=CYAN, inset=True, seed=7), "button_pressed.png")
    save(plate(128, 48, 9, (20, 25, 30), (12, 15, 19), (34, 42, 50), seed=8), "button_disabled.png")
    save(plate(128, 48, 9, teal_top, teal_bot, (60, 200, 190), gem=CYAN, glow=CYAN, seed=9), "button_primary.png")
    save(plate(128, 48, 9, (24, 80, 84), (10, 42, 46), (150, 255, 245), gem=(200, 255, 250), glow=CYAN, seed=10), "button_primary_hover.png")
    save(plate(128, 48, 9, (36, 50, 62), (18, 26, 34), MAGENTA, gem=MAGENTA, glow=MAGENTA, seed=11), "button_danger_hover.png")

    # Chips for appearance options (96x40, margins 12), no studs.
    save(plate(96, 40, 7, dark_top, dark_bot, STEEL_DARK, seed=12, studs=False), "chip.png")
    save(plate(96, 40, 7, (14, 46, 50), (8, 26, 30), CYAN, glow=CYAN, seed=13, studs=False), "chip_selected.png")

    # Text field: inset plate.
    save(plate(96, 48, 7, (6, 10, 14), (14, 20, 27), STEEL_DARK, inset=True, seed=14, studs=False), "field.png")
    save(plate(96, 48, 7, (6, 10, 14), (14, 20, 27), CYAN, glow=CYAN, inset=True, seed=15, studs=False), "field_focus.png")


if __name__ == "__main__":
    main()
