#!/usr/bin/env python3
"""Create a clean, self-contained source archive for the Lvyu project.

The archive gets one top-level ``lvyu-dev/`` directory, so extracting it does not
scatter files into the current directory. Generated build caches, the old
release folder, VCS metadata and machine-specific SDK paths are excluded.

Ignored-but-required local build inputs that are present in this checkout are
included on purpose: the Gradle wrapper, the Windows/Android AI runtimes and
the Android release keystore. This makes the archive usable without first
having to download those files again. ``flutter pub get`` is still required
after extraction because package caches contain machine-specific paths.

Usage (from lvyu-dev, standard-library Python 3):
    python scripts/package_project.py
    python scripts/package_project.py --web
    python scripts/package_project.py --output D:/deliveries

``--web`` additionally packages an existing ``build/web`` directory as the
runnable offline web bundle. Run ``flutter build web --release --no-pub``
first. The extra zip has ``index.html`` at its root and matches the naming
used by GitHub Releases (``lvyu-web-<version>.zip``).
"""

from __future__ import annotations

import argparse
import hashlib
import re
import sys
import zipfile
from dataclasses import dataclass
from pathlib import Path


ROOT = Path(__file__).resolve().parent.parent
TOP_DIR = "lvyu-dev"

# Directories that are never part of a source delivery. Most are generated or
# IDE/VCS metadata; build output belongs in release artifacts instead.
EXCLUDED_DIRS = {
    ".git",
    ".dart_tool",
    ".idea",
    ".pub-cache",
    ".pub",
    "build",
    "release",
    "coverage",
    "__pycache__",
    ".sass-cache",
}
EXCLUDED_RELATIVE_DIRS = {
    "android/.gradle",
    "android/captures",
    "android/app/debug",
    "android/app/profile",
    "android/app/release",
    "ios/Pods",
    "ios/.symlinks",
    "ios/Flutter/ephemeral",
    "windows/flutter/ephemeral",
    "design/.tools",
}
EXCLUDED_FILES = {
    ".flutter-plugins",
    ".flutter-plugins-dependencies",
    "android/local.properties",
    "android/key.properties",
    "ios/Flutter/Generated.xcconfig",
    "ios/Flutter/flutter_export_environment.sh",
    "ios/Runner/GeneratedPluginRegistrant.h",
    "ios/Runner/GeneratedPluginRegistrant.m",
    "web/flutter_service_worker.js",
}
EXCLUDED_SUFFIXES = {".iml", ".log", ".pyc", ".pyo", ".swp"}
EXCLUDED_NAMES = {".DS_Store", "Thumbs.db"}


@dataclass(frozen=True)
class PackageResult:
    path: Path
    checksum_path: Path
    sha256: str
    files: int
    source_bytes: int
    archive_bytes: int


def project_version() -> str:
    text = (ROOT / "pubspec.yaml").read_text(encoding="utf-8")
    match = re.search(r"^version:\s*([0-9]+\.[0-9]+\.[0-9]+)(?:\+[0-9]+)?\s*$", text, re.M)
    if not match:
        raise SystemExit("Cannot read version from pubspec.yaml")
    return match.group(1)


def _excluded(rel: Path) -> bool:
    posix = rel.as_posix()
    if posix in EXCLUDED_FILES:
        return True
    if rel.name in EXCLUDED_NAMES or rel.suffix.lower() in EXCLUDED_SUFFIXES:
        return True
    return any(posix == d or posix.startswith(d + "/") for d in EXCLUDED_RELATIVE_DIRS)


def source_files() -> list[Path]:
    """Return sorted regular files, relative to ROOT, for the source bundle."""
    files: list[Path] = []
    for path in ROOT.rglob("*"):
        if not path.is_file() or path.is_symlink():
            continue
        rel = path.relative_to(ROOT)
        if any(part in EXCLUDED_DIRS for part in rel.parts[:-1]):
            continue
        if _excluded(rel):
            continue
        files.append(rel)
    return sorted(files, key=lambda p: p.as_posix())


def _sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def _write_checksum(archive: Path) -> Path:
    digest = _sha256(archive)
    checksum = archive.with_name(archive.name + ".sha256")
    checksum.write_text(f"{digest}  {archive.name}\n", encoding="utf-8", newline="\n")
    return checksum


