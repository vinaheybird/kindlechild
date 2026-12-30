"""PW4 display constants, workspace paths, and font paths."""

from __future__ import annotations

from pathlib import Path

WIDTH = 1072
HEIGHT = 1448

ROOT_DIR = Path(__file__).resolve().parent.parent.parent
CATALOG_PATH = ROOT_DIR / "books" / "catalog.json"
ASSETS_DIR = ROOT_DIR / "books" / "assets"
OUTPUT_DIR = ROOT_DIR / "books" / "output"
PREVIEW_DIR = ROOT_DIR / "books" / "previews"
SCREENSAVER_DIR = ROOT_DIR / "koreader" / "screensaver"

FONT_KID_PATH = Path(r"C:\Windows\Fonts\comicbd.ttf")
FONT_SUB_PATH = Path(r"C:\Windows\Fonts\segoeuib.ttf")
