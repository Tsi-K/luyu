#!/usr/bin/env python3
"""Read-only WCAG 2.1 checks for the implemented Nanyang Fizz AppPalette colours.

These are the 22 existing AppPalette roles only — no hypothetical runtime
tokens. Run from lvyu-dev:
    python design/v0910/tools/validate_fizz_tokens.py
"""
from __future__ import annotations

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
TOKENS = ROOT / "design" / "v0910" / "themes" / "nanyang-fizz.tokens.json"
FIELDS = {
    "canvas", "surface", "surfaceMuted", "surfaceRaised", "line", "lineSoft",
    "ink", "inkSecondary", "inkMuted", "inkInverse",
    "primary", "primaryPressed", "primarySoft", "onPrimary",
    "accent", "accentSoft", "onAccent", "clay",
    "success", "warning", "danger", "shadow",
}
BG_READING = ["canvas", "surface", "surfaceMuted", "surfaceRaised"]
BG_PRIMARY = ["canvas", "surface", "surfaceMuted", "primarySoft"]


def pairs() -> list[tuple[str, str, float, str]]:
    checks: list[tuple[str, str, float, str]] = []
    for bg in BG_READING:
        checks += [
            ("ink", bg, 7.0 if bg in ("canvas", "surface") else 4.5, "primary copy"),
            ("inkSecondary", bg, 4.5, "secondary copy"),
            ("inkMuted", bg, 4.5, "muted/helper copy"),
        ]
    for bg in BG_PRIMARY:
        checks += [
            ("primary", bg, 4.5, "primary used as text/icons or fill boundary"),
            ("primaryPressed", bg, 4.5, "pressed primary"),
        ]
    checks += [
        ("onPrimary", "primary", 4.5, "label on primary fill"),
        ("onPrimary", "primaryPressed", 4.5, "label on pressed primary fill"),
        ("inkInverse", "primary", 4.5, "legacy inverse label on primary"),
        ("onAccent", "accent", 4.5, "label on accent fill"),
        ("ink", "accentSoft", 4.5, "body copy on accentSoft tint"),
        ("inkMuted", "accentSoft", 4.5, "helper copy on accentSoft tint"),
    ]
    for role in ("clay", "success", "warning", "danger"):
        for bg in ("canvas", "surface", "surfaceMuted"):
            checks.append((role, bg, 4.5, f"{role} as status/accent text/icon"))
    return checks


def luminance(hex_color: str) -> float:
    value = hex_color.lstrip("#")
    channels = [int(value[i : i + 2], 16) / 255.0 for i in (0, 2, 4)]

    def linear(v: float) -> float:
        return v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4

    r, g, b = (linear(c) for c in channels)
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def contrast(a: str, b: str) -> float:
    hi, lo = sorted((luminance(a), luminance(b)), reverse=True)
    return (hi + 0.05) / (lo + 0.05)


def main() -> int:
    data = json.loads(TOKENS.read_text(encoding="utf-8"))
    checks = pairs()
    failures: list[str] = []
    print("Nanyang Fizz · final AppPalette colours · WCAG 2.1")
    for theme_id, theme in data["themes"].items():
        for mode_name in ("light", "dark"):
            mode = theme[mode_name]
            if set(mode) != FIELDS:
                failures.append(f"{theme_id}.{mode_name}: fields differ: {set(mode) ^ FIELDS}")
                continue
            ratios = []
            for fg, bg, minimum, role in checks:
                ratio = contrast(mode[fg], mode[bg])
                ratios.append((ratio, fg, bg))
                if ratio + 1e-9 < minimum:
                    failures.append(
                        f"{theme_id}.{mode_name}: {fg}/{bg} {ratio:.2f} < {minimum:.1f} ({role})"
                    )
            low = min(ratios)
            print(
                f"  {theme_id:6s} {mode_name:5s}  {len(checks):2d} pairs  "
                f"min {low[0]:5.2f}:1 ({low[1]}/{low[2]})  "
                f"primary/onPrimary {contrast(mode['primary'], mode['onPrimary']):5.2f}:1  "
                f"primary/canvas {contrast(mode['primary'], mode['canvas']):5.2f}:1"
            )
    if failures:
        print("\nFAILED:")
        for failure in failures:
            print("  -", failure)
        return 1
    print(f"\nAll {len(data['themes']) * 2 * len(checks)} checks passed across {len(data['themes']) * 2} palettes.")
    print("Not a substitute for the Flutter suite; the UI designer's code and tests remain authoritative.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
