#!/usr/bin/env python3
"""Render the v0.9.10 guide-04 "talking straw-hat bubble" from SVG to PNG.

Only needs the project's Python + Pillow and an installed Chrome/Edge.  Chrome
rasterises the vector at 6x; Pillow then downsamples in premultiplied RGBA so
the transparent rounded corners never pick up dark fringes.

Run from lvyu-dev:
    python design/v0910/tools/render_illustration.py
"""
from __future__ import annotations

import shutil
import subprocess
import tempfile
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[3]
HERE = ROOT / "design" / "v0910"
SVG = HERE / "assets" / "guide-04-ayou" / "guide-04-ayou.svg"
EXPORTS = HERE / "assets" / "guide-04-ayou"
TARGETS = [
    ROOT / "assets" / "images" / "travel" / "guide-04-ayou.png",
    ROOT / "design" / "assets" / "illustrations" / "png" / "guide-04-ayou.png",
]


def find_browser() -> str:
    candidates = [
        shutil.which("chrome"),
        shutil.which("msedge"),
        r"C:\Program Files\Google\Chrome\Application\chrome.exe",
        r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
        r"C:\Program Files\Microsoft\Edge\Application\msedge.exe",
        "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
        "/usr/bin/google-chrome",
        "/usr/bin/chromium",
        "/usr/bin/chromium-browser",
    ]
    for candidate in candidates:
        if candidate and Path(candidate).exists():
            return candidate
    raise SystemExit("Chrome or Edge was not found; install one or pass it in PATH.")


def premultiplied_resize(image: Image.Image, size: tuple[int, int]) -> Image.Image:
    # Pillow's RGBa mode stores premultiplied channels, avoiding dark halos.
    return image.convert("RGBa").resize(size, Image.Resampling.LANCZOS).convert("RGBA")


def main() -> None:
    browser = find_browser()
    with tempfile.TemporaryDirectory(prefix="lvyu-v0910-chrome-") as profile:
        hi_path = Path(profile) / "guide-04-ayou-1440.png"
        args = [
            browser,
            "--headless=new",
            "--disable-gpu",
            "--hide-scrollbars",
            "--no-first-run",
            "--no-default-browser-check",
            "--disable-background-networking",
            f"--user-data-dir={profile}",
            "--window-size=1440,1080",
            "--force-device-scale-factor=1",
            "--default-background-color=00000000",
            "--virtual-time-budget=1200",
            f"--screenshot={hi_path}",
            SVG.as_uri(),
        ]
        result = subprocess.run(args, capture_output=True, timeout=90)
        if result.returncode != 0 or not hi_path.exists():
            raise SystemExit(
                "Headless rasterisation failed:\n"
                + result.stderr.decode("utf-8", errors="replace")[-1200:]
            )
        hi = Image.open(hi_path).convert("RGBA")
    if hi.size != (1440, 1080):
        raise SystemExit(f"Expected 1440x1080 render, got {hi.size}")

    # 6x master for large editorial use; 2x = 480x360 is what Flutter bundles.
    premultiplied_resize(hi, (960, 720)).save(EXPORTS / "guide-04-ayou-960.png", optimize=True)
    png480 = premultiplied_resize(hi, (480, 360))
    png480.save(EXPORTS / "guide-04-ayou-480.png", optimize=True)
    exports = {
        "assets/images/travel/guide-04-ayou.png": None,
        "design/assets/illustrations/png/guide-04-ayou.png": None,
    }
    for target in TARGETS:
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(EXPORTS / "guide-04-ayou-480.png", target)
        exports[str(target.relative_to(ROOT)).replace("\\", "/")] = target.stat().st_size
    src_target = ROOT / "design" / "assets" / "illustrations" / "guide-04-ayou.svg"
    shutil.copyfile(SVG, src_target)
    print("Rendered", hi.size, "-> 960x720 and 480x360 RGBA")
    for name, size in exports.items():
        print(f"  {name}: {size} bytes")
    print(f"  {src_target.relative_to(ROOT)}: {src_target.stat().st_size} bytes")


if __name__ == "__main__":
    main()
