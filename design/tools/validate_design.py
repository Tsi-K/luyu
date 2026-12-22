#!/usr/bin/env python3
"""Validate the Lvyu v0.9.8 design tokens and tri-lingual copy deck.

Usage (from lvyu-dev):  python design/tools/validate_design.py
Only uses the Python standard library. Does not modify any files.
"""
from __future__ import annotations

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
TOKENS = ROOT / "tokens" / "lvyu_v098.tokens.json"
COPY = ROOT / "copy" / "strings_v098.kStrings.json"


def luminance(hex_color: str) -> float:
    value = hex_color.lstrip("#")
    rgb = [int(value[i : i + 2], 16) / 255.0 for i in (0, 2, 4)]

    def linear(channel: float) -> float:
        return channel / 12.92 if channel <= 0.03928 else ((channel + 0.055) / 1.055) ** 2.4

    r, g, b = (linear(c) for c in rgb)
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def contrast(foreground: str, background: str) -> float:
    hi, lo = sorted((luminance(foreground), luminance(background)), reverse=True)
    return (hi + 0.05) / (lo + 0.05)


REQUIRED_PAIRS = [
    ("light", "ink", "canvas", 7.0),
    ("light", "inkSecondary", "canvas", 4.5),
    ("light", "inkMuted", "canvas", 4.5),
    ("light", "primary", "canvas", 4.5),
    ("light", "onPrimary", "primary", 4.5),
    ("light", "onAccent", "accent", 4.5),
    ("light", "success", "canvas", 4.5),
    ("light", "warning", "canvas", 4.5),
    ("light", "danger", "canvas", 4.5),
    ("dark", "ink", "canvas", 7.0),
    ("dark", "inkSecondary", "canvas", 7.0),
    ("dark", "inkMuted", "canvas", 4.5),
    ("dark", "primary", "canvas", 4.5),
    ("dark", "onPrimary", "primary", 4.5),
    ("dark", "onAccent", "accent", 4.5),
    ("dark", "success", "canvas", 4.5),
    ("dark", "warning", "canvas", 4.5),
    ("dark", "danger", "canvas", 4.5),
]

REQUIRED_COPY_KEYS = [
    "app.name",
    "app.subtitle",
    "brand.promise",
    "guide.kicker",
    "guide.s1.title",
    "guide.s2.body",
    "guide.s3.hint",
    "guide.s4.title",
    "guide.reopen",
    "about.heroTitle",
    "about.missionBody",
    "about.versionNotes",
    "about.localNote",
    "v098.title",
    "v098.h1.title",
    "v098.h2.title",
    "v098.h3.title",
    "v098.cta",
    "update.downloadInBackground",
    "update.dock.downloading",
    "update.dock.paused",
    "update.dock.ready",
    "update.dock.failed",
    "update.dock.cancelled",
]

REQUIRED_ASSETS = [
    "assets/logo/lvyu-mark.svg",
    "assets/logo/png/lvyu-app-icon-1024.png",
    "assets/logo/png/lvyu-mark-192.png",
    "assets/patterns/png/kisi-tile-ivory-480.png",
    "assets/illustrations/png/guide-01-speak.png",
    "assets/illustrations/png/guide-02-route.png",
    "assets/illustrations/png/guide-03-stamps.png",
    "assets/illustrations/png/guide-04-ayou.png",
    "assets/illustrations/png/about-cover-1440.png",
    "assets/illustrations/png/whats-new-hero-1120.png",
]


def main() -> int:
    errors: list[str] = []
    tokens = json.loads(TOKENS.read_text(encoding="utf-8"))

    print("Contrast checks (WCAG 2.1)")
    for theme, fg, bg, minimum in REQUIRED_PAIRS:
        semantic = tokens["themes"][theme]["semantic"]
        ratio = contrast(semantic[fg], semantic[bg])
        passed = ratio >= minimum
        print(f"  {'OK ' if passed else 'FAIL'} {theme:5s} {fg:12s} / {bg:10s} {ratio:5.2f} (min {minimum})")
        if not passed:
            errors.append(f"contrast {theme} {fg}/{bg} = {ratio:.2f} < {minimum}")

    for pair in tokens["contrastChecks"]["pairs"]:
        semantic = tokens["themes"][pair["theme"]]["semantic"]
        actual = round(contrast(semantic[pair["foreground"]], semantic[pair["background"]]), 2)
        if abs(actual - pair["ratio"]) > 0.02:
            errors.append(f"stored contrast {pair} != actual {actual}")

    copy = json.loads(COPY.read_text(encoding="utf-8"))
    placeholder = re.compile(r"\{([a-z]+)\}")
    for key, values in copy.items():
        if not (isinstance(values, list) and len(values) == 3 and all(isinstance(v, str) and v.strip() for v in values)):
            errors.append(f"copy {key}: expected 3 non-empty strings")
            continue
        sets = [set(placeholder.findall(v)) for v in values]
        if not (sets[0] == sets[1] == sets[2]):
            errors.append(f"copy {key}: placeholder mismatch {sets}")
    for key in REQUIRED_COPY_KEYS:
        if key not in copy:
            errors.append(f"missing required copy key: {key}")

    for asset in REQUIRED_ASSETS:
        if not (ROOT / asset).is_file():
            errors.append(f"missing asset: {asset}")

    html = (ROOT / "preview" / "index.html").read_text(encoding="utf-8")
    if "Luyu" in re.sub(r"<script>.*?</script>", "", html, flags=re.S):
        # Only the filename/path references may contain old identifiers; flag user-facing leftovers for review.
        # (This is a heuristic warning, not an error.)
        print("  WARN: preview contains 'Luyu' outside scripts — verify it is not a brand-name typo.")

    print(f"Copy keys: {len(copy)} (expected >= {len(REQUIRED_COPY_KEYS)} core keys present)")
    print(f"Assets checked: {len(REQUIRED_ASSETS)}")
    if errors:
        print("\nFAILED:")
        for error in errors:
            print(" -", error)
        return 1
    print("All design token, contrast, copy and asset checks passed.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
