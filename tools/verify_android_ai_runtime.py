#!/usr/bin/env python3
"""Verify bundled Android arm64-v8a llama.cpp runtime libraries (stdlib only).

Two modes:
  python tools/verify_android_ai_runtime.py
      Verify android/app/src/main/jniLibs/arm64-v8a/ (ELF + dependencies).
  python tools/verify_android_ai_runtime.py --apk path/to/app-release.apk
      Verify the built APK contains every expected library under
      lib/arm64-v8a/, none under other ABIs, the licence assets under
      assets/licenses/ai/, ELF64 AArch64 / 16KB PT_LOAD alignment, and that
      stored native libraries are 16KB-aligned in the ZIP.

No third-party Python packages are required, so this can run directly on the
GitHub Actions ubuntu-latest image after `flutter build apk --release`.
"""
from __future__ import annotations

import argparse
import hashlib
import os
import struct
import sys
import zipfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from ai_android_runtime_manifest import (  # noqa: E402
    ANDROID_SYSTEM_LIBS,
    LIBS,
    LICENSE_FILES,
    OUTPUT_DIR,
)

EM_AARCH64 = 183
ET_DYN = 3
PT_LOAD = 1
PT_DYNAMIC = 2
DT_NULL = 0
DT_NEEDED = 1
DT_STRTAB = 5
DT_STRSZ = 10
DT_SONAME = 14
PAGE_16K = 16384
OTHER_ABIS = ("armeabi-v7a", "armeabi", "x86", "x86_64")


class VerifyError(Exception):
    pass


def _vaddr_to_offset(vaddr: int, loads: list[tuple[int, int, int, int]]) -> int | None:
    for start, memsz, offset, _align in loads:
        if start <= vaddr < start + memsz:
            return offset + (vaddr - start)
    return None


def parse_elf_aarch64(data: bytes, label: str) -> dict[str, object]:
    if len(data) < 64 or data[:4] != b"\x7fELF":
        raise VerifyError(f"{label}: not an ELF file")
    if data[4] != 2 or data[5] != 1:
        raise VerifyError(f"{label}: expected ELF64 little-endian")
    (
        e_type,
        e_machine,
        _e_version,
        _e_entry,
        e_phoff,
        _e_shoff,
        _e_flags,
        _e_ehsize,
        e_phentsize,
        e_phnum,
        _e_shentsize,
        _e_shnum,
        _e_shstrndx,
    ) = struct.unpack_from("<HHIQQQIHHHHHH", data, 16)
    if e_machine != EM_AARCH64:
        raise VerifyError(f"{label}: e_machine={e_machine}, expected EM_AARCH64 ({EM_AARCH64})")
    if e_type != ET_DYN:
        raise VerifyError(f"{label}: e_type={e_type}, expected ET_DYN shared object")
    if e_phoff <= 0 or e_phnum <= 0 or e_phentsize < 56:
        raise VerifyError(f"{label}: missing or invalid program header table")

    loads: list[tuple[int, int, int, int]] = []
    dynamic: tuple[int, int] | None = None
    for index in range(e_phnum):
        offset = e_phoff + index * e_phentsize
        if offset + 56 > len(data):
            raise VerifyError(f"{label}: program header {index} is out of bounds")
        p_type, _p_flags, p_offset, p_vaddr, _p_paddr, p_filesz, p_memsz, p_align = (
            struct.unpack_from("<IIQQQQQQ", data, offset)
        )
        if p_type == PT_LOAD:
            loads.append((p_vaddr, p_memsz, p_offset, p_align))
        elif p_type == PT_DYNAMIC:
            dynamic = (p_offset, p_filesz)
    if not loads:
        raise VerifyError(f"{label}: no PT_LOAD segments")

    bad_align = [align for _s, _m, _o, align in loads if align < PAGE_16K or align & (align - 1)]
    if bad_align:
        raise VerifyError(
            f"{label}: PT_LOAD p_align must be a power of two >= 16KB, got {sorted(set(bad_align))}"
        )
    min_align = min(align for _s, _m, _o, align in loads)

    if dynamic is None:
        raise VerifyError(f"{label}: no PT_DYNAMIC segment")
    dyn_offset, dyn_size = dynamic
    if dyn_offset + dyn_size > len(data):
        raise VerifyError(f"{label}: PT_DYNAMIC is out of bounds")

    needed_offsets: list[int] = []
    strtab_addr: int | None = None
    strsz: int | None = None
    soname_offset: int | None = None
    for position in range(dyn_offset, dyn_offset + dyn_size, 16):
        if position + 16 > len(data):
            break
        tag, value = struct.unpack_from("<qQ", data, position)
        if tag == DT_NULL:
            break
        if tag == DT_NEEDED:
            needed_offsets.append(value)
        elif tag == DT_STRTAB:
            strtab_addr = value
        elif tag == DT_STRSZ:
            strsz = value
        elif tag == DT_SONAME:
            soname_offset = value
    if strtab_addr is None or strsz is None:
        raise VerifyError(f"{label}: missing DT_STRTAB/DT_STRSZ")
    strtab_offset = _vaddr_to_offset(strtab_addr, loads)
    if strtab_offset is None or strtab_offset + strsz > len(data):
        raise VerifyError(f"{label}: DT_STRTAB is not mapped by PT_LOAD")

    def read_string(string_offset: int) -> str:
        if string_offset >= strsz:
            raise VerifyError(f"{label}: string offset {string_offset} outside DT_STRTAB")
        start = strtab_offset + string_offset
        end = data.find(b"\x00", start, strtab_offset + strsz)
        if end < 0:
            raise VerifyError(f"{label}: unterminated dynamic string")
        try:
            return data[start:end].decode("utf-8")
        except UnicodeDecodeError as error:
            raise VerifyError(f"{label}: non-UTF-8 dynamic string: {error}") from error

    needed = [read_string(offset) for offset in needed_offsets]
    soname = read_string(soname_offset) if soname_offset is not None else None
    return {
        "needed": needed,
        "min_load_align": min_align,
        "soname": soname,
        "load_segments": len(loads),
    }


