#!/usr/bin/env python3
"""
Matrix rain wallpaper generator.
Produces a high-quality static PNG that convincingly mimics the Matrix movie effect:
  - Pure black background
  - Dense columns of half-width katakana + digits
  - Each column has a bright "head" glyph at the leading edge
  - Trail fades from bright phosphor green -> mid green -> dim green going upward
  - Column spacing and font size tunable; defaults target 2560x1080

Usage:
    python3 generate-matrix.py [--width W] [--height H] [--output PATH]

Requirements:
    pip install Pillow
"""

import argparse
import math
import random
import sys
from pathlib import Path

try:
    from PIL import Image, ImageDraw, ImageFont
except ImportError:
    print("ERROR: Pillow is not installed. Run: pip3 install Pillow", file=sys.stderr)
    sys.exit(1)

# ---------------------------------------------------------------------------
# Character pool — half-width katakana (Unicode FF65..FF9F) + digits
# ---------------------------------------------------------------------------
KATAKANA = (
    "ｦｧｨｩｪｫｬｭｮｯｰｱｲｳｴｵｶｷｸｹｺｻｼｽｾｿ"
    "ﾀﾁﾂﾃﾄﾅﾆﾇﾈﾉﾊﾋﾌﾍﾎﾏﾐﾑﾒﾓﾔﾕﾖﾗﾘﾙﾚﾛﾜﾝﾞﾟ"
)
DIGITS = "0123456789"
CHARSET = list(KATAKANA + DIGITS)

# ---------------------------------------------------------------------------
# Green palette
# ---------------------------------------------------------------------------
COLOR_HEAD    = (200, 255, 200)   # near-white green — very tip of the trail
COLOR_BRIGHT  = (0, 255, 65)      # #00FF41 — top of the bright zone
COLOR_MID     = (0, 180, 40)      # transition
COLOR_DIM     = (0, 100, 20)      # fading out
COLOR_DEEP    = (0, 50,  10)      # almost gone
COLOR_GHOST   = (0, 20,   5)      # barely visible at the tail


def lerp_color(c1, c2, t: float):
    """Linear interpolate between two RGB tuples."""
    return tuple(int(a + (b - a) * t) for a, b in zip(c1, c2))


def trail_color(pos_in_trail: int, trail_length: int) -> tuple:
    """
    Return the RGB color for a glyph at `pos_in_trail` steps above the head.
    pos_in_trail == 0  -> head (brightest)
    pos_in_trail == trail_length-1 -> tail (dimmest)
    """
    if pos_in_trail == 0:
        return COLOR_HEAD

    # Normalise 0..1 where 0 = just behind head, 1 = tail
    t = (pos_in_trail - 1) / max(trail_length - 2, 1)

    # Segment the fade curve into three zones
    if t < 0.25:
        return lerp_color(COLOR_BRIGHT, COLOR_MID, t / 0.25)
    elif t < 0.60:
        return lerp_color(COLOR_MID, COLOR_DIM, (t - 0.25) / 0.35)
    elif t < 0.85:
        return lerp_color(COLOR_DIM, COLOR_DEEP, (t - 0.60) / 0.25)
    else:
        return lerp_color(COLOR_DEEP, COLOR_GHOST, (t - 0.85) / 0.15)


# ---------------------------------------------------------------------------
# Font loading
# ---------------------------------------------------------------------------
FONT_CANDIDATES = [
    # Nerd-font / monospace with katakana coverage
    "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf",
    "/usr/share/fonts/truetype/liberation/LiberationMono-Regular.ttf",
    "/usr/share/fonts/truetype/noto/NotoSansMono-Regular.ttf",
    "/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc",
    "/usr/share/fonts/truetype/ubuntu/UbuntuMono-R.ttf",
    # macOS fallback paths (if someone runs this on macOS)
    "/System/Library/Fonts/Supplemental/Courier New.ttf",
]


def load_font(size: int) -> ImageFont.FreeTypeFont:
    for path in FONT_CANDIDATES:
        if Path(path).exists():
            try:
                return ImageFont.truetype(path, size)
            except Exception:
                continue
    # Last resort — Pillow built-in bitmap font (no katakana, but won't crash)
    print("WARNING: No TTF font with katakana found; falling back to bitmap font.", file=sys.stderr)
    return ImageFont.load_default()


# ---------------------------------------------------------------------------
# Column simulation
# ---------------------------------------------------------------------------
class Column:
    """
    Represents one falling rain column.
    Maintains the head position and the current trail of characters.
    """

    def __init__(self, x: int, height: int, cell: int):
        self.x = x
        self.height = height
        self.cell = cell          # pixel height of one character cell
        self.rows = height // cell

        # Randomise starting conditions so the image doesn't look uniform
        self.head_row = random.randint(0, self.rows - 1)
        self.trail_len = random.randint(6, min(28, self.rows - 2))
        self.chars = [random.choice(CHARSET) for _ in range(self.trail_len + 1)]

    def glyphs(self):
        """
        Yield (row, char, color) for every visible glyph in this column.
        The head is at head_row; older chars are above it.
        """
        for i in range(self.trail_len + 1):
            row = self.head_row - i
            if 0 <= row < self.rows:
                yield row, self.chars[i], trail_color(i, self.trail_len + 1)


