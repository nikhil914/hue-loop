"""Draws the icon art with Pillow: icon/monochrome.png (themed icon layer) and the 512 px store icon.
The colour launcher layers in icon/ are older; the store icon repeats them at full size."""
import os
from PIL import Image, ImageDraw

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
INK = (24, 26, 36, 255)
WHITE = (245, 245, 248, 255)
PALETTE = [(235, 80, 80, 255), (250, 170, 60, 255), (250, 220, 80, 255), (90, 200, 110, 255), (80, 150, 240, 255), (170, 110, 230, 255)]
SCALE = 4


def mark(size, mono=False):
    """The belt loop, nine tiles and a roller. One colour with a gap round the roller when mono."""
    s = size * SCALE
    u = s / 12.0
    img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    line = (255, 255, 255, 255) if mono else WHITE
    d.rounded_rectangle([2 * u, 2 * u, 10 * u, 10 * u], radius=1.6 * u, outline=line, width=int(0.7 * u))
    for i in range(3):
        for j in range(3):
            x, y = (3.6 + i * 1.65) * u, (3.6 + j * 1.65) * u
            d.rectangle([x, y, x + 1.35 * u, y + 1.35 * u], fill=line if mono else PALETTE[(i + j * 2) % 6])
    d.ellipse([1.3 * u, 8.6 * u, 3.1 * u, 10.4 * u], fill=(0, 0, 0, 0) if mono else INK)
    d.ellipse([1.6 * u, 8.9 * u, 2.8 * u, 10.1 * u], fill=line if mono else PALETTE[2])
    return img.resize((size, size), Image.LANCZOS)


def main():
    mono = Image.new("RGBA", (432, 432), (0, 0, 0, 0))
    inner = mark(268, True)
    mono.paste(inner, (82, 82), inner)
    mono.save(os.path.join(ROOT, "icon", "monochrome.png"))
    bg = Image.open(os.path.join(ROOT, "icon", "background.png")).convert("RGBA").getpixel((0, 0))
    store = Image.new("RGBA", (512, 512), bg)
    store.alpha_composite(mark(512))
    out = os.path.join(ROOT, "docs", "store", "graphics")
    os.makedirs(out, exist_ok=True)
    store.save(os.path.join(out, "icon-512.png"))


if __name__ == "__main__":
    main()
