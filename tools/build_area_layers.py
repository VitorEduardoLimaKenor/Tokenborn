"""Builds the layered art of an explorable area from its painting and its data file.

Reads game/data/areas/<id>.json and the painting in "source", then writes to "layers_dir":
  ground.png        the painting with the NPCs painted out (they become separate sprites)
  props/<id>.png    each prop cut out by its polygon (drawn over the player when the
                    player walks behind it: that gives the scene depth)
  npcs/<id>.png     each NPC cut out by its polygon
Each cut-out is cropped to the polygon's bounding box: Godot places it with the same math.

Usage (repository root):  python3 tools/build_area_layers.py babbagem
"""
import json
import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageOps

ROOT = Path(__file__).resolve().parent.parent


def bbox(poly):
    xs = [p[0] for p in poly]
    ys = [p[1] for p in poly]
    return math.floor(min(xs)), math.floor(min(ys)), math.ceil(max(xs)), math.ceil(max(ys))


def poly_mask(size, poly, feather=0.8, grow=0):
    mask = Image.new("L", size, 0)
    ImageDraw.Draw(mask).polygon([tuple(p) for p in poly], fill=255)
    if grow:
        mask = mask.filter(ImageFilter.MaxFilter(grow * 2 + 1))
    if feather:
        mask = mask.filter(ImageFilter.GaussianBlur(feather))
    return mask


def cut(img, poly):
    x0, y0, x1, y1 = bbox(poly)
    mask = poly_mask(img.size, poly).crop((x0, y0, x1, y1))
    piece = img.crop((x0, y0, x1, y1)).convert("RGBA")
    piece.putalpha(mask)
    return piece


def paint_out(img, poly, seed):
    """Fills the polygon (slightly grown) by blending, row by row, the colors found just
    left and right of it. Works well for upright figures on ground/walls."""
    rnd = random.Random(seed)
    hard = poly_mask(img.size, poly, feather=0, grow=1)
    x0, y0, x1, y1 = bbox(poly)
    x0, y0, x1, y1 = x0 - 6, y0 - 6, x1 + 6, y1 + 6
    filled = img.copy()
    src = img.load()
    dst = filled.load()
    m = hard.load()
    for y in range(max(y0, 0), min(y1, img.height)):
        xs = [x for x in range(max(x0, 0), min(x1, img.width)) if m[x, y] > 0]
        if not xs:
            continue
        left, right = max(min(xs) - 3, 0), min(max(xs) + 3, img.width - 1)

        def sample(x):
            pts = [src[min(max(x + dx, 0), img.width - 1), y] for dx in (-2, -1, 0)] if x == left else \
                  [src[min(max(x + dx, 0), img.width - 1), y] for dx in (0, 1, 2)]
            return [sum(p[i] for p in pts) / 3 for i in range(3)]

        lc, rc = sample(left), sample(right)
        for x in xs:
            t = (x - left) / max(right - left, 1)
            n = rnd.uniform(-6, 6)
            dst[x, y] = tuple(int(max(0, min(255, lc[i] * (1 - t) + rc[i] * t + n))) for i in range(3))
    filled = filled.filter(ImageFilter.GaussianBlur(1.0))
    soft = poly_mask(img.size, poly, feather=1.5, grow=1)
    return Image.composite(filled, img, soft)


def push_pull_fill(img, mask):
    """Fills the white part of `mask` by spreading the surrounding colors smoothly."""
    known = ImageOps.invert(mask)
    levels = []
    premult = ImageChops.multiply(img, known.convert("RGB"))
    weight = known
    while min(premult.size) > 4:
        levels.append((premult, weight))
        size = (max(1, premult.width // 2), max(1, premult.height // 2))
        premult = premult.resize(size, Image.BOX)
        weight = weight.resize(size, Image.BOX)
    p, w = premult.load(), weight.load()
    color = Image.new("RGB", premult.size)
    c = color.load()
    for y in range(premult.height):
        for x in range(premult.width):
            k = 255.0 / max(w[x, y], 1)
            c[x, y] = tuple(min(255, int(v * k)) for v in p[x, y])
    for premult, weight in reversed(levels):
        up = color.resize(premult.size, Image.BILINEAR)
        color = ImageChops.add(premult, ImageChops.multiply(up, ImageOps.invert(weight).convert("RGB")))
    return color


def fill_with_texture(img, polys, texture_box):
    """Removes painted things: smooth fill from the surroundings + the fine texture
    (brush strokes, grass) of a clean patch of ground (`texture_box`), tiled."""
    mask = Image.new("L", img.size, 0)
    d = ImageDraw.Draw(mask)
    for poly in polys:
        d.polygon([tuple(p) for p in poly], fill=255)
    mask = mask.filter(ImageFilter.MaxFilter(7))
    smooth = push_pull_fill(img, mask)
    # Soft "brush" noise: blotches of a few pixels, a bit lighter/darker, no pattern.
    rnd = random.Random(7)
    noise = Image.new("L", (img.width // 6 + 1, img.height // 6 + 1))
    noise.putdata([128 + int(rnd.gauss(0, 6)) for _ in range(noise.width * noise.height)])
    noise = noise.resize(img.size, Image.BICUBIC).filter(ImageFilter.GaussianBlur(2.5))
    textured = ImageChops.add(smooth, Image.merge("RGB", (noise, noise, noise)), offset=-128)
    soft = mask.filter(ImageFilter.GaussianBlur(4))
    return Image.composite(textured, img, soft)


def main():
    area_id = sys.argv[1] if len(sys.argv) > 1 else "babbagem"
    data = json.loads((ROOT / "game" / "data" / "areas" / f"{area_id}.json").read_text(encoding="utf-8"))
    out_dir = ROOT / "game" / data["layers_dir"].replace("res://", "")
    (out_dir / "props").mkdir(parents=True, exist_ok=True)
    (out_dir / "npcs").mkdir(parents=True, exist_ok=True)

    painting = Image.open(ROOT / data["source"]).convert("RGB")

    for prop in data.get("props", []):
        cut(painting, prop["polygon"]).save(out_dir / "props" / f"{prop['id']}.png")
        print("prop", prop["id"])

    ground = painting
    # "paint_out": things painted into the picture that should not be there (e.g. papers
    # drawn too big for the characters): filled with the surrounding ground.
    if data.get("paint_out"):
        ground = fill_with_texture(ground, data["paint_out"], data.get("paint_out_texture", [40, 460, 190, 540]))
    for i, npc in enumerate(data.get("npcs", [])):
        if "polygon" not in npc:  # NPC added with its own art, nothing painted to remove
            continue
        cut(painting, npc["polygon"]).save(out_dir / "npcs" / f"{npc['id']}.png")
        ground = paint_out(ground, npc["polygon"], seed=i)
        print("npc", npc["id"])
    ground.save(out_dir / "ground.png")
    print("ground", ground.size)


if __name__ == "__main__":
    main()
