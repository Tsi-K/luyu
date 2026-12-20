#!/usr/bin/env python3
"""Combine trilingual docs/release-notes-v<version>*.md into one Release body.

Order: English, 简体中文, Bahasa Melayu. The workflow requires all three files
for new releases; --allow-missing-translations is available for local previews
or historical archives.
"""
from __future__ import annotations

import argparse
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DOCS = ROOT / "docs"

LANGS = (
    ("en", "English", "english"),
    ("zh", "简体中文", "zh"),
    ("ms", "Bahasa Melayu", "ms"),
)


def normalize_version(tag: str) -> str:
    value = tag.strip()
    return value[1:] if value.lower().startswith("v") else value


def note_path(version: str, suffix: str) -> Path:
    return DOCS / f"release-notes-v{version}{suffix}.md"


def body_without_title(text: str) -> str:
    lines = text.lstrip("\ufeff\n").splitlines()
    if lines and lines[0].startswith("# "):
        lines = lines[1:]
    while lines and not lines[0].strip():
        lines.pop(0)
    while lines and not lines[-1].strip():
        lines.pop()
    return "\n".join(lines)


def build(version: str, allow_missing: bool) -> str:
    sources: dict[str, str] = {}
    missing: list[Path] = []
    for key, _label, _anchor in LANGS:
        suffix = "" if key == "zh" else f".{key}"
        path = note_path(version, suffix)
        if path.exists():
            sources[key] = body_without_title(path.read_text(encoding="utf-8"))
        else:
            missing.append(path)
    if missing and not allow_missing:
        names = ", ".join(str(p.relative_to(ROOT)) for p in missing)
        raise SystemExit(f"[release-notes] missing trilingual docs: {names}")
    if not sources:
        raise SystemExit(f"[release-notes] no release notes found for v{version}")

    out = [
        f"# Luyu (旅语) v{version}",
        "",
        "**Language / 语言 / Bahasa:** "
        + " · ".join(
            f"[{label}](#{anchor})"
            for key, label, anchor in LANGS
            if key in sources
        ),
        "",
    ]
    for key, label, anchor in LANGS:
        if key not in sources:
            continue
        out += [
            f'<a id="{anchor}"></a>',
            "",
            f"## {label}",
            "",
            sources[key],
            "",
            "---",
            "",
        ]
    # Drop the final separator, keep trailing newline.
    if out and out[-1] == "":
        out.pop()
    if out and out[-1] == "---":
        out.pop()
    return "\n".join(out).rstrip() + "\n"


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("tag", help="Release tag or version, e.g. v0.9.3")
    parser.add_argument("--out", help="Output path; stdout when omitted")
    parser.add_argument(
        "--allow-missing-translations",
        action="store_true",
        help="Include only the languages that exist (for local previews)",
    )
    args = parser.parse_args()
    version = normalize_version(args.tag)
    if not version:
        raise SystemExit("tag/version is required")
    text = build(version, args.allow_missing_translations)
    if args.out:
        out = Path(args.out)
        out.parent.mkdir(parents=True, exist_ok=True)
        out.write_text(text, encoding="utf-8")
        print(f"wrote {out} ({len(text)} chars, {len(text.splitlines())} lines)")
    else:
        sys.stdout.write(text)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
