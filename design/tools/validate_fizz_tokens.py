#!/usr/bin/env python3
"""Read-only WCAG 2.1 checks for the implemented Nanyang Fizz colour system.

Covers the 22 base ``AppPalette`` roles (v0.9.10 baseline: 38 pairs × 8 palettes
= 304 checks) plus the v0.9.11 multicolor extension ``AppFizzTheme`` (gradient,
pops/onPops, washes/onWashes: 19 extra pairs × 8 palettes = 152 checks; grand
total 456 checks across 8 palettes).

Run from lvyu-dev:
    python design/tools/validate_fizz_tokens.py
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
TOKENS = ROOT / "design" / "v0910" / "themes" / "nanyang-fizz.tokens.json"
FIELDS = {
    "canvas", "surface", "surfaceMuted", "surfaceRaised", "line", "lineSoft",
    "ink", "inkSecondary", "inkMuted", "inkInverse",
    "primary", "primaryPressed", "primarySoft", "onPrimary",
    "accent", "accentSoft", "onAccent", "clay",
    "success", "warning", "danger", "shadow",
}
MULTICOLOR_FIELDS = {"gradient", "onGradient", "pops", "onPops", "washes", "onWashes"}
BG_READING = ["canvas", "surface", "surfaceMuted", "surfaceRaised"]
BG_PRIMARY = ["canvas", "surface", "surfaceMuted", "primarySoft"]


def base_pairs() -> list[tuple[str, str, float, str]]:
    """The original 38 AppPalette pairs per palette (v0.9.10 baseline)."""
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


def multicolor_pairs() -> list[tuple[str, str, float, str]]:
    """v0.9.11 AppFizzTheme pairs per palette.

    Names use ``multicolor.*`` indices so they resolve against
    ``mode["multicolor"]`` instead of the base palette.
    """
    checks: list[tuple[str, str, float, str]] = []
    for i in range(3):
        checks.append(("multicolor.onGradient", f"multicolor.gradient.{i}", 4.5,
                       "hero copy on each gradient stop"))
    for i in range(4):
        checks.append((f"multicolor.onPops.{i}", f"multicolor.pops.{i}", 4.5,
                       "icon/label on solid pop fill"))
        checks.append((f"multicolor.onWashes.{i}", f"multicolor.washes.{i}", 4.5,
                       "copy on contrast wash block"))
        checks.append((f"multicolor.pops.{i}", "surface", 4.5,
                       "pop as text/icon on card surface"))
        checks.append((f"multicolor.pops.{i}", "surfaceRaised", 4.5,
                       "pop as nav/progress accent on raised surface"))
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


def resolve(mode: dict, path: str) -> str | None:
    """Resolve ``a.b`` or ``multicolor.pops.0`` to a hex colour."""
    if not path.startswith("multicolor."):
        value = mode.get(path)
        return value if isinstance(value, str) else None
    node: object = mode["multicolor"]
    for part in path.split(".")[1:]:
        if isinstance(node, dict):
            node = node.get(part)
        elif isinstance(node, list):
            try:
                node = node[int(part)]
            except (ValueError, IndexError):
                return None
        else:
            return None
    return node if isinstance(node, str) else None


def main() -> int:
    try:
        sys.stdout.reconfigure(encoding="utf-8")
    except (AttributeError, ValueError):
        pass
    data = json.loads(TOKENS.read_text(encoding="utf-8"))
    base_checks = base_pairs()
    extra_checks = multicolor_pairs()
    checks = base_checks + extra_checks
    failures: list[str] = []
    print("Nanyang Fizz · AppPalette + AppFizzTheme multicolor · WCAG 2.1 (v0.9.11)")
    for theme_id, theme in data["themes"].items():
        for mode_name in ("light", "dark"):
            mode = theme[mode_name]
            expected = FIELDS | {"multicolor"}
            if set(mode) != expected:
                failures.append(
                    f"{theme_id}.{mode_name}: fields differ: {set(mode) ^ expected}"
                )
                continue
            multi = mode["multicolor"]
            if not isinstance(multi, dict) or set(multi) != MULTICOLOR_FIELDS:
                failures.append(
                    f"{theme_id}.{mode_name}: multicolor fields differ: "
                    f"{set(multi) if isinstance(multi, dict) else type(multi)}"
                )
                continue
            if len(multi["gradient"]) < 3 or any(
                len(multi[key]) != 4
                for key in ("pops", "onPops", "washes", "onWashes")
            ):
                failures.append(f"{theme_id}.{mode_name}: multicolor lengths invalid")
                continue
            ratios = []
            base_low = None
            for index, (fg, bg, minimum, role) in enumerate(checks):
                fg_hex = resolve(mode, fg)
                bg_hex = resolve(mode, bg)
                if fg_hex is None or bg_hex is None:
                    failures.append(
                        f"{theme_id}.{mode_name}: cannot resolve {fg}/{bg}"
                    )
                    continue
                ratio = contrast(fg_hex, bg_hex)
                ratios.append((ratio, fg, bg))
                if index < len(base_checks):
                    if base_low is None or ratio < base_low[0]:
                        base_low = (ratio, fg, bg)
                if ratio + 1e-9 < minimum:
                    failures.append(
                        f"{theme_id}.{mode_name}: {fg}/{bg} {ratio:.2f} < "
                        f"{minimum:.1f} ({role})"
                    )
            low = min(ratios)
            multi_low = min(ratios[len(base_checks) :])
            print(
                f"  {theme_id:6s} {mode_name:5s}  {len(base_checks):2d} base + "
                f"{len(extra_checks):2d} multicolor = {len(checks):2d} pairs  "
                f"base min {base_low[0]:5.2f}:1 ({base_low[1]}/{base_low[2]})  "
                f"multicolor min {multi_low[0]:5.2f}:1 ({multi_low[1]}/{multi_low[2]})  "
                f"all min {low[0]:5.2f}:1"
            )
    if failures:
        print("\nFAILED:")
        for failure in failures:
            print("  -", failure)
        return 1
    total = len(data["themes"]) * 2 * len(checks)
    print(
        f"\nAll {total} checks passed across {len(data['themes']) * 2} palettes "
        f"({len(data['themes']) * 2 * len(base_checks)} baseline + "
        f"{len(data['themes']) * 2 * len(extra_checks)} multicolor)."
    )
    print("Not a substitute for the Flutter suite; the UI designer's code and tests remain authoritative.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
