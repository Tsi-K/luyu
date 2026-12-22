#!/usr/bin/env python3
"""Build the 1:1 + 4x small-size proof sheet for the four guide illustrations.

Uses the bundled Noto fonts and Pillow only. It does not touch runtime assets.
Run from lvyu-dev:
    python design/v0910/tools/make_proof_sheet.py
"""
from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[3]
V = ROOT / "design" / "v0910"
PREVIEW = V / "preview"
TRAVEL = ROOT / "assets" / "images" / "travel"
FONTS = ROOT / "assets" / "fonts"
ARCHIVE = V / "archive" / "guide-04-ayou-v099.png"

STEPS = [
    ("01", "先开口", TRAVEL / "guide-01-speak.png", False),
    ("02", "走路线", TRAVEL / "guide-02-route.png", False),
    ("03", "去闯关", TRAVEL / "guide-03-stamps.png", False),
    ("04", "叫阿游", TRAVEL / "guide-04-ayou.png", True),
]

W, H = 1280, 872
CREAM = (255, 248, 236, 255)
GOLD = (246, 213, 140, 255)
GOLD_BRIGHT = (249, 220, 150, 255)
DIM = (178, 211, 201, 255)
CARD_FILL = (255, 247, 232, 14)
NEW_FILL = (255, 247, 232, 25)


def font(name: str, size: int) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(str(FONTS / name), size)


def premul_resize(image: Image.Image, size: tuple[int, int]) -> Image.Image:
    return image.convert("RGBa").resize(size, Image.Resampling.LANCZOS).convert("RGBA")


def displayed(source: Path, size: tuple[int, int] = (58, 46)) -> Image.Image:
    """Approximate BoxFit.cover into a 58x46 logical box + ClipRRect(radius 10)."""
    src = Image.open(source).convert("RGBA")
    tw, th = size
    scale = max(tw / src.width, th / src.height)
    rw, rh = round(src.width * scale), round(src.height * scale)
    scaled = premul_resize(src, (rw, rh))
    left, top = (rw - tw) // 2, (rh - th) // 2
    crop = scaled.crop((left, top, left + tw, top + th))
    mask = Image.new("L", (tw, th), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, tw - 1, th - 1), radius=10, fill=255)
    crop.putalpha(mask)
    return crop


def gradient_bg() -> Image.Image:
    base = Image.new("RGBA", (W, H), "#084E49")
    px = base.load()
    a, b, c = (7, 70, 65), (10, 88, 83), (11, 100, 93)
    for y in range(H):
        for x in range(W):
            t = min(1.0, max(0.0, (0.62 * x / W + 0.55 * y / H)))
            if t < 0.5:
                u = t * 2
                col = tuple(round(a[i] * (1 - u) + b[i] * u) for i in range(3))
            else:
                u = (t - 0.5) * 2
                col = tuple(round(b[i] * (1 - u) + c[i] * u) for i in range(3))
            px[x, y] = (*col, 255)
    # Quiet woven-diamond underlay, like the guide card's Songket motif.
    weave = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    wd = ImageDraw.Draw(weave)
    step = 42
    for gy in range(-step, H + step, step):
        for gx in range(-step, W + step, step):
            cx, cy, r = gx + step // 2, gy + step // 2, 12
            pts = [(cx, cy - r), (cx + r, cy), (cx, cy + r), (cx - r, cy)]
            wd.line(pts + [pts[0]], fill=(246, 213, 140, 18), width=1)
            wd.ellipse((cx - 1.5, cy - 1.5, cx + 1.5, cy + 1.5), fill=(246, 213, 140, 24))
    return Image.alpha_composite(base, weave)


def rounded_paste(canvas: Image.Image, im: Image.Image, xy: tuple[int, int], radius: int) -> None:
    mask = Image.new("L", im.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, im.width - 1, im.height - 1), radius=radius, fill=255)
    clip = Image.new("RGBA", im.size, (0, 0, 0, 0))
    clip.paste(im, (0, 0), mask)
    canvas.alpha_composite(clip, xy)


