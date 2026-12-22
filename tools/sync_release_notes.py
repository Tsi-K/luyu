"""把当前版本的单语中文发布说明同步到安装包内置资源（「关于 / 升级公告」展示）。

用法：python tools/sync_release_notes.py [version]
例如 `v0.9.8` 或 `0.9.8`；省略时读取 pubspec.yaml 的版本核心。
严格按 UTF-8 读取并验证，避免编辑器或终端代码页把中文写坏；
资源缺失、为空或非法 UTF-8 会直接失败，不让损坏内容进入发布包。
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PUBSPEC = ROOT / "pubspec.yaml"
TARGET = ROOT / "assets" / "release_notes" / "notes.md"


def resolve_version(raw: str | None) -> str:
    if raw and raw.strip():
        value = raw.strip()
        return value[1:] if value.startswith("v") else value
    text = PUBSPEC.read_text(encoding="utf-8")
    match = re.search(r"^version:\s*(\d+\.\d+\.\d+)", text, flags=re.MULTILINE)
    if not match:
        raise SystemExit("pubspec.yaml has no three-part version")
    return match.group(1)


def main(argv: list[str]) -> int:
    version = resolve_version(argv[1] if len(argv) > 1 else None)
    source = ROOT / "docs" / f"release-notes-v{version}.md"
    if not source.is_file():
        print(
            f"Missing single-language release notes: docs/release-notes-v{version}.md",
            file=sys.stderr,
        )
        return 1
    raw = source.read_bytes()
    try:
        text = raw.decode("utf-8", errors="strict")
    except UnicodeDecodeError as exc:
        print(f"Release notes are not valid UTF-8: {exc}", file=sys.stderr)
        return 1
    if not text.strip():
        print("Release notes are empty", file=sys.stderr)
        return 1
    TARGET.parent.mkdir(parents=True, exist_ok=True)
    TARGET.write_bytes(raw)
    print(
        f"Synced docs/release-notes-v{version}.md -> "
        f"assets/release_notes/notes.md ({len(raw)} bytes)"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
