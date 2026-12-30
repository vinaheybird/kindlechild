"""Page layout templates and registry for PW4 E-Ink picture books."""

from __future__ import annotations

from pathlib import Path
from typing import Callable

from PIL import Image, ImageDraw

from .config import FONT_KID_PATH, FONT_SUB_PATH, HEIGHT, SCREENSAVER_DIR, WIDTH
from .eink import (
    clean_for_eink,
    draw_centered_text,
    draw_page_footer,
    fit_image,
    fit_text_size,
    load_asset,
    load_font,
)

COUNT_ROW_LAYOUTS = {
    1: [1],
    2: [2],
    3: [2, 1],
    4: [2, 2],
    5: [3, 2],
    6: [3, 3],
    7: [4, 3],
    8: [4, 4],
    9: [3, 3, 3],
    10: [4, 3, 3],
}


def make_cover(title: str, subtitle: str, featured_slugs: list[str]) -> Image.Image:
    page = Image.new("L", (WIDTH, HEIGHT), 255)
    draw = ImageDraw.Draw(page)

    draw.rounded_rectangle((36, 36, WIDTH - 36, HEIGHT - 36), radius=36, outline=0, width=8)
    draw.rounded_rectangle((52, 52, WIDTH - 52, HEIGHT - 52), radius=26, outline=140, width=3)

    title_lines = title.split("\n")
    if len(title_lines) == 1:
        f_title = fit_text_size(draw, title, FONT_KID_PATH, WIDTH - 160, 108)
        draw_centered_text(draw, 190, title, f_title, fill=0)
    else:
        f_title = fit_text_size(draw, max(title_lines, key=len), FONT_KID_PATH, WIDTH - 160, 96)
        draw_centered_text(draw, 145, title_lines[0], f_title, fill=0)
        draw_centered_text(draw, 255, title_lines[1], f_title, fill=0)

    grid_top = 340
    grid_bottom = 1210
    cell_w = 400
    cell_h = 390
    gap_x = 48
    gap_y = 48
    start_x = (WIDTH - (cell_w * 2 + gap_x)) // 2
    start_y = grid_top + ((grid_bottom - grid_top) - (cell_h * 2 + gap_y)) // 2

    for idx, slug in enumerate(featured_slugs[:4]):
        row, col = divmod(idx, 2)
        cx = start_x + col * (cell_w + gap_x)
        cy = start_y + row * (cell_h + gap_y)
        draw.rounded_rectangle(
            (cx, cy, cx + cell_w, cy + cell_h),
            radius=28,
            outline=180,
            width=3,
            fill=255,
        )
        art = fit_image(load_asset(slug), cell_w - 48, cell_h - 48)
        px = cx + (cell_w - art.width) // 2
        py = cy + (cell_h - art.height) // 2
        page.paste(art, (px, py))

    f_sub = fit_text_size(draw, subtitle, FONT_SUB_PATH, WIDTH - 160, 44)
    draw_centered_text(draw, HEIGHT - 128, subtitle, f_sub, fill=70)
    return page


def make_word_page(
    slug: str,
    word: str,
    caption: str,
    page_num: int,
    total_pages: int,
) -> Image.Image:
    page = Image.new("L", (WIDTH, HEIGHT), 255)
    draw = ImageDraw.Draw(page)

    art = fit_image(load_asset(slug), 860, 820)
    art_x = (WIDTH - art.width) // 2
    art_y = 95 + (820 - art.height) // 2
    page.paste(art, (art_x, art_y))

    draw.line((180, 965, WIDTH - 180, 965), fill=190, width=3)

    f_word = fit_text_size(draw, word, FONT_KID_PATH, WIDTH - 120, 140)
    draw_centered_text(draw, 1085, word, f_word, fill=0)

    f_cap = fit_text_size(draw, caption, FONT_SUB_PATH, WIDTH - 140, 64)
    draw_centered_text(draw, 1245, caption, f_cap, fill=55)

    draw_page_footer(draw, page_num, total_pages)
    return page


