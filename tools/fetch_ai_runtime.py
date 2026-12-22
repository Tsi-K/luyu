#!/usr/bin/env python3
"""Fetch and verify the pinned llama.cpp CPU runtime for Windows x64.

Only the standard library is used. The only output directory is:
    windows/ai_runtime/win-x64/

It receives the 18 DLLs required by ``lib/ai/llama_cpp_ffi.dart`` plus the
llama.cpp MIT licence and the LLVM OpenMP licence (from the official archive).
The model is NOT downloaded here; models are downloaded on demand by the app.

Usage (no arguments):
    python tools/fetch_ai_runtime.py

The script is idempotent: when every output file already matches its expected
size and SHA-256 it exits 0 without network access. A pre-downloaded official
archive may be placed at ``build/ai_runtime_cache/<archive name>`` to avoid a
network fetch; it is verified against the same pinned SHA-256.
"""
from __future__ import annotations

import hashlib
import os
import shutil
import sys
import urllib.request
import zipfile
from pathlib import Path

RELEASE_TAG = "b13465"
ARCHIVE_NAME = "llama-b13465-bin-win-cpu-x64.zip"
ARCHIVE_URL = (
    "https://github.com/ggml-org/llama.cpp/releases/download/"
    f"{RELEASE_TAG}/{ARCHIVE_NAME}"
)
ARCHIVE_SIZE = 27690439
ARCHIVE_SHA256 = "0561a1aa8ec8f4ae3417f272be7ff2b9071460ba9e2baefce8b48203cdd33be5"

ROOT = Path(__file__).resolve().parent.parent
OUTPUT_DIR = ROOT / "windows" / "ai_runtime" / "win-x64"
CACHE_DIR = ROOT / "build" / "ai_runtime_cache"
CACHE_ZIP = CACHE_DIR / ARCHIVE_NAME

# Every runtime DLL is pinned individually; no archive member is extracted
# unless it is in this allow-list.
DLLS: dict[str, tuple[int, str]] = {
    "ggml-base.dll": (889856, "2cf48061c8703a55365bbd7c6a4e0fc868ea7b83df9ddc72dee9834f73b910eb"),
    "ggml-cpu-alderlake.dll": (1545216, "cda51238ade0c19d07e1343dda83eab2db6108470925eb964d6ddb87d6d2d3aa"),
    "ggml-cpu-cannonlake.dll": (1782784, "b7bec92734cb33c761534a3285a9692dbf5f35e9943c3f6ce9c0ca2587f57660"),
    "ggml-cpu-cascadelake.dll": (1753088, "7a42b26d5d85f2c52dcce5d17eaf77cc7f51a6a68a98499d09e70c180825462e"),
    "ggml-cpu-cooperlake.dll": (1762304, "45ce2b7d4fbced876c9ca18e3a2f2f6eeb60745e6d991d9b5a8b2b244887795c"),
    "ggml-cpu-haswell.dll": (1553920, "d715bcb8b78cbc9b0e4ea6bd5d1f575f4ae07f9fdf1f01210a0daeb2535301f1"),
    "ggml-cpu-icelake.dll": (1761280, "2db3e27706b884c23cfdb1e2b80840ccb3d008d27a8fef9590b586c68f5e8ae9"),
    "ggml-cpu-ivybridge.dll": (1419264, "591f70af0352e4ff502a10f10cfed21d4a3b73419593c01f29fb0e8150e8167a"),
    "ggml-cpu-piledriver.dll": (1415168, "f54a016af51308c1407845f3f6d624c7d440ea5fda74c753e85fbd44098ec4f5"),
    "ggml-cpu-sandybridge.dll": (1391616, "7d7b617c40d8c45168cfce6a00a4d776891f500cbf5bf7d4bed9147a903c73e8"),
    "ggml-cpu-sapphirerapids.dll": (2039808, "038a0a301096bea0283a90ca16b2b6620d761e66502d863337652e8808609084"),
    "ggml-cpu-skylakex.dll": (1774592, "ffb81f06e3fd44e992c2d82b3524188b74ba50a2c80dc4220b177089ae64ab27"),
    "ggml-cpu-sse42.dll": (1013760, "52e3b139aae04a10ec3029416dea348d5f9e644716f85b115f0751dda3fdf3ad"),
    "ggml-cpu-x64.dll": (1001472, "0b586a0dc539a5ba11d7bfcf9480b9a034ff318cec08f3089198d4c2d6d83c57"),
    "ggml-cpu-zen4.dll": (1770496, "6afba4bd87870783dcb23dc6e57eb74cc96e6c1951344fd748a1d5e16b52ea5c"),
    "ggml.dll": (78848, "43b0e2ba32fa495ef6b4bc3408b36117edae1c32be61e8baacff695b52efedbd"),
    "libomp.dll": (856064, "1e4222f195d84e7355109d778e751dfe3c085e42c947f7fe3d7853181329dd40"),
    "llama.dll": (4552192, "d57d2f6a91c1d8f6e1da394270c00a0851115d01289edb6dbb3bb74756447180"),
}

