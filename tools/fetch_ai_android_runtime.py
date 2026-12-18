#!/usr/bin/env python3
"""Fetch and verify the pinned llama.cpp Android arm64-v8a CPU runtime.

Standard library only. The only native output directory is:
    android/app/src/main/jniLibs/arm64-v8a/

It receives ten .so files (libllama.so, libggml.so, libggml-base.so and all
seven libggml-cpu-android_*.so variants) from the official llama.cpp b13465
Android arm64 archive. No other ABI directory is read or written. Model files
are NOT downloaded here; the app downloads GGUF models on demand.

Usage (no arguments):
    python tools/fetch_ai_android_runtime.py

Idempotent: when all ten installed libraries and the bundled licence assets
match their pinned size/SHA-256, exits 0 without network access. A verified
archive may be cached at:
    build/ai_runtime_cache/llama-b13465-bin-android-arm64.tar.gz
"""
from __future__ import annotations

import hashlib
import os
import shutil
import sys
import tarfile
import urllib.request
from pathlib import Path

# Make sibling import work when invoked as `python tools/fetch_ai_android_runtime.py`.
sys.path.insert(0, str(Path(__file__).resolve().parent))

from ai_android_runtime_manifest import (  # noqa: E402
    ARCHIVE_NAME,
    ARCHIVE_PREFIX,
    ARCHIVE_SHA256,
    ARCHIVE_SIZE,
    ARCHIVE_URL,
    CACHE_ARCHIVE,
    CACHE_DIR,
    LIBS,
    LICENSE_FILES,
    LICENSES_DIR,
    OUTPUT_DIR,
    file_matches,
    sha256_file,
)


def libs_complete() -> bool:
    return all(file_matches(OUTPUT_DIR / name, size, digest) for name, (size, digest) in LIBS.items())


def licenses_complete() -> bool:
    return all(
        file_matches(LICENSES_DIR / name, size, digest)
        for name, (size, digest) in LICENSE_FILES.items()
    )


def download_archive() -> Path:
    CACHE_DIR.mkdir(parents=True, exist_ok=True)
    if file_matches(CACHE_ARCHIVE, ARCHIVE_SIZE, ARCHIVE_SHA256):
        print(f"[ai-android] using verified cached archive: {CACHE_ARCHIVE}")
        return CACHE_ARCHIVE
    part = CACHE_ARCHIVE.with_suffix(CACHE_ARCHIVE.suffix + ".part")
    if part.exists():
        part.unlink()
    print(f"[ai-android] downloading {ARCHIVE_URL}")
    request = urllib.request.Request(
        ARCHIVE_URL, headers={"User-Agent": "luyu-ai-android-runtime-fetch/1.0"}
    )
    with urllib.request.urlopen(request, timeout=180) as response, part.open("wb") as sink:
        shutil.copyfileobj(response, sink, length=1024 * 1024)
    size = part.stat().st_size
    digest = sha256_file(part)
    if size != ARCHIVE_SIZE or digest != ARCHIVE_SHA256:
        part.unlink(missing_ok=True)
        raise RuntimeError(
            "archive verification failed: "
            f"size={size} (expected {ARCHIVE_SIZE}), sha256={digest} "
            f"(expected {ARCHIVE_SHA256})"
        )
    os.replace(part, CACHE_ARCHIVE)
    print(f"[ai-android] archive verified: {ARCHIVE_NAME} ({size} bytes)")
    return CACHE_ARCHIVE


def write_atomic(path: Path, data: bytes) -> None:
    tmp = path.with_suffix(path.suffix + ".tmp")
    tmp.write_bytes(data)
    os.replace(tmp, path)


def extract_runtime(archive: Path) -> None:
    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    with tarfile.open(archive, mode="r:gz") as bundle:
        # Index only exact, allow-listed archive members. Nothing is extracted
        # by path from the tar; bytes are written to pinned basenames only.
        wanted: dict[str, tarfile.TarInfo] = {}
        for member in bundle.getmembers():
            if not member.isfile():
                continue
            base = member.name.rsplit("/", 1)[-1]
            if base in LIBS:
                if base in wanted:
                    raise RuntimeError(f"duplicate {base} in official archive")
                if member.name != f"{ARCHIVE_PREFIX}/{base}":
                    raise RuntimeError(f"unexpected archive path for {base}: {member.name}")
                wanted[base] = member
        missing = sorted(set(LIBS) - set(wanted))
        if missing:
            raise RuntimeError(f"missing runtime libraries in official archive: {missing}")

        for name in LIBS:
            member = wanted[name]
            data = bundle.extractfile(member).read()
            size, digest = LIBS[name]
            if len(data) != size or sha256_file_bytes(data) != digest:
                raise RuntimeError(f"{name} failed individual size/SHA-256 validation")
            write_atomic(OUTPUT_DIR / name, data)
            print(f"[ai-android] extracted {name} ({size} bytes)")

        # llama.cpp MIT licence: keep the checked-in asset in sync with the
        # official archive. The LLVM OpenMP licence is checked below.
        license_member = None
        for member in bundle.getmembers():
            if member.isfile() and member.name == f"{ARCHIVE_PREFIX}/LICENSE":
                license_member = member
        if license_member is not None:
            LICENSES_DIR.mkdir(parents=True, exist_ok=True)
            license_bytes = bundle.extractfile(license_member).read()
            expected = LICENSE_FILES["LICENSE-llama.cpp"]
            if len(license_bytes) != expected[0] or sha256_file_bytes(license_bytes) != expected[1]:
                raise RuntimeError("llama.cpp LICENSE from archive does not match pinned asset")
            if not file_matches(LICENSES_DIR / "LICENSE-llama.cpp", *expected):
                write_atomic(LICENSES_DIR / "LICENSE-llama.cpp", license_bytes)
                print("[ai-android] refreshed assets/licenses/ai/LICENSE-llama.cpp")


def sha256_file_bytes(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def ensure_license_assets() -> None:
    missing = [name for name in LICENSE_FILES if not (LICENSES_DIR / name).is_file()]
    if missing:
        raise RuntimeError(
            "missing tracked licence assets under "
            f"{LICENSES_DIR}: {missing}"
        )
    for name, (size, digest) in LICENSE_FILES.items():
        if not file_matches(LICENSES_DIR / name, size, digest):
            raise RuntimeError(f"licence asset failed validation: {LICENSES_DIR / name}")


def main(argv: list[str]) -> int:
    if len(argv) > 1:
        print("usage: python tools/fetch_ai_android_runtime.py (no arguments)", file=sys.stderr)
        return 64
    if libs_complete() and licenses_complete():
        print(f"[ai-android] runtime already complete and verified: {OUTPUT_DIR}")
        return 0
    archive = download_archive()
    if not libs_complete():
        extract_runtime(archive)
    ensure_license_assets()
    if not libs_complete():
        print("[ai-android] error: runtime libraries still missing or invalid", file=sys.stderr)
        return 1
    total = sum(size for size, _ in LIBS.values())
    print(
        f"[ai-android] done: {len(LIBS)} arm64-v8a libraries ({total} bytes) installed to "
        f"{OUTPUT_DIR}; licences under {LICENSES_DIR}"
    )
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main(sys.argv))
    except Exception as error:  # noqa: BLE001 - top-level CLI diagnostic
        print(f"[ai-android] error: {error}", file=sys.stderr)
        raise SystemExit(1)