# ---------------------------------------------------------------------------
# Main generation function
# ---------------------------------------------------------------------------
def generate(width: int, height: int, output: Path,
             font_size: int = 15, col_spacing: int = 18,
             seed: int = 42):

    random.seed(seed)
    img = Image.new("RGB", (width, height), (0, 0, 0))
    draw = ImageDraw.Draw(img)

    font = load_font(font_size)

    # Measure actual cell height from the font metrics
    bbox = font.getbbox("M")
    cell_h = bbox[3] - bbox[1] + 2   # glyph height + 2px leading
    cell_w = col_spacing              # we enforce column spacing

    # Generate columns to fill the entire width, plus a few extra off-screen
    # to ensure edges are dense
    columns = []
    x = 0
    while x < width:
        columns.append(Column(x, height, cell_h))
        x += cell_w

    # We render TWO overlapping passes:
    #   Pass 1 — a fully scrolled-down state (head near bottom)
    #   Pass 2 — a mid-scroll state (head in the middle)
    # This gives the image density and variety without animation.
    for pass_num in range(2):
        if pass_num == 1:
            # Shift every column so it represents a different scroll phase
            random.seed(seed + 9999)
            for col in columns:
                col.head_row = random.randint(col.trail_len, col.rows - 1)
                col.chars = [random.choice(CHARSET) for _ in range(col.trail_len + 1)]

        for col in columns:
            for row, char, color in col.glyphs():
                # Pixel position — centre the glyph horizontally in the cell
                px = col.x
                py = row * cell_h
                draw.text((px, py), char, font=font, fill=color)

    # -----------------------------------------------------------------------
    # Add a subtle scanline vignette — darkens the very edges of the image
    # to give depth and prevent the matrix from looking like a flat tile.
    # -----------------------------------------------------------------------
    from PIL import ImageFilter
    vignette = Image.new("RGB", (width, height), (0, 0, 0))
    vdraw = ImageDraw.Draw(vignette)
    steps = 120
    for i in range(steps):
        alpha = int(80 * (1 - i / steps))   # 80 -> 0 opacity at border
        rect = [i, i, width - i - 1, height - i - 1]
        vdraw.rectangle(rect, outline=(0, 0, 0, 0))
    # Blend vignette very lightly (it's all black so we just slightly darken borders)
    # Actually, just composite with a radial-like fade using a soft ellipse mask
    from PIL import ImageChops
    # Create a gentle radial darkness mask
    mask = Image.new("L", (width, height), 0)
    mdraw = ImageDraw.Draw(mask)
    # Draw concentric ellipses from the outside in, building up darkness at edges
    cx, cy = width // 2, height // 2
    for i in range(60):
        t = i / 59
        # Outer rim gets darker overlay
        darkness = int(120 * (1 - t) ** 2)
        rx = int(cx * (1 - i / 60 * 0.18))
        ry = int(cy * (1 - i / 60 * 0.18))
        mdraw.ellipse(
            [cx - rx, cy - ry, cx + rx, cy + ry],
            fill=255 - darkness
        )
    # Use the mask to blend a black overlay (darkens edges)
    dark_overlay = Image.new("RGB", (width, height), (0, 0, 0))
    # Invert mask so edges (low mask value) get more black blended in
    inv_mask = Image.eval(mask, lambda x: 255 - x)
    img = Image.composite(dark_overlay, img, inv_mask)

    output.parent.mkdir(parents=True, exist_ok=True)
    img.save(str(output), "PNG", optimize=False, compress_level=1)
    print(f"Saved: {output}  ({width}x{height})")


# ---------------------------------------------------------------------------
# CLI
# ---------------------------------------------------------------------------
def main():
    parser = argparse.ArgumentParser(description="Generate a Matrix rain wallpaper PNG")
    parser.add_argument("--width",   type=int,  default=2560,  help="Canvas width in px")
    parser.add_argument("--height",  type=int,  default=1080,  help="Canvas height in px")
    parser.add_argument("--output",  type=str,
                        default="/home/parallels/.local/share/backgrounds/matrix-rain.png",
                        help="Output PNG path")
    parser.add_argument("--font-size",   type=int, default=15,  help="Glyph height in px (default 15)")
    parser.add_argument("--col-spacing", type=int, default=18,  help="Column pitch in px (default 18)")
    parser.add_argument("--seed",    type=int, default=42,     help="RNG seed for reproducibility")
    args = parser.parse_args()

    generate(
        width=args.width,
        height=args.height,
        output=Path(args.output),
        font_size=args.font_size,
        col_spacing=args.col_spacing,
        seed=args.seed,
    )


if __name__ == "__main__":
    main()
