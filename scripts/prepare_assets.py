"""CLI: prepare all 68 high-contrast black-and-white book illustrations and sleep screensaver.

Uses manifests and custom thick-ink SVGs from scripts/bookgen/svg_library.py.
"""

from __future__ import annotations

import argparse
import re
import urllib.error
import urllib.request
from io import BytesIO
from pathlib import Path

import resvg_py
from PIL import Image

from bookgen.config import ASSETS_DIR, SCREENSAVER_DIR
from bookgen.svg_library import (
    AI_SLUGS,
    CUSTOM_SVGS,
    NEST_FALLBACK_SVG,
    OPENMOJI_MAP,
    OPENMOJI_URL,
    SLEEP_RAW_SVG,
    TOOTHBRUSH_FALLBACK_SVG,
)


def render_svg_to_png(svg_str: str, out_path: Path, width: int = 1024, height: int = 1024) -> None:
    png_bytes = resvg_py.svg_to_bytes(svg_str, width=width, height=height)
    with Image.open(BytesIO(png_bytes)) as raw:
        rgba = raw.convert("RGBA")
        bg = Image.new("RGBA", rgba.size, (255, 255, 255, 255))
        bg.paste(rgba, mask=rgba.split()[3])
        bg.convert("RGB").save(out_path, format="PNG", optimize=True)


def normalize_openmoji_svg(svg_str: str) -> str:
    svg_str = re.sub(r'stroke-width="2(?:\.0)?"', 'stroke-width="2.5"', svg_str)
    if "stroke-width=" not in svg_str:
        svg_str = svg_str.replace("<g ", '<g stroke-width="2.5" ', 1)
    return svg_str


def import_ai_assets(artifact_dir: Path | None, force: bool = False) -> list[str]:
    imported = []
    for slug in AI_SLUGS:
        dst = ASSETS_DIR / f"{slug}.png"
        if dst.exists() and not force:
            imported.append(slug)
            continue
        if artifact_dir is None:
            raise FileNotFoundError(
                f"Missing AI illustration '{dst}'. Provide --artifact-dir to import it."
            )
        matches = sorted(artifact_dir.glob(f"{slug}_*.jpg"))
        if not matches:
            raise FileNotFoundError(
                f"Expected existing '{dst}' or AI JPG for '{slug}' in {artifact_dir}"
            )
        with Image.open(matches[0]) as img:
            img.convert("RGB").save(dst, format="PNG", optimize=True)
        imported.append(slug)
    return imported


def fetch_openmoji_assets(force: bool = False) -> tuple[list[str], list[str]]:
    fetched = []
    skipped = []
    for slug, candidates in OPENMOJI_MAP.items():
        dst = ASSETS_DIR / f"{slug}.png"
        if dst.exists() and not force:
            skipped.append(slug)
            continue
        svg_text = None
        for code in candidates:
            url = OPENMOJI_URL.format(code=code)
            try:
                req = urllib.request.Request(url, headers={"User-Agent": "KindleToddlerBookBuilder/1.0"})
                with urllib.request.urlopen(req, timeout=15) as resp:
                    svg_text = resp.read().decode("utf-8")
                    break
            except urllib.error.HTTPError as exc:
                if exc.code == 404:
                    continue
                raise
        if svg_text is None:
            if slug == "nest":
                svg_text = NEST_FALLBACK_SVG
            elif slug == "toothbrush":
                svg_text = TOOTHBRUSH_FALLBACK_SVG
            else:
                raise RuntimeError(f"Failed to fetch OpenMoji SVG for '{slug}' ({candidates})")
        else:
            svg_text = normalize_openmoji_svg(svg_text)

        render_svg_to_png(svg_text, dst, width=1024, height=1024)
        fetched.append(slug)
    return fetched, skipped


def main() -> None:
    parser = argparse.ArgumentParser(description="Prepare E-Ink book illustration assets.")
    parser.add_argument("--force", action="store_true", help="Re-fetch/re-render existing PNG assets.")
    parser.add_argument(
        "--artifact-dir",
        type=Path,
        default=None,
        help="Optional directory containing AI-generated JPG files for import.",
    )
    args = parser.parse_args()

    ASSETS_DIR.mkdir(parents=True, exist_ok=True)
    SCREENSAVER_DIR.mkdir(parents=True, exist_ok=True)

    ai_ok = import_ai_assets(args.artifact_dir, force=args.force)
    print(f"Verified {len(ai_ok)} AI illustrations: {', '.join(ai_ok)}")

    om_fetched, om_skipped = fetch_openmoji_assets(force=args.force)
    print(f"OpenMoji SVGs: {len(om_fetched)} fetched, {len(om_skipped)} kept existing")
    if om_fetched:
        print(f"  Fetched: {', '.join(om_fetched)}")

    rendered_custom = []
    for slug, (svg_str, w, h) in CUSTOM_SVGS.items():
        dst = ASSETS_DIR / f"{slug}.png"
        if dst.exists() and not args.force:
            continue
        render_svg_to_png(svg_str, dst, width=w, height=h)
        rendered_custom.append(slug)

    sleep_dst = SCREENSAVER_DIR / "toddler_sleep_raw.png"
    if not sleep_dst.exists() or args.force:
        render_svg_to_png(SLEEP_RAW_SVG, sleep_dst, width=900, height=1200)
        rendered_custom.append("toddler_sleep_raw")

    print(f"Custom thick-ink SVGs rendered: {len(rendered_custom)} ({', '.join(rendered_custom) or 'none'})")

    total_assets = list(ASSETS_DIR.glob("*.png"))
    print(f"Total PNG assets in {ASSETS_DIR}: {len(total_assets)}")


if __name__ == "__main__":
    main()
