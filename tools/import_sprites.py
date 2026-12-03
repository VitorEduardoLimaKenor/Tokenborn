"""Turns generated art (art_src/generated/*.png, flat light background) into game sprites:
removes the background, trims, resizes and saves them into game/assets/sprites/.

Usage (repository root):  python3 tools/import_sprites.py [name ...]
Without names, imports every file listed in SPRITES that exists.
"""
import sys
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from remove_flat_background import remove_background, trim  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "art_src" / "generated"

# Sprites with background trapped inside the figure (cleared with a small tolerance;
# don't use it on light hair or paper, it eats them).
POCKETS = {"adelace.png"}

# source file -> (output path inside game/, target height in pixels)
SPRITES = {
    "pascoal.png": ("assets/sprites/npcs/pascoal.png", 640),
    "hollerina.png": ("assets/sprites/npcs/hollerina.png", 640),
    "boolinho.png": ("assets/sprites/npcs/boolinho.png", 520),
    "zusen.png": ("assets/sprites/npcs/zusen.png", 680),
    "atanasio.png": ("assets/sprites/npcs/atanasio.png", 640),
    "hedra.png": ("assets/sprites/npcs/hedra.png", 640),
    "adelace.png": ("assets/sprites/npcs/adelace.png", 680),
    "von_neumar.png": ("assets/sprites/npcs/von_neumar.png", 640),
    "elisa.png": ("assets/sprites/npcs/elisa.png", 600),
    "cart.png": ("assets/sprites/objects/cart.png", 420),
    "crates.png": ("assets/sprites/objects/crates.png", 360),
    "barrels.png": ("assets/sprites/objects/barrels.png", 320),
    "lamp_post.png": ("assets/sprites/objects/lamp_post.png", 520),
    "bench.png": ("assets/sprites/objects/bench.png", 260),
    "chest.png": ("assets/sprites/objects/chest.png", 260),
    "registro.png": ("assets/sprites/objects/registro.png", 300),
    "chest_open.png": ("assets/sprites/objects/chest_open.png", 260),
    "lever.png": ("assets/sprites/objects/lever.png", 260),
    "lever_on.png": ("assets/sprites/objects/lever_on.png", 260),
    "lost_card.png": ("assets/sprites/objects/lost_card.png", 200),
    "icon_bread.png": ("assets/sprites/items/bread.png", 128),
    "icon_clean_data.png": ("assets/sprites/items/clean_data.png", 128),
    "duplicata.png": ("assets/sprites/enemies/duplicata.png", 640),
    "ruido.png": ("assets/sprites/enemies/ruido.png", 640),
    "lacuna.png": ("assets/sprites/enemies/lacuna.png", 640),
    "raspador.png": ("assets/sprites/enemies/raspador.png", 560),
    "outlier.png": ("assets/sprites/enemies/outlier.png", 760),
}


# Variants of one creature that swap in place (e.g. the Spamhydra with 1..5 heads): cut with
# ONE shared crop box and scale, so the body stays in the same spot when the art changes.
GROUPS = {
    "spamhydra_heads": ([f"spamhydra_{i}.png" for i in range(1, 6)], "assets/sprites/enemies/spamhydra_{n}.png", 760),
}


def import_group(key: str) -> None:
    names, out, height = GROUPS[key]
    imgs = [remove_background(Image.open(SRC / n), tolerance=40) for n in names]
    boxes = [im.getchannel("A").point(lambda a: 255 if a > 8 else 0).getbbox() for im in imgs]
    box = (min(b[0] for b in boxes) - 6, min(b[1] for b in boxes) - 6,
           max(b[2] for b in boxes) + 6, max(b[3] for b in boxes) + 6)
    for n, im in zip(names, imgs):
        img = im.crop(box)
        if img.height > height:
            img = img.resize((round(img.width * height / img.height), height), Image.LANCZOS)
        dest = ROOT / "game" / out.format(n=Path(n).stem.split("_")[-1])
        img.save(dest)
        print("ok", dest.relative_to(ROOT), img.size)


def main() -> None:
    names = sys.argv[1:] or list(SPRITES) + list(GROUPS)
    for name in names:
        if name in GROUPS:
            import_group(name)
            continue
        src = SRC / name
        if not src.exists():
            print("faltando", name)
            continue
        out, height = SPRITES[name]
        img = trim(remove_background(Image.open(src), tolerance=40, pocket_tolerance=10 if name in POCKETS else 0), margin=6)
        if img.height > height:
            img = img.resize((round(img.width * height / img.height), height), Image.LANCZOS)
        dest = ROOT / "game" / out
        dest.parent.mkdir(parents=True, exist_ok=True)
        img.save(dest)
        print("ok", out, img.size)


if __name__ == "__main__":
    main()
