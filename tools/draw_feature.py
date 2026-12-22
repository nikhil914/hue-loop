"""Draws docs/store/graphics/feature-graphic.png (1024x500) round the board of a store screenshot.
Usage: python3 tools/draw_feature.py <play-cat.png from tools/store.sh>"""
import os
import sys
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
BLUE = (47, 111, 211)
WHITE = (245, 245, 248)
PALETTE = [(235, 80, 80), (250, 170, 60), (250, 220, 80), (90, 200, 110), (128, 182, 255), (170, 110, 230)]


def font(size, weight):
    f = ImageFont.truetype(os.path.join(ROOT, "kit", "Fredoka.ttf"), size)
    f.set_variation_by_axes([weight if a["name"] in (b"Weight", "Weight") else a["default"] for a in f.get_variation_axes()])
    return f


def main():
    s = 2
    img = Image.new("RGB", (1024 * s, 500 * s), BLUE)
    d = ImageDraw.Draw(img)
    board = Image.open(sys.argv[1]).convert("RGB").crop((40, 322, 1040, 1178))
    h = 416 * s
    board = board.resize((round(board.width * h / board.height), h), Image.LANCZOS)
    x, y = 1024 * s - board.width - 42 * s, 42 * s
    d.rounded_rectangle([x - 8 * s, y - 8 * s, x + board.width + 8 * s, y + h + 8 * s], radius=26 * s, fill=WHITE)
    mask = Image.new("L", board.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, board.width - 1, h - 1], radius=18 * s, fill=255)
    img.paste(board, (x, y), mask)
    left = 56 * s
    d.text((left, 132 * s), "Hue Loop", font=font(98 * s, 600), fill=WHITE)
    d.text((left + 3 * s, 252 * s), "Send a roller round.", font=font(35 * s, 500), fill=WHITE)
    d.text((left + 3 * s, 296 * s), "Wipe the picture clean.", font=font(35 * s, 500), fill=WHITE)
    for i, col in enumerate(PALETTE):
        a = left + 4 * s + i * 50 * s
        d.rounded_rectangle([a, 364 * s, a + 38 * s, 402 * s], radius=7 * s, fill=col)
    out = os.path.join(ROOT, "docs", "store", "graphics", "feature-graphic.png")
    img.resize((1024, 500), Image.LANCZOS).save(out)


if __name__ == "__main__":
    main()
