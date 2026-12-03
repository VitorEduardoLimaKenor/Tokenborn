"""Removes a flat, light background from a character painting (PIL only).

Fills the background from every border pixel (flood fill with a color tolerance),
turns it transparent, softens the edge and trims the empty margin.

Usage (repository root):
    python3 tools/remove_flat_background.py INPUT OUTPUT [--tolerance 42] [--height 900]
"""
import argparse

from PIL import Image, ImageChops, ImageDraw, ImageFilter

MAGIC = (255, 0, 254)


def remove_background(img: Image.Image, tolerance: int, pocket_tolerance: int = 0) -> Image.Image:
    """pocket_tolerance > 0 also clears background trapped inside the figure (between an arm
    and the body, for instance): flat areas within that distance of the border color."""
    rgb = img.convert("RGB")
    w, h = rgb.size
    filled = rgb.copy()
    # Seed the fill along the whole border so separate background pockets at the edges are caught.
    step = max(1, min(w, h) // 64)
    seeds = [(x, 0) for x in range(0, w, step)] + [(x, h - 1) for x in range(0, w, step)]
    seeds += [(0, y) for y in range(0, h, step)] + [(w - 1, y) for y in range(0, h, step)]
    for seed in seeds:
        if filled.getpixel(seed) != MAGIC:
            ImageDraw.floodfill(filled, seed, MAGIC, thresh=tolerance)

    if pocket_tolerance:
        bg = rgb.getpixel((2, 2))
        px = filled.load()
        for y in range(0, h, 4):
            for x in range(0, w, 4):
                p = px[x, y]
                if p != MAGIC and max(abs(p[i] - bg[i]) for i in range(3)) <= pocket_tolerance:
                    ImageDraw.floodfill(filled, (x, y), MAGIC, thresh=pocket_tolerance)

    # Mask: 255 where the subject is.
    magic_layer = Image.new("RGB", (w, h), MAGIC)
    diff = ImageChops.difference(filled, magic_layer).convert("L")
    mask = diff.point(lambda v: 255 if v > 0 else 0)
    # Close small holes on the edge, then feather it.
    mask = mask.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(1.2))

    out = rgb.convert("RGBA")
    out.putalpha(mask)
    return out


def trim(img: Image.Image, margin: int) -> Image.Image:
    box = img.getchannel("A").point(lambda v: 255 if v > 24 else 0).getbbox()
    if not box:
        return img
    x0, y0, x1, y1 = box
    return img.crop((max(0, x0 - margin), max(0, y0 - margin),
                     min(img.width, x1 + margin), min(img.height, y1 + margin)))


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("input")
    ap.add_argument("output")
    ap.add_argument("--tolerance", type=int, default=42)
    ap.add_argument("--height", type=int, default=0, help="resize to this height (0 = keep)")
    args = ap.parse_args()

    img = trim(remove_background(Image.open(args.input), args.tolerance), margin=8)
    if args.height and img.height != args.height:
        scale = args.height / img.height
        img = img.resize((round(img.width * scale), args.height), Image.LANCZOS)
    img.save(args.output)
    print(f"ok {args.output} {img.size}")


if __name__ == "__main__":
    main()


def keep_main_blob(img: Image.Image, seed=None) -> Image.Image:
    """Drops loose specks: keeps only the opaque area connected to `seed` (default: center)."""
    alpha = img.getchannel("A")
    solid = alpha.point(lambda v: 255 if v > 40 else 0)
    seed = seed or (img.width // 2, img.height // 2)
    ImageDraw.floodfill(solid, seed, 128)
    main = solid.point(lambda v: 255 if v == 128 else 0).filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(1))
    img = img.copy()
    img.putalpha(ImageChops.multiply(alpha, main))
    return img