def make_counting_page(
    count: int,
    number_word: str,
    slug: str,
    page_num: int,
    total_pages: int,
) -> Image.Image:
    page = Image.new("L", (WIDTH, HEIGHT), 255)
    draw = ImageDraw.Draw(page)

    f_num = load_font(FONT_KID_PATH, 190)
    draw_centered_text(draw, 145, str(count), f_num, fill=0)

    f_label = fit_text_size(draw, number_word, FONT_KID_PATH, WIDTH - 140, 88)
    draw_centered_text(draw, 305, number_word, f_label, fill=40)

    draw.line((160, 382, WIDTH - 160, 382), fill=190, width=3)

    rows = COUNT_ROW_LAYOUTS[count]
    area_left = 76
    area_right = WIDTH - 76
    area_top = 420
    area_bottom = HEIGHT - 105
    area_w = area_right - area_left
    area_h = area_bottom - area_top

    num_rows = len(rows)
    max_cols = max(rows)
    gap_x = 28
    gap_y = 28
    cell_w = (area_w - gap_x * (max_cols - 1)) // max_cols
    cell_h = (area_h - gap_y * (num_rows - 1)) // num_rows
    icon_box = min(cell_w, cell_h)
    if count == 1:
        icon_box = min(680, area_w, area_h)

    tile_art = fit_image(load_asset(slug), icon_box, icon_box)

    total_grid_h = num_rows * tile_art.height + (num_rows - 1) * gap_y
    cur_y = area_top + (area_h - total_grid_h) // 2

    for cols_in_row in rows:
        row_w = cols_in_row * tile_art.width + (cols_in_row - 1) * gap_x
        cur_x = area_left + (area_w - row_w) // 2
        for _ in range(cols_in_row):
            page.paste(tile_art, (cur_x, cur_y))
            cur_x += tile_art.width + gap_x
        cur_y += tile_art.height + gap_y

    draw_page_footer(draw, page_num, total_pages)
    return page


def make_abc_page(
    letter: str,
    word: str,
    slug: str,
    page_num: int,
    total_pages: int,
) -> Image.Image:
    page = Image.new("L", (WIDTH, HEIGHT), 255)
    draw = ImageDraw.Draw(page)

    header = f"{letter.upper()}  {letter.lower()}"
    f_letter = load_font(FONT_KID_PATH, 196)
    draw_centered_text(draw, 155, header, f_letter, fill=0)

    draw.line((180, 305, WIDTH - 180, 305), fill=190, width=3)

    art = fit_image(load_asset(slug), 820, 740)
    art_x = (WIDTH - art.width) // 2
    art_y = 335 + (740 - art.height) // 2
    page.paste(art, (art_x, art_y))

    f_word = fit_text_size(draw, word, FONT_KID_PATH, WIDTH - 120, 124)
    draw_centered_text(draw, 1170, word, f_word, fill=0)

    sub = f"{letter.upper()} is for {word}"
    f_sub = fit_text_size(draw, sub, FONT_SUB_PATH, WIDTH - 140, 48)
    draw_centered_text(draw, 1295, sub, f_sub, fill=75)

    draw_page_footer(draw, page_num, total_pages)
    return page


def build_screensaver() -> Path:
    raw_path = SCREENSAVER_DIR / "toddler_sleep_raw.png"
    out_path = SCREENSAVER_DIR / "toddler_sleep.png"
    if not raw_path.exists():
        raise FileNotFoundError(f"Missing screensaver raw art: {raw_path}")

    canvas = Image.new("L", (WIDTH, HEIGHT), 255)
    draw = ImageDraw.Draw(canvas)
    draw.rounded_rectangle((36, 36, WIDTH - 36, HEIGHT - 36), radius=36, outline=160, width=4)

    with Image.open(raw_path) as raw:
        art = fit_image(clean_for_eink(raw), 880, 960)
    canvas.paste(art, ((WIDTH - art.width) // 2, 110 + (960 - art.height) // 2))

    f_main = load_font(FONT_KID_PATH, 96)
    draw_centered_text(draw, 1175, "Sweet Dreams!", f_main, fill=0)

    f_sub = load_font(FONT_SUB_PATH, 46)
    draw_centered_text(draw, 1295, "Goodnight, Little Star", f_sub, fill=75)

    canvas.save(out_path, format="PNG", optimize=True)
    return out_path


PAGE_BUILDERS: dict[str, Callable[[dict, int, int], Image.Image]] = {
    "word": lambda item, idx, total: make_word_page(item["slug"], item["word"], item["caption"], idx, total),
    "counting": lambda item, idx, total: make_counting_page(item["count"], item["label"], item["slug"], idx, total),
    "abc": lambda item, idx, total: make_abc_page(item["letter"], item["word"], item["slug"], idx, total),
}


def build_book_pages(book: dict) -> list[Image.Image]:
    cover = book["cover"]
    pages: list[Image.Image] = [
        make_cover(cover["title"], cover["subtitle"], cover["featured"])
    ]
    items = book["pages"]
    total = len(items)
    book_type = book["type"]
    builder = PAGE_BUILDERS.get(book_type)
    if builder is None:
        raise ValueError(f"Unknown book type '{book_type}' for {book.get('filename')}")

    for idx, item in enumerate(items, start=1):
        pages.append(builder(item, idx, total))
    return pages
