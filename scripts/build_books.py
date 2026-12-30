"""CLI: build native Kindle Paperwhite 4 (1072x1448) English picture books (.cbz),
sleep screensaver, and preview contact sheets from books/catalog.json.
"""

from __future__ import annotations

import argparse
import json
import math
from pathlib import Path

from bookgen.config import CATALOG_PATH
from bookgen.layouts import build_book_pages, build_screensaver
from bookgen.packager import save_cbz, save_preview_sheet


def main() -> None:
    parser = argparse.ArgumentParser(description="Build PW4 E-Ink CBZ books from books/catalog.json.")
    parser.add_argument(
        "--only",
        type=str,
        default="",
        help="Optional filename prefix filter (case-insensitive), e.g. --only 05_",
    )
    parser.add_argument(
        "--skip-screensaver",
        action="store_true",
        help="Skip rebuilding koreader/screensaver/toddler_sleep.png.",
    )
    args = parser.parse_args()

    if not CATALOG_PATH.exists():
        raise FileNotFoundError(f"Missing book catalog: {CATALOG_PATH}")
    catalog = json.loads(CATALOG_PATH.read_text(encoding="utf-8"))
    books = catalog.get("books", [])

    prefix = args.only.strip().lower()
    if prefix:
        books = [b for b in books if b["filename"].lower().startswith(prefix)]
        if not books:
            raise SystemExit(f"No books matched prefix '{args.only}' in {CATALOG_PATH}")

    built_paths: list[Path] = []
    for book in books:
        rendered_pages = build_book_pages(book)
        cbz_path, saved_pages = save_cbz(book["filename"], rendered_pages)
        built_paths.append(cbz_path)

        preview_spec = book.get("preview")
        cols = int(book.get("preview_cols", 4))
        if isinstance(preview_spec, str):
            save_preview_sheet(preview_spec, saved_pages, cols=cols)
        elif isinstance(preview_spec, list) and len(preview_spec) == 2:
            split = int(book.get("preview_split", math.ceil(len(saved_pages) / 2)))
            save_preview_sheet(preview_spec[0], saved_pages[:split], cols=cols)
            save_preview_sheet(preview_spec[1], saved_pages[split:], cols=cols)

        print(f"OK: {cbz_path} ({cbz_path.stat().st_size / 1024:.1f} KB, {len(saved_pages)} pages)")

    if not args.skip_screensaver and not prefix:
        ss_path = build_screensaver()
        print(f"OK: {ss_path} ({ss_path.stat().st_size / 1024:.1f} KB)")


if __name__ == "__main__":
    main()