def main() -> None:
    PREVIEW.mkdir(parents=True, exist_ok=True)
    sheet = gradient_bg()
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    f_eyebrow = font("Inter-SemiBold.ttf", 12)
    f_h1 = font("NotoSerifSC-SemiBold.ttf", 34)
    f_meta = font("NotoSansSC-Regular.ttf", 15)
    f_card = font("NotoSerifSC-SemiBold.ttf", 19)
    f_num = font("Inter-SemiBold.ttf", 11)
    f_note = font("NotoSansSC-SemiBold.ttf", 13)
    f_small = font("NotoSansSC-Regular.ttf", 12)

    # Header
    d.rounded_rectangle((52, 39, 77, 41), radius=1, fill=GOLD)
    d.text((88, 31), "SMALL-SIZE PROOF  ·  v0.9.10", font=f_eyebrow, fill=GOLD)
    d.text((52, 58), "四张引导插画，放回真实尺寸", font=f_h1, fill=CREAM)
    right = "旅语 Lvyu · 初到旅语 · 四步会客"
    rw = d.textlength(right, font=f_meta)
    d.text((W - 52 - rw, 75), right, font=f_meta, fill=DIM)
    d.line((52, 125, W - 52, 125), fill=(246, 213, 140, 52), width=1)

    cols = [52 + i * 300 for i in range(4)]
    # Large family row
    for i, (num, title, path, is_new) in enumerate(STEPS):
        x, y, cw, ch = cols[i], 154, 276, 252
        d.rounded_rectangle((x, y, x + cw, y + ch), radius=24, fill=NEW_FILL if is_new else CARD_FILL,
                            outline=(246, 213, 140, 158 if is_new else 34), width=2 if is_new else 1)
        icon = premul_resize(Image.open(path).convert("RGBA"), (244, 183))
        rounded_paste(sheet, icon, (x + 16, y + 15), 19)
        d.text((x + 20, y + 216), num, font=f_num, fill=(10, 74, 68, 255) if False else GOLD_BRIGHT)
        d.text((x + 48, y + 207), title, font=f_card, fill=CREAM)
        if is_new:
            badge = "NEW"
            bw = d.textlength(badge, font=f_num)
            d.rounded_rectangle((x + cw - 24 - bw - 16, y + 208, x + cw - 20, y + 231), radius=8, fill=GOLD_BRIGHT)
            d.text((x + cw - 24 - bw - 8, y + 213), badge, font=f_num, fill=(42, 27, 8, 255))

    # Actual-size row
    d.text((52, 438), "ACTUAL SIZE  ·  58 × 46 px", font=f_eyebrow, fill=GOLD)
    d.text((340, 434), "近似 1× 屏的运行时像素 + 圆角裁剪：先看它们在真实大小下是否还认得出。", font=f_meta, fill=CREAM)
    for i, (num, title, path, is_new) in enumerate(STEPS):
        x = cols[i]
        icon = displayed(path)
        d.rounded_rectangle((x + 2, 472, x + 74, 536), radius=14, fill=(255, 247, 232, 10),
                            outline=(246, 213, 140, 100 if is_new else 34), width=1)
        sheet.alpha_composite(icon, (x + 9, 481))
        d.text((x + 90, 483), "1 : 1", font=f_num, fill=GOLD if is_new else DIM)
        d.text((x + 90, 501), "58 × 46", font=f_small, fill=CREAM)
        d.text((x + 90, 519), "实际像素", font=f_small, fill=DIM)

    # 4x nearest-neighbour inspection row
    d.line((52, 566, W - 52, 566), fill=(246, 213, 140, 38), width=1)
    d.text((52, 587), "ZOOM  ·  400%", font=f_eyebrow, fill=GOLD)
    d.text((268, 583), "最近邻放大检查：线条边缘是否干净、三个回话圆点是否还站得住。", font=f_meta, fill=CREAM)
    for i, (num, title, path, is_new) in enumerate(STEPS):
        x = cols[i]
        tile = Image.new("RGBA", (232, 184), "#0A5A54")
        td = ImageDraw.Draw(tile)
        # faint atmospheric sun glow so rounded corners read on jade
        td.ellipse((120, -60, 290, 110), fill=(244, 199, 102, 16))
        icon = displayed(path)
        big = icon.resize((58 * 4, 46 * 4), Image.Resampling.NEAREST)
        tile.alpha_composite(big)
        rounded_paste(sheet, tile, (x + 22, 620), 14)
        d.rounded_rectangle((x + 22, 620, x + 254, 804), radius=14, outline=(246, 213, 140, 110 if is_new else 30), width=1)
        d.text((x + 22, 813), f"{num}  {title}", font=f_small, fill=GOLD if is_new else DIM)

    # Footer
    d.line((52, 838, W - 52, 838), fill=(246, 213, 140, 38), width=1)
    d.text((52, 848), "旅语 Lvyu · 开口，就是风景。", font=f_note, fill=GOLD)
    foot = "assets/images/travel/guide-04-ayou.png  ·  480 × 360 RGBA  ·  原创矢量 SVG 源可重渲染"
    fw = d.textlength(foot, font=f_small)
    d.text((W - 52 - fw, 848), foot, font=f_small, fill=DIM)
    sheet = Image.alpha_composite(sheet, layer)
    out = PREVIEW / "guide-04-ayou-size-proof.png"
    sheet.convert("RGB").save(out, optimize=True)
    print("Wrote", out.relative_to(ROOT), out.stat().st_size, "bytes", sheet.size)

    # Small neon-free proof detail used inside the HTML board.
    detail_bg = gradient_bg().crop((0, 0, 232, 184))
    icon = displayed(TRAVEL / "guide-04-ayou.png")
    big = icon.resize((58 * 4, 46 * 4), Image.Resampling.NEAREST)
    detail_bg.alpha_composite(big)
    detail = PREVIEW / "guide-04-ayou-58px-proof.png"
    detail_bg.convert("RGB").save(detail, optimize=True)
    print("Wrote", detail.relative_to(ROOT), detail.stat().st_size, "bytes", detail_bg.size)


if __name__ == "__main__":
    main()
