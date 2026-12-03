"""Builds the provisional battle background from the battle concept art: removes the two
painted characters (fills them with the surrounding fog and the grass of the clean middle),
keeps the top bars area (covered by the game HUD) and crops off the painted action panel.

Usage (repository root):  python3 tools/make_battle_background.py
"""
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageOps

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "docs" / "arte-conceitual" / "batalha.png"
OUT = ROOT / "game" / "assets" / "backgrounds" / "battle" / "babbagem.jpg"


def diffuse_fill(img, mask):
    """Push-pull fill: averages the known pixels down to a tiny image (where everything is
    known), then brings the colors back up, keeping known pixels and filling the holes."""
    known = ImageOps.invert(mask)
    levels = []
    premult = ImageChops.multiply(img, known.convert("RGB"))
    weight = known
    while min(premult.size) > 4:
        levels.append((premult, weight))
        size = (max(1, premult.width // 2), max(1, premult.height // 2))
        premult = premult.resize(size, Image.BOX)
        weight = weight.resize(size, Image.BOX)
    # Coarsest level: normalize.
    p, w = premult.load(), weight.load()
    color = Image.new("RGB", premult.size)
    c = color.load()
    for y in range(premult.height):
        for x in range(premult.width):
            k = 255.0 / max(w[x, y], 1)
            c[x, y] = tuple(min(255, int(v * k)) for v in p[x, y])
    # Back up: known part + (1 - weight) * upsampled color.
    for premult, weight in reversed(levels):
        up = color.resize(premult.size, Image.BILINEAR)
        color = ImageChops.add(premult, ImageChops.multiply(up, ImageOps.invert(weight).convert("RGB")))
    return color


def main():
    im = Image.open(SRC).convert("RGB").crop((0, 0, 1376, 596))
    mask = Image.new("L", im.size, 0)
    d = ImageDraw.Draw(mask)
    d.polygon([(150, 560), (165, 330), (250, 220), (300, 130), (500, 130), (520, 240), (640, 470), (600, 565)], fill=255)
    d.rectangle((300, 140, 500, 300), fill=255)   # the floating runes
    d.polygon([(895, 565), (905, 290), (1000, 270), (1150, 290), (1175, 565)], fill=255)
    mask = mask.filter(ImageFilter.MaxFilter(9))
    filled = diffuse_fill(im, mask).filter(ImageFilter.GaussianBlur(2))
    # Lean the fill toward the fog color: it reads as a patch of mist, not a dark blot.
    fog = Image.new("RGB", im.size, (128, 156, 158))
    fog_amount = Image.linear_gradient("L").resize(im.size).point(lambda v: int(170 - v * 0.45))
    filled = Image.composite(fog, filled, fog_amount)

    # Grass texture on the ground band, from the clean middle (mirrored to avoid repeats).
    tile = im.crop((640, 386, 880, 596))
    grass = Image.new("RGB", im.size)
    x = 0
    flip = False
    while x < im.width:
        grass.paste(ImageOps.mirror(tile) if flip else tile, (x, 386))
        x += tile.width
        flip = not flip
    band = Image.new("L", im.size, 0)
    ImageDraw.Draw(band).rectangle((0, 450, im.width, 596), fill=255)
    band = band.filter(ImageFilter.GaussianBlur(25))
    ground_mask = Image.composite(band, Image.new("L", im.size, 0), mask.filter(ImageFilter.GaussianBlur(10)))
    filled = Image.composite(grass, filled, ground_mask)

    soft = mask.filter(ImageFilter.GaussianBlur(6))
    out = Image.composite(filled, im, soft)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    out.save(OUT, quality=90)
    print("ok", OUT)


if __name__ == "__main__":
    main()