def validate_library(name: str, data: bytes, present: set[str]) -> dict[str, object]:
    if name not in LIBS:
        raise VerifyError(f"{name}: not in pinned runtime manifest")
    expected_size, expected_sha = LIBS[name]
    if len(data) != expected_size:
        raise VerifyError(f"{name}: size {len(data)} != expected {expected_size}")
    digest = hashlib.sha256(data).hexdigest()
    if digest != expected_sha:
        raise VerifyError(f"{name}: SHA-256 mismatch ({digest})")
    info = parse_elf_aarch64(data, name)
    needed = info["needed"]
    assert isinstance(needed, list)
    for dependency in needed:
        if dependency in LIBS:
            if dependency not in present:
                raise VerifyError(f"{name}: missing same-directory dependency {dependency}")
        elif dependency not in ANDROID_SYSTEM_LIBS:
            raise VerifyError(
                f"{name}: dependency {dependency!r} is neither bundled same-directory "
                "nor an allowed Android system library"
            )
    return info


def verify_directory(directory: Path) -> None:
    print(f"[verify-ai-android] checking directory: {directory}")
    if not directory.is_dir():
        raise VerifyError(f"runtime directory does not exist: {directory}")
    files = {entry.name for entry in directory.iterdir() if entry.is_file()}
    missing = sorted(set(LIBS) - files)
    if missing:
        raise VerifyError(f"missing libraries: {missing}")
    unexpected = sorted(name for name in files if name.endswith(".so") and name not in LIBS)
    if unexpected:
        raise VerifyError(f"unexpected .so files in runtime directory: {unexpected}")
    present = set(LIBS)
    for name in LIBS:
        data = (directory / name).read_bytes()
        info = validate_library(name, data, present)
        align = info["min_load_align"]
        print(f"  OK {name}: AArch64 ELF64, PT_LOAD align={align}, needed={info['needed']}")
    print(
        f"[verify-ai-android] PASS: {len(LIBS)} libraries, all ELF64 AArch64 ET_DYN, "
        f"all PT_LOAD >= {PAGE_16K} aligned, dependencies only bundled/system"
    )


