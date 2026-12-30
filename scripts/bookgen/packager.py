"""CBZ (ZIP_STORED) packager and preview contact-sheet generator."""

from __future__ import annotations

import math
import zipfile
from io import BytesIO
from pathlib import Path
from typing import Iterable

from PIL import Image, ImageDraw

from .config import OUTPUT_DIR, PREVIEW_DIR


def save_cbz(filename: str, pages: Iterable[Image.Image]) -> tuple[Path, list[Image.Image]]:
    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    out_path = OUTPUT_DIR / filename
    rendered: list[Image.Image] = list(pages)
    with zipfile.ZipFile(out_path, mode="w", compression=zipfile.ZIP_STORED) as zf:
        for idx, page in enumerate(rendered):
            buf = BytesIO()
            page.save(buf, format="PNG", optimize=True)
            zf.writestr(f"{idx:03d}.png", buf.getvalue())
    return out_path, rendered


def save_preview_sheet(
    filename: str,
    pages: list[Image.Image],
    cols: int = 4,
    thumb_w: int = 268,
    thumb_h: int = 362,
) -> Path:
    PREVIEW_DIR.mkdir(parents=True, exist_ok=True)
    rows = math.ceil(len(pages) / cols)
    pad = 16
    sheet_w = cols * thumb_w + (cols + 1) * pad
    sheet_h = rows * thumb_h + (rows + 1) * pad
    sheet = Image.new("L", (sheet_w, sheet_h), 220)
    draw = ImageDraw.Draw(sheet)

    for idx, p in enumerate(pages):
        r, c = divmod(idx, cols)
        x = pad + c * (thumb_w + pad)
        y = pad + r * (thumb_h + pad)
        thumb = p.resize((thumb_w, thumb_h), Image.Resampling.LANCZOS)
        sheet.paste(thumb, (x, y))
        draw.rectangle((x, y, x + thumb_w - 1, y + thumb_h - 1), outline=90, width=2)

    out_path = PREVIEW_DIR / filename
    sheet.save(out_path, format="PNG", optimize=True)
    return out_path
