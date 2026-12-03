"""Makes the item icons by cutting details out of the painted sprites (same art style).

Each icon is a square crop with a soft round fade, or a shape mask (blade, staff),
saved as 128x128 PNG in game/assets/sprites/items/.

Usage (repository root):  python3 tools/make_item_icons.py
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
SPRITES = ROOT / "game" / "assets" / "sprites"
OUT = SPRITES / "items"
SIZE = 128

# icon id -> (source sprite, square crop box)   [soft round fade]
ROUND = {
    "bread": ("npcs/pascoal.png", (10, 195, 150, 335)),
    "pocket_calculator": ("npcs/pascoal.png", (145, 295, 245, 395)),
    "punched_cards": ("npcs/hollerina.png", (0, 215, 125, 340)),
    "spam_filter": ("npcs/hedra.png", (0, 70, 110, 180)),
    "blueprint": ("npcs/von_neumar.png", (0, 320, 120, 440)),
    "compass": ("npcs/von_neumar.png", (185, 355, 315, 485)),
    "lantern": ("npcs/elisa.png", (0, 175, 120, 315)),
    "clean_data": ("objects/crates.png", (110, 160, 320, 370)),
    "token_cloak": ("characters/lumen_blade.png", (95, 20, 355, 280)),
}


def round_fade(img):
    w, h = img.size
    mask = Image.new("L", (w, h), 0)
    m = int(min(w, h) * 0.06)
    ImageDraw.Draw(mask).ellipse((m, m, w - m, h - m), fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(min(w, h) * 0.06))
    alpha = Image.composite(img.getchannel("A"), Image.new("L", (w, h), 0), mask)
    img.putalpha(alpha)
    return img


def square(img):
    side = max(img.size)
    canvas = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    canvas.alpha_composite(img, ((side - img.width) // 2, (side - img.height) // 2))
    return canvas


def shape_cut(src, draw_mask):
    """Keeps only the pixels inside a drawn mask, then crops to it."""
    img = Image.open(SPRITES / src).convert("RGBA")
    mask = Image.new("L", img.size, 0)
    draw_mask(ImageDraw.Draw(mask))
    mask = mask.filter(ImageFilter.GaussianBlur(2))
    img.putalpha(Image.composite(img.getchannel("A"), Image.new("L", img.size, 0), mask))
    return img.crop(mask.getbbox())


def save(img, name):
    OUT.mkdir(parents=True, exist_ok=True)
    square(img).resize((SIZE, SIZE), Image.LANCZOS).save(OUT / f"{name}.png")
    print("ok", name)


def main():
    for name, (src, box) in ROUND.items():
        save(round_fade(Image.open(SPRITES / src).convert("RGBA").crop(box)), name)

    # Blade of light: the diagonal blade plus the hilt in the hand.
    save(shape_cut("characters/lumen_blade.png", lambda d: (
        d.line([(165, 300), (505, 515)], fill=255, width=46),
        d.ellipse((130, 262, 210, 342), fill=255))), "light_blade")
    # Data staff: the glowing orb and the top of the staff.
    save(shape_cut("characters/lumen_staff.png", lambda d: (
        d.ellipse((25, 0, 160, 135), fill=255),
        d.line([(92, 120), (118, 330)], fill=255, width=34))), "data_staff")


if __name__ == "__main__":
    main()