def _local_header_data_offset(apk_path: Path, info: zipfile.ZipInfo) -> int:
    with apk_path.open("rb") as handle:
        handle.seek(info.header_offset)
        header = handle.read(30)
    if len(header) != 30:
        raise VerifyError(f"APK: truncated local header for {info.filename}")
    signature, _ver, _flags, _method, _time, _date, _crc, _csize, _usize, name_len, extra_len = (
        struct.unpack("<IHHHHHIIIHH", header)
    )
    if signature != 0x04034B50:
        raise VerifyError(f"APK: bad local header signature for {info.filename}")
    return info.header_offset + 30 + name_len + extra_len


def verify_apk(apk_path: Path) -> None:
    print(f"[verify-ai-android] checking APK: {apk_path}")
    if not apk_path.is_file():
        raise VerifyError(f"APK does not exist: {apk_path}")
    with zipfile.ZipFile(apk_path) as archive_names:
        names = set(archive_names.namelist())
        present = set(LIBS)
        missing = [name for name in LIBS if f"lib/arm64-v8a/{name}" not in names]
        if missing:
            raise VerifyError(f"APK missing arm64-v8a libraries: {missing}")
        others: list[str] = []
        for name in LIBS:
            for abi in OTHER_ABIS:
                entry = f"lib/{abi}/{name}"
                if entry in names:
                    others.append(entry)
        if others:
            raise VerifyError(f"APK unexpectedly bundles AI runtime in other ABIs: {others}")

        stored: list[str] = []
        compressed: list[str] = []
        for name in LIBS:
            entry_name = f"lib/arm64-v8a/{name}"
            info = archive_names.getinfo(entry_name)
            if info.is_dir():
                raise VerifyError(f"APK: {entry_name} is a directory")
            data = archive_names.read(entry_name)
            elf = validate_library(name, data, present)
            if info.compress_type == zipfile.ZIP_STORED:
                data_offset = _local_header_data_offset(apk_path, info)
                if data_offset % PAGE_16K != 0:
                    raise VerifyError(
                        f"APK: stored {entry_name} data offset {data_offset} is not "
                        f"{PAGE_16K}-byte aligned"
                    )
                stored.append(f"{name}@{data_offset}")
            elif info.compress_type == zipfile.ZIP_DEFLATED:
                compressed.append(name)
            else:
                raise VerifyError(
                    f"APK: {entry_name} uses unsupported compression method {info.compress_type}"
                )
            print(
                f"  OK {entry_name}: {len(data)} bytes, AArch64, PT_LOAD>={elf['min_load_align']}, "
                f"zip={'stored/16K' if info.compress_type == zipfile.ZIP_STORED else 'deflated'}"
            )

        for license_name, (license_size, license_sha) in LICENSE_FILES.items():
            entry_name = f"assets/licenses/ai/{license_name}"
            if entry_name not in names:
                raise VerifyError(f"APK missing bundled licence asset: {entry_name}")
            license_data = archive_names.read(entry_name)
            if (
                len(license_data) != license_size
                or hashlib.sha256(license_data).hexdigest() != license_sha
            ):
                raise VerifyError(f"APK licence asset mismatch: {entry_name}")
            print(f"  OK {entry_name}: bundled ({len(license_data)} bytes)")

        if compressed:
            print(
                f"[verify-ai-android] note: {len(compressed)} libs are compressed in the APK "
                "(legacy packaging; Android extracts them to nativeLibraryDir at install)."
            )
        if stored:
            print(
                f"[verify-ai-android] note: {len(stored)} libs stored uncompressed and "
                f"verified {PAGE_16K}-byte aligned."
            )
        print(
            f"[verify-ai-android] PASS: APK bundles {len(LIBS)} arm64-v8a AI libraries + "
            "2 licence assets; no AI libs in other ABIs; ELF64 AArch64 and 16KB ELF alignment"
        )


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--apk", type=Path, help="verify a built APK instead of the jniLibs directory")
    parser.add_argument("--dir", type=Path, default=OUTPUT_DIR, help="runtime directory to verify")
    args = parser.parse_args(argv[1:])
    try:
        if args.apk is not None:
            verify_apk(args.apk)
        else:
            verify_directory(args.dir)
    except VerifyError as error:
        if os.environ.get("GITHUB_ACTIONS") == "true":
            msg = str(error).replace("%", "%25").replace("\r", "").replace("\n", "%0A")
            print(f"::error title=Android AI runtime verification failed::{msg}")
        print(f"[verify-ai-android] FAIL: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
