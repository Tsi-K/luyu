#!/usr/bin/env python3
"""从 OFL 上游字体生成离线随包字体（0.8.1）。

用法：
    # 先把原始字体与 OFL.txt 下载到 build/font_src（见下方 SOURCES），再运行
    python tools/build_fonts.py

上游均为 Google Fonts 仓库（https://github.com/google/fonts）的 SIL OFL 1.1 字体：
  - Noto Sans SC / Noto Serif SC：思源黑体 / 思源宋体，中文正文与阅读衬线
  - Inter / Merriweather：英文无衬线与阅读衬线
  - Noto Sans / Andika：马来文（拉丁字母含变音符号）无衬线 / 识字友好体

中文原版每款 17–25 MB，这里只保留 GB2312 常用字、界面与教材实际用字及标点；
拉丁字体保留完整字库并实例化为 Regular / SemiBold（或 Bold）两个静态字重，
避免 Flutter 在变量字体字重匹配上的差异。原始文件只留在 build/ 下，不随仓库提交。

本脚本依赖 fontTools（仅维护字体时使用，不是 App 运行依赖）。
"""
from __future__ import annotations

import shutil
import sys
from pathlib import Path

from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "build" / "font_src"
OUT = ROOT / "assets" / "fonts"
LICENSE_OUT = OUT / "licenses"

SOURCES = {
    "NotoSansSC-VAR.ttf": "ofl/notosanssc/NotoSansSC[wght].ttf",
    "NotoSerifSC-VAR.ttf": "ofl/notoserifsc/NotoSerifSC[wght].ttf",
    "Inter-VAR.ttf": "ofl/inter/Inter[opsz,wght].ttf",
    "Merriweather-VAR.ttf": "ofl/merriweather/Merriweather[opsz,wdth,wght].ttf",
    "NotoSans-VAR.ttf": "ofl/notosans/NotoSans[wdth,wght].ttf",
    "Andika-Regular.ttf": "ofl/andika/Andika-Regular.ttf",
    "Andika-Bold.ttf": "ofl/andika/Andika-Bold.ttf",
}


def chinese_unicodes() -> list[int]:
    """GB2312 全部汉字/符号 + 仓库内 Dart/JSON 实际出现的字符 + 常用标点。"""
    chars: set[str] = set()
    for byte1 in range(0xA1, 0xF8):
        for byte2 in range(0xA1, 0xFF):
            try:
                chars.add(bytes((byte1, byte2)).decode("gb2312"))
            except UnicodeDecodeError:
                pass
    for pattern in ("lib/**/*.dart", "assets/content/**/*.json"):
        for path in ROOT.glob(pattern):
            try:
                chars.update(path.read_text(encoding="utf-8"))
            except (UnicodeDecodeError, OSError):
                pass
    for start, end in (
        (0x20, 0x7F),
        (0xA0, 0x100),
        (0x2000, 0x2070),
        (0x20AC, 0x20AD),
        (0x2190, 0x2194),
        (0x25A0, 0x2600),
        (0x2605, 0x2607),
        (0x2713, 0x2715),
        (0x3000, 0x3040),
        (0xFF00, 0xFFF0),
    ):
        chars.update(chr(c) for c in range(start, end))
    for c in "★☆✓✔✕✖⚠→←↑↓·•…—–“”‘’《》「」『』【】":
        chars.add(c)
    return sorted({ord(c) for c in chars if not c.isspace() or c == " "})


def subset_font(font: TTFont, unicodes: list[int]) -> None:
    opts = subset.Options()
    opts.name_IDs = ["*"]
    opts.name_legacy = True
    opts.name_languages = ["*"]
    opts.layout_features = ["*"]
    opts.notdef_outline = True
    opts.recalc_timestamp = False
    s = subset.Subsetter(options=opts)
    s.populate(unicodes=unicodes)
    s.subset(font)


def make_static(
    src: str,
    dst: str,
    axes: dict[str, float] | None = None,
    unicodes: list[int] | None = None,
) -> None:
    font = TTFont(SRC / src)
    if unicodes is not None:
        subset_font(font, unicodes)
    if axes:
        instantiateVariableFont(font, axes, inplace=True, updateFontNames=True)
    # 丢弃 Mac 旧式重复 name 记录之外的无用表由 fontTools 默认处理；保持确定性时间戳。
    font.recalcTimestamp = False
    out = OUT / dst
    font.save(out)
    print(f"{dst}: {out.stat().st_size / 1024:.0f} KB")


def main() -> int:
    missing = [name for name in SOURCES if not (SRC / name).exists()]
    if missing:
        print("缺少原始字体：", ", ".join(missing))
        print("请按脚本顶部说明下载到 build/font_src 后重试。")
        return 1
    OUT.mkdir(parents=True, exist_ok=True)
    LICENSE_OUT.mkdir(parents=True, exist_ok=True)

    zh_unicodes = chinese_unicodes()
    print(f"中文字符集：{len(zh_unicodes)} 个码位")

    # 中文：思源黑体 / 思源宋体（只保留常用字与项目用字，400 + 600 两档）
    for src, stem in (
        ("NotoSansSC-VAR.ttf", "NotoSansSC"),
        ("NotoSerifSC-VAR.ttf", "NotoSerifSC"),
    ):
        for weight, label in ((400, "Regular"), (600, "SemiBold")):
            make_static(src, f"{stem}-{label}.ttf", {"wght": weight}, zh_unicodes)

    # 英文：Inter（无衬线）/ Merriweather（阅读衬线）
    for weight, label in ((400, "Regular"), (600, "SemiBold")):
        make_static(
            "Inter-VAR.ttf",
            f"Inter-{label}.ttf",
            {"wght": weight, "opsz": 14},
        )
        make_static(
            "Merriweather-VAR.ttf",
            f"Merriweather-{label}.ttf",
            {"wght": weight, "wdth": 100, "opsz": 18},
        )

    # 马来文：Noto Sans（无衬线）/ Andika（识字友好体，Regular + Bold）
    for weight, label in ((400, "Regular"), (600, "SemiBold")):
        make_static(
            "NotoSans-VAR.ttf",
            f"NotoSans-{label}.ttf",
            {"wght": weight, "wdth": 100},
        )
    shutil.copyfile(SRC / "Andika-Regular.ttf", OUT / "Andika-Regular.ttf")
    shutil.copyfile(SRC / "Andika-Bold.ttf", OUT / "Andika-Bold.ttf")
    for name in ("OFL-notosanssc.txt", "OFL-notoserifsc.txt", "OFL-inter.txt",
                 "OFL-merriweather.txt", "OFL-notosans.txt", "OFL-andika.txt"):
        shutil.copyfile(SRC / name, LICENSE_OUT / name.replace("OFL-", "OFL-"))
    print("完成。OFL 授权文本已复制到 assets/fonts/licenses/。")
    return 0


if __name__ == "__main__":
    sys.exit(main())