def package_source(output_dir: Path) -> PackageResult:
    output_dir.mkdir(parents=True, exist_ok=True)
    version = project_version()
    archive = output_dir / f"{TOP_DIR}-{version}-source.zip"
    files = [
        rel
        for rel in source_files()
        if not (ROOT / rel).resolve().is_relative_to(output_dir)
    ]
    source_bytes = sum((ROOT / rel).stat().st_size for rel in files)
    with zipfile.ZipFile(
        archive, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=9
    ) as zf:
        for rel in files:
            abs_path = ROOT / rel
            info = zipfile.ZipInfo.from_file(abs_path, f"{TOP_DIR}/{rel.as_posix()}")
            # Keep the full POSIX mode (file type + executable bits) in the zip.
            marker = abs_path.stat().st_mode << 16
            if marker:
                info.external_attr = marker
            info.compress_type = zipfile.ZIP_DEFLATED
            info._compresslevel = 9
            with abs_path.open("rb") as source, zf.open(info, "w") as target:
                while chunk := source.read(1024 * 1024):
                    target.write(chunk)
    checksum = _write_checksum(archive)
    print(
        f"Source bundle: {archive} ({len(files)} files, "
        f"{source_bytes / 1048576:.1f} MB payload, "
        f"{archive.stat().st_size / 1048576:.1f} MB zip)"
    )
    print(f"SHA-256: {checksum.read_text(encoding='utf-8').split()[0]}")
    return PackageResult(
        path=archive,
        checksum_path=checksum,
        sha256=_sha256(archive),
        files=len(files),
        source_bytes=source_bytes,
        archive_bytes=archive.stat().st_size,
    )


def package_web(output_dir: Path) -> PackageResult:
    """Package an existing Flutter web build without a redundant top folder."""
    web_build = ROOT / "build" / "web"
    if not (web_build / "index.html").is_file():
        raise SystemExit(
            "build/web/index.html is missing; run `flutter build web --release --no-pub` first"
        )
    output_dir.mkdir(parents=True, exist_ok=True)
    version = project_version()
    archive = output_dir / f"lvyu-web-{version}.zip"
    files = sorted(
        (p for p in web_build.rglob("*") if p.is_file()),
        key=lambda p: p.relative_to(web_build).as_posix(),
    )
    with zipfile.ZipFile(
        archive, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=6
    ) as zf:
        for path in files:
            zf.write(path, path.relative_to(web_build).as_posix())
    checksum = _write_checksum(archive)
    print(
        f"Web bundle: {archive} ({len(files)} files, "
        f"{archive.stat().st_size / 1048576:.1f} MB zip)"
    )
    print(f"SHA-256: {checksum.read_text(encoding='utf-8').split()[0]}")
    return PackageResult(
        path=archive,
        checksum_path=checksum,
        sha256=_sha256(archive),
        files=len(files),
        source_bytes=sum(p.stat().st_size for p in files),
        archive_bytes=archive.stat().st_size,
    )


def verify_archive(result: PackageResult, prefix: str | None = None) -> None:
    with zipfile.ZipFile(result.path) as zf:
        bad = zf.testzip()
        if bad is not None:
            raise SystemExit(f"CRC check failed for {bad}")
        names = zf.namelist()
        if prefix is not None and any(not name.startswith(prefix) for name in names):
            raise SystemExit("Source archive contains a path outside its top-level folder")
        if "lvyu-dev/pubspec.yaml" in names and not any(
            name.startswith("lvyu-dev/android/gradle/wrapper/") for name in names
        ):
            raise SystemExit("Source archive lost its Gradle wrapper")
    if _sha256(result.path) != result.sha256:
        raise SystemExit("Archive SHA-256 changed while still being packaged")
    print(f"Verified zip CRC and SHA-256: {result.files} entries")


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument(
        "--output",
        type=Path,
        default=ROOT / "release",
        help="output directory (default: lvyu-dev/release)",
    )
    parser.add_argument(
        "--web",
        action="store_true",
        help="also package an existing build/web as lvyu-web-<version>.zip",
    )
    args = parser.parse_args(argv)
    output_dir: Path = args.output.resolve()
    if output_dir == ROOT or output_dir == ROOT / "build":
        raise SystemExit("Refusing to write packages into the project root or build cache")
    source = package_source(output_dir)
    verify_archive(source, prefix=f"{TOP_DIR}/")
    if args.web:
        web = package_web(output_dir)
        verify_archive(web)
    return 0


if __name__ == "__main__":
    sys.exit(main())
