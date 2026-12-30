"""E-Ink grayscale processing, image fitting, and typography helpers."""

from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

from .config import ASSETS_DIR, FONT_SUB_PATH, HEIGHT, WIDTH


def load_font(path: Path, size: int) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(str(path), size=size)


def clean_for_eink(img: Image.Image) -> Image.Image:
    """Convert to crisp high-contrast grayscale with pure white (#FFFFFF) background."""
    if img.mode in ("RGBA", "LA") or (img.mode == "P" and "transparency" in img.info):
        rgba = img.convert("RGBA")
        white_bg = Image.new("RGBA", rgba.size, (255, 255, 255, 255))
        white_bg.paste(rgba, mask=rgba.split()[3])
        gray = white_bg.convert("L")
    else:
        gray = img.convert("L")

    # Stretch levels: <= 45 -> 0 (crisp ink), >= 225 -> 255 (pure white, no gray box)
    lut = []
    for v in range(256):
        if v <= 45:
            lut.append(0)
        elif v >= 225:
            lut.append(255)
        else:
            lut.append(int(round((v - 45) * 255.0 / (225 - 45))))
    cleaned = gray.point(lut)

    # Crop outer whitespace safely while leaving a tiny breathing pad
    mask = cleaned.point(lambda p: 255 if p < 240 else 0)
    bbox = mask.getbbox()
    if bbox:
        pad = 8
        left = max(0, bbox[0] - pad)
        top = max(0, bbox[1] - pad)
        right = min(cleaned.width, bbox[2] + pad)
        bottom = min(cleaned.height, bbox[3] + pad)
        cleaned = cleaned.crop((left, top, right, bottom))

    return cleaned


def load_asset(slug: str) -> Image.Image:
    path = ASSETS_DIR / f"{slug}.png"
    if not path.exists():
        raise FileNotFoundError(f"Missing illustration asset: {path}")
    with Image.open(path) as raw:
        return clean_for_eink(raw)


def fit_image(img: Image.Image, max_w: int, max_h: int) -> Image.Image:
    scale = min(max_w / img.width, max_h / img.height)
    new_w = max(1, int(round(img.width * scale)))
    new_h = max(1, int(round(img.height * scale)))
    resized = img.resize((new_w, new_h), Image.Resampling.LANCZOS)
    return resized.point(lambda p: 255 if p >= 242 else p)


def fit_text_size(
    draw: ImageDraw.ImageDraw,
    text: str,
    font_path: Path,
    max_width: int,
    start_size: int,
    min_size: int = 36,
) -> ImageFont.FreeTypeFont:
    size = start_size
    while size > min_size:
        font = load_font(font_path, size)
        bbox = draw.textbbox((0, 0), text, font=font)
        if (bbox[2] - bbox[0]) <= max_width:
            return font
        size -= 4
    return load_font(font_path, min_size)


def draw_centered_text(
    draw: ImageDraw.ImageDraw,
    y_center: int,
    text: str,
    font: ImageFont.FreeTypeFont,
    fill: int = 0,
) -> None:
    bbox = draw.textbbox((0, 0), text, font=font)
    text_w = bbox[2] - bbox[0]
    text_h = bbox[3] - bbox[1]
    x = (WIDTH - text_w) // 2 - bbox[0]
    y = y_center - text_h // 2 - bbox[1]
    draw.text((x, y), text, font=font, fill=fill)


def draw_page_footer(draw: ImageDraw.ImageDraw, page_num: int, total_pages: int) -> None:
    font = load_font(FONT_SUB_PATH, 30)
    draw_centered_text(draw, HEIGHT - 48, f"{page_num} / {total_pages}", font=font, fill=120)