# LICENSE-LLVM-OpenMP is extracted from the archive; the llama.cpp MIT licence
# is not in that zip, so its pinned upstream text is embedded here.
LLVM_LICENSE_NAME = "LICENSE-LLVM-OpenMP"
LLVM_LICENSE_SIZE = 19741
LLVM_LICENSE_SHA256 = "fdad1758a9e1f9d5a81e18879b3406772115edc92c24bfa36b70c654f325e8e4"
LLAMA_LICENSE_NAME = "LICENSE-llama.cpp"
LLAMA_LICENSE_SHA256 = "94f29bbed6a22c35b992c5c6ebf0e7c92f13b836b90f36f461c9cf2f0f1d010d"
LLAMA_LICENSE_TEXT = """MIT License

Copyright (c) 2023-2026 The ggml authors

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
"""


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def file_matches(path: Path, size: int, sha256: str) -> bool:
    return (
        path.is_file()
        and path.stat().st_size == size
        and sha256_file(path) == sha256
    )


def output_complete() -> bool:
    for name, (size, digest) in DLLS.items():
        if not file_matches(OUTPUT_DIR / name, size, digest):
            return False
    return (
        file_matches(
            OUTPUT_DIR / LLAMA_LICENSE_NAME,
            len(LLAMA_LICENSE_TEXT.encode("utf-8")),
            LLAMA_LICENSE_SHA256,
        )
        and file_matches(OUTPUT_DIR / LLVM_LICENSE_NAME, LLVM_LICENSE_SIZE, LLVM_LICENSE_SHA256)
    )


def download_archive() -> Path:
    CACHE_DIR.mkdir(parents=True, exist_ok=True)
    if file_matches(CACHE_ZIP, ARCHIVE_SIZE, ARCHIVE_SHA256):
        print(f"[ai] using verified cached archive: {CACHE_ZIP}")
        return CACHE_ZIP
    part = CACHE_ZIP.with_suffix(CACHE_ZIP.suffix + ".part")
    if part.exists():
        part.unlink()
    print(f"[ai] downloading {ARCHIVE_URL}")
    request = urllib.request.Request(
        ARCHIVE_URL, headers={"User-Agent": "lvyu-ai-runtime-fetch/1.0"}
    )
    with urllib.request.urlopen(request, timeout=120) as response, part.open("wb") as sink:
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
    os.replace(part, CACHE_ZIP)
    print(f"[ai] archive verified: {ARCHIVE_NAME} ({size} bytes)")
    return CACHE_ZIP


def write_atomic(path: Path, data: bytes) -> None:
    tmp = path.with_suffix(path.suffix + ".tmp")
    tmp.write_bytes(data)
    os.replace(tmp, path)


def extract_archive(archive: Path) -> None:
    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(archive) as bundle:
        names = set(bundle.namelist())
        selected = list(DLLS)
        if LLVM_LICENSE_NAME not in names:
            raise RuntimeError(f"{LLVM_LICENSE_NAME} missing from official archive")
        for name in selected:
            if name not in names:
                raise RuntimeError(f"{name} missing from official archive")
            size, digest = DLLS[name]
            data = bundle.read(name)
            if len(data) != size or hashlib.sha256(data).hexdigest() != digest:
                raise RuntimeError(f"{name} failed individual size/SHA-256 validation")
            write_atomic(OUTPUT_DIR / name, data)
            print(f"[ai] extracted {name} ({size} bytes)")
        llvm = bundle.read(LLVM_LICENSE_NAME)
        if hashlib.sha256(llvm).hexdigest() != LLVM_LICENSE_SHA256:
            raise RuntimeError(f"{LLVM_LICENSE_NAME} failed SHA-256 validation")
        write_atomic(OUTPUT_DIR / LLVM_LICENSE_NAME, llvm)
        print(f"[ai] extracted {LLVM_LICENSE_NAME} ({len(llvm)} bytes)")
    llama_license = LLAMA_LICENSE_TEXT.encode("utf-8")
    if hashlib.sha256(llama_license).hexdigest() != LLAMA_LICENSE_SHA256:
        raise RuntimeError("embedded llama.cpp licence text failed validation")
    write_atomic(OUTPUT_DIR / LLAMA_LICENSE_NAME, llama_license)
    print(f"[ai] wrote {LLAMA_LICENSE_NAME} ({len(llama_license)} bytes)")


def main(argv: list[str]) -> int:
    if len(argv) > 1:
        print("usage: python tools/fetch_ai_runtime.py (no arguments)", file=sys.stderr)
        return 64
    if output_complete():
        print(f"[ai] runtime already complete and verified: {OUTPUT_DIR}")
        return 0
    archive = download_archive()
    extract_archive(archive)
    if not output_complete():
        print("[ai] error: files still missing or invalid after extraction", file=sys.stderr)
        return 1
    print(
        f"[ai] done: {len(DLLS)} DLLs + 2 licences installed to {OUTPUT_DIR} "
        f"(llama.cpp {RELEASE_TAG} CPU x64)"
    )
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main(sys.argv))
    except Exception as error:  # noqa: BLE001 - top-level CLI diagnostic
        print(f"[ai] error: {error}", file=sys.stderr)
        raise SystemExit(1)
