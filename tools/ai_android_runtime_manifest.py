"""Pinned manifest for the Android arm64-v8a llama.cpp CPU runtime.

Imported by both ``fetch_ai_android_runtime.py`` (download/extract/verify) and
``verify_android_ai_runtime.py`` (ELF, dependency and APK checks). Standard
library only, so it runs on the GitHub Actions ubuntu-latest image without
third-party packages.
"""
from __future__ import annotations

import hashlib
from pathlib import Path

RELEASE_TAG = "b13465"
ARCHIVE_NAME = "llama-b13465-bin-android-arm64.tar.gz"
ARCHIVE_URL = (
    "https://github.com/ggml-org/llama.cpp/releases/download/"
    f"{RELEASE_TAG}/{ARCHIVE_NAME}"
)
ARCHIVE_SIZE = 88765901
ARCHIVE_SHA256 = "d9ad475b41cc7c19fd815d85700ae9faad1ed3d6846792fe98d807831b925791"
ARCHIVE_PREFIX = "llama-b13465"

ROOT = Path(__file__).resolve().parent.parent
OUTPUT_DIR = ROOT / "android" / "app" / "src" / "main" / "jniLibs" / "arm64-v8a"
CACHE_DIR = ROOT / "build" / "ai_runtime_cache"
CACHE_ARCHIVE = CACHE_DIR / ARCHIVE_NAME
LICENSES_DIR = ROOT / "android" / "app" / "src" / "main" / "assets" / "licenses" / "ai"

# Every bundled .so: exact unpacked size and SHA-256 from the official archive.
LIBS: dict[str, tuple[int, str]] = {
    "libllama.so": (
        47863968,
        "6ae4269509acfe264248c27aee78c14ca33c16b12efd156dab5df0d2f6ccb918",
    ),
    "libggml.so": (
        4930328,
        "6cf3a6f4b3b0502aad5714fe96f5ec3376747978f0fd18dbb5727195c0cbe6c2",
    ),
    "libggml-base.so": (
        8708960,
        "229c5639f1d8a12799ddb5ffc274952a995524154ff7184143cc0e36be98bf87",
    ),
    "libggml-cpu-android_armv8.0_1.so": (
        5819568,
        "fd25703bef30dbc10646a1e4b9a590d974d2f424e5e30900cc802874dbdc567c",
    ),
    "libggml-cpu-android_armv8.2_1.so": (
        6088176,
        "4511e042744d1ba4b6f1c27dcd0843a807aa67959cdd07dd505409f6dc8b41e2",
    ),
    "libggml-cpu-android_armv8.2_2.so": (
        6072832,
        "83bab315164b91099494adc100d3196e629354dfb801e6947932a090c605dbe1",
    ),
    "libggml-cpu-android_armv8.6_1.so": (
        6183048,
        "5c3706f4eff707eba1b6b038658e28c265e068825e10d7ebee5aceaaed4e55cf",
    ),
    "libggml-cpu-android_armv9.0_1.so": (
        6294752,
        "06929f2a4441cece8bd3f1d68051723e30e8bde2ce66b2a82e087b966073e288",
    ),
    "libggml-cpu-android_armv9.2_1.so": (
        6294760,
        "b54fda14cca5010f483c3740510c0235fcab020ce96cfc13aed60bc13435b7a7",
    ),
    "libggml-cpu-android_armv9.2_2.so": (
        6294776,
        "61db95779d6f0d6a18e7e04611438ad8ee2ac3e120408a794003dadd84266988",
    ),
}

LICENSE_FILES: dict[str, tuple[int, str]] = {
    "LICENSE-llama.cpp": (
        1078,
        "94f29bbed6a22c35b992c5c6ebf0e7c92f13b836b90f36f461c9cf2f0f1d010d",
    ),
    "LICENSE-LLVM-OpenMP": (
        19741,
        "fdad1758a9e1f9d5a81e18879b3406772115edc92c24bfa36b70c654f325e8e4",
    ),
}

# Standard Android NDK system libraries that bundled ELF objects may depend
# on. Project/local libraries (libllama.so, libggml*.so) must be listed in
# LIBS; anything else is rejected by the verifier.
ANDROID_SYSTEM_LIBS: frozenset[str] = frozenset(
    {
        "libc.so",
        "libm.so",
        "libdl.so",
        "liblog.so",
        "libandroid.so",
        "libOpenSLES.so",
        "libGLESv1_CM.so",
        "libGLESv2.so",
        "libEGL.so",
        "libvulkan.so",
        "libneuralnetworks.so",
        "libstdc++.so",
        "libc++_shared.so",
        "libz.so",
        "libmediandk.so",
        "libcamera2ndk.so",
    }
)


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
