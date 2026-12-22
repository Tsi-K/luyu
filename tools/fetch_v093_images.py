#!/usr/bin/env python3
"""Fetch and credit the 0.9.3 image set from Wikimedia Commons.

Usage:
  python tools/fetch_v093_images.py --dry-run     # list candidates
  python tools/fetch_v093_images.py               # download + write credits

Only Commons-hosted JPEG/PNG images under CC0 / CC BY / CC BY-SA / Public Domain
are accepted. The script keeps an explicit hand-picked file title per target so
re-running is deterministic; search is only used to produce candidates when a
title is empty.
"""
from __future__ import annotations

import argparse
import html
import io
import json
import re
import sys
import time
from pathlib import Path

import requests
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
GUIDE = ROOT / "assets" / "images" / "guide"
SCENE = ROOT / "assets" / "images" / "scene"
CREDITS = ROOT / "docs" / "IMAGE_CREDITS_V093.md"
API = "https://commons.wikimedia.org/w/api.php"
HEADERS = {"User-Agent": "LvyuEducationalApp/0.9.3 (image credits; contact: local build)"}
ALLOWED = ("cc0", "cc by", "cc-by", "public domain", "pd-")
CACHE = ROOT / "build" / "images_cache_v093"
REQUEST_DELAY = 1.2
REST_SEARCH = "https://api.wikimedia.org/core/v1/commons/search/page"

# slug: (folder, zh heading, search query, exact Commons file title or "")
TARGETS: dict[str, tuple[str, str, str, str]] = {
    # Existing guide entries that had no cover before 0.9.3 (14)
    "georgetown": ("guide", "乔治市壁画街", "Armenian Street George Town Penang mural", ""),
    "kekloksi": ("guide", "极乐寺", "Kek Lok Si Temple Penang", ""),
    "batuferringhi": ("guide", "峇都丁宜海滩", "Batu Ferringhi beach Penang", ""),
    "stadthuys": ("guide", "荷兰红屋", "Stadthuys Malacca", ""),
    "afamosa": ("guide", "圣地亚哥古城门", "A Famosa fort Malacca", ""),
    "jonker": ("guide", "鸡场街", "Jonker Street Malacca", ""),
    "nasilemak": ("guide", "椰浆饭", "Nasi lemak", ""),
    "laksa": ("guide", "槟城叻沙", "Asam laksa Penang", ""),
    "tehtarik": ("guide", "拉茶", "Teh tarik", ""),
    "roticanai": ("guide", "印度煎饼", "Roti canai Malaysia", ""),
    "batik": ("guide", "蜡染", "Batik making", "File:Batik Artisan Applying Wax with Canting in Trusmi Cirebon Indonesia.jpg"),
    "songket": ("guide", "宋吉织锦", "Songket Malaysia", ""),
    "clinic": ("guide", "诊所", "Klinik Kesihatan Malaysia building", ""),
    "bank": ("guide", "银行换汇", "Bank Negara Malaysia building", ""),
    # New guide entries (24)
    "petronas": ("guide", "国油双峰塔", "Petronas Twin Towers Kuala Lumpur", ""),
    "batucaves": ("guide", "黑风洞", "Batu Caves Murugan statue", ""),
    "putrajaya": ("guide", "布城粉红清真寺", "Putra Mosque Putrajaya", ""),
    "penanghill": ("guide", "升旗山", "Penang Hill funicular", ""),
    "langkawi": ("guide", "兰卡威天空之桥", "Langkawi Sky Bridge", ""),
    "cameron": ("guide", "金马仑高原", "Cameron Highlands tea plantation", ""),
    "tioman": ("guide", "刁曼岛", "Tioman Island beach", ""),
    "perhentian": ("guide", "停泊岛", "Perhentian Islands beach", ""),
    "mulu": ("guide", "姆鲁山洞", "Mulu Caves Sarawak", ""),
    "kinabalu": ("guide", "京那巴鲁山", "Mount Kinabalu", ""),
    "sepilok": ("guide", "西必洛人猿庇护中心", "Sepilok Orangutan", ""),
    "bako": ("guide", "巴哥国家公园", "Bako National Park", ""),
    "charkwayteow": ("guide", "炒粿条", "Char kway teow", ""),
    "nasikerabu": ("guide", "蓝花饭", "Nasi kerabu", ""),
    "rendang": ("guide", "仁当", "Rendang", ""),
    "rojak": ("guide", "罗惹", "Rojak Malaysia", ""),
    "cendol": ("guide", "煎蕊", "Cendol", ""),
    "dimsum": ("guide", "点心", "Dim sum", ""),
    "wayang": ("guide", "皮影戏", "Wayang Kulit", ""),
    "wau": ("guide", "月亮风筝", "Wau Bulan", ""),
    "gasing": ("guide", "马来陀螺", "Permainan gasing tradisional", ""),
    "kris": ("guide", "马来短剑", "Kris keris", ""),
    "klsentral": ("guide", "吉隆坡中央车站", "KL Sentral station", ""),
    "klia": ("guide", "吉隆坡国际机场", "Kuala Lumpur International Airport", ""),
    # New dialogue topics (12)
    "luggage": ("scene", "行李寄存", "luggage lockers station", ""),
    "ticket": ("scene", "门票票务", "ticket booth", "File:The ticket booth - geograph.org.uk - 6860750.jpg"),
    "tour": ("scene", "行程调整", "tour guide group tourists", ""),
    "facilities": ("scene", "设施介绍", "hotel swimming pool", ""),
    "laundry": ("scene", "洗衣服务", "laundromat washing machines", ""),
    "maintenance": ("scene", "维修报修", "air conditioner technician repairing", ""),
    "recommend": ("scene", "菜品推荐", "waiter taking order restaurant", ""),
    "allergy": ("scene", "过敏忌口", "waiter serving food restaurant", ""),
    "bargain": ("scene", "议价折扣", "Pasar malam Malaysia", ""),
    "refund": ("scene", "退换退款", "shop cashier receipt", ""),
    "lost": ("scene", "失物招领", "hotel lobby reception", "File:Reception lounge at Amantaka luxury Resort & Hotel at blue hour in Luang Prabang Laos.jpg"),
    "weather": ("scene", "天气出行", "Kuala Lumpur rain", ""),
}


def meta_value(meta: dict, key: str) -> str:
    value = meta.get(key, {}).get("value", "")
    text = re.sub(r"<[^>]+>", " ", str(value))
    return re.sub(r"\s+", " ", html.unescape(text)).strip()


def allowed_license(short: str) -> bool:
    low = short.lower()
    return any(token in low for token in ALLOWED) and "nc" not in low and "nd" not in low


def search(session: requests.Session, query: str, limit: int = 10) -> list[dict]:
    CACHE.mkdir(parents=True, exist_ok=True)
    cache_key = re.sub(r"[^a-z0-9]+", "_", query.lower()).strip("_")[:80] + f"_{limit}.json"
    cache_path = CACHE / cache_key
    if cache_path.exists():
        return json.loads(cache_path.read_text(encoding="utf-8"))
    # REST search is a separate, lighter entry point than Cirrus's action=query
    # generator (which can answer 200 with cirrussearch-too-busy-error).
    titles: list[str] = []
    for attempt in range(5):
        time.sleep(REQUEST_DELAY if attempt == 0 else 5 * attempt + 3)
        try:
            response = session.get(
                REST_SEARCH,
                params={"q": query, "limit": limit},
                headers=HEADERS,
                timeout=45,
            )
            response.raise_for_status()
            pages = response.json().get("pages", [])
            titles = [
                p["title"].replace("_", " ")
                for p in pages
                if p.get("title", "").startswith("File:")
            ]
            if titles:
                break
        except requests.RequestException:
            if attempt == 4:
                raise
    if not titles:
        return []
    params = {
        "action": "query", "format": "json", "titles": "|".join(titles),
        "prop": "imageinfo", "iiprop": "url|size|mime|extmetadata",
        "iiurlwidth": 1200,
    }
    data: dict = {}
    for attempt in range(5):
        time.sleep(0.8 if attempt == 0 else 5 * attempt + 2)
        response = session.get(API, params=params, headers=HEADERS, timeout=45)
        response.raise_for_status()
        data = response.json()
        if data.get("error"):
            time.sleep(8 + attempt * 5)
            continue
        break
    if not data.get("query"):
        raise RuntimeError(f"Commons imageinfo failed for {query}: {data.get('error')}")
    pages_by_title = {
        p.get("title"): p for p in data["query"].get("pages", {}).values()
    }
    result = [pages_by_title[t] for t in titles if t in pages_by_title]
    for index, page in enumerate(result):
        page["index"] = index
    cache_path.write_text(json.dumps(result, ensure_ascii=False), encoding="utf-8")
    return result


def choose(candidates: list[dict]) -> dict | None:
    for page in candidates:
        info = (page.get("imageinfo") or [{}])[0]
        meta = info.get("extmetadata", {})
        short = meta_value(meta, "LicenseShortName")
        w, h = info.get("width", 0), info.get("height", 0)
        title = page.get("title", "")
        if info.get("mime") not in ("image/jpeg", "image/png"):
            continue
        if w < 720 or h < 430 or not (1.10 <= w / max(h, 1) <= 2.1):
            continue
        if not allowed_license(short):
            continue
        if any(bad in title.lower() for bad in ("map", "logo", "diagram", "coat of arms", "flag")):
            continue
        return page
    return None


def fetch_one(session: requests.Session, slug: str, dry: bool) -> dict:
    folder, heading, query, exact = TARGETS[slug]
    queries = [query]
    if slug == "afamosa":
        queries += ["A Famosa Melaka", "Porta de Santiago Malacca"]
    elif slug == "laksa":
        queries += ["Laksa Penang", "Penang asam laksa bowl"]
    elif slug == "roticanai":
        queries += ["Roti canai", "Roti canai breakfast"]
    elif slug == "clinic":
        queries += ["Klinik Kesihatan", "Health clinic Malaysia"]
    elif slug == "bank":
        queries += ["Bank Negara Malaysia", "Currency exchange Malaysia"]
    elif slug == "kris":
        queries += ["Keris", "Kris weapon"]
    elif slug == "gasing":
        queries += ["Gasing", "Traditional spinning top Malaysia"]
    page = None
    for q in queries:
        candidates = search(session, q)
        if exact:
            for candidate in candidates:
                if candidate["title"] == exact:
                    page = candidate
                    break
        page = page or choose(candidates)
        if page is not None:
            break
    if page is None:
        raise RuntimeError(f"no usable image found for {slug} ({query})")
    info = page["imageinfo"][0]
    meta = info.get("extmetadata", {})
    license_short = meta_value(meta, "LicenseShortName")
    license_url = meta_value(meta, "LicenseUrl")
    artist = meta_value(meta, "Artist") or meta_value(meta, "Credit") or "Unknown (see Commons page)"
    description = meta_value(meta, "ImageDescription")[:400]
    out_dir = GUIDE if folder == "guide" else SCENE
    out_dir.mkdir(parents=True, exist_ok=True)
    target = out_dir / f"{slug}.jpg"
    record = {
        "slug": slug, "folder": folder, "heading": heading, "query": query,
        "title": page["title"], "page_url": info.get("descriptionurl", ""),
        "original_url": info.get("url", ""), "thumb_url": info.get("thumburl", ""),
        "original_width": info.get("width"), "original_height": info.get("height"),
        "license": license_short, "license_url": license_url,
        "artist": artist, "description": description, "saved": "",
    }
    if dry:
        return record
    thumb = info.get("thumburl")
    if not thumb:
        raise RuntimeError(f"no 1200px thumbnail for {slug}")
    time.sleep(0.35)
    image = session.get(thumb, headers=HEADERS, timeout=60)
    image.raise_for_status()
    # Commons thumbnails are already JPEG/PNG; normalise to JPEG, 1200 px long edge.
    im = Image.open(io.BytesIO(image.content)).convert("RGB")
    if max(im.size) > 1200:
        im.thumbnail((1200, 1200), Image.Resampling.LANCZOS)
    im.save(target, "JPEG", quality=80, optimize=True, progressive=True)
    record["saved"] = f"{im.width}×{im.height}"
    record["bytes"] = target.stat().st_size
    print(f"[ok] {folder}/{slug}.jpg <- {page['title']} ({license_short})")
    return record


def write_credits(records: list[dict]) -> None:
    lines = [
        "# v0.9.3 新增图片版权与来源说明",
        "",
        "本文件补充 0.9.3 新增的 38 张讲解封面与 12 张情景配图（共 50 张）。"
        "它们与 0.9.2 的 22 张素材合计 72 张；原有素材的出处见 [IMAGE_CREDITS.md](IMAGE_CREDITS.md)。",
        "",
        "- **来源**：全部取自 [Wikimedia Commons](https://commons.wikimedia.org/)。",
        "- **许可**：只接受 CC0 / CC BY / CC BY-SA / Public Domain；每条记录保留 Commons 的 `LicenseShortName`、"
        "`LicenseUrl`、`Artist` 与文件页链接。",
        "- **处理**：下载 Commons 1200px 缩略图后用 Pillow 规范为 JPEG（质量 80，progressive，最长边 1200），"
        "属于对原图的等比缩放与格式转换，已在每条注明。",
        "- **署名**：CC BY / BY-SA 素材的署名与许可链接见下表及各条；发布时请在关于/素材说明中保留本文件。"
        "BY-SA 素材的改编版本以相同许可发布。",
        "",
        "| # | 位置 | 条目 | 文件 | 许可 | 作者 | 保存尺寸 |",
        "|---|---|---|---|---|---|---|",
    ]
    for i, r in enumerate(records, start=1):
        folder = "讲解" if r["folder"] == "guide" else "情景"
        lines.append(
            f"| {i} | {folder} | {r['heading']} | `{r['slug']}.jpg` | {r['license']} | "
            f"{r['artist'].replace('|', '/')[:80]} | {r['saved']} |"
        )
    lines += ["", "---", ""]
    for i, r in enumerate(records, start=1):
        lines += [
            f"## {i}. {r['heading']}（`{r['slug']}`）",
            "",
            f"- **对应图片**：`assets/images/{r['folder']}/{r['slug']}.jpg`",
            f"- **保存尺寸**：{r['saved']} px（JPEG，质量 80；已等比缩放，未裁剪）",
            f"- **Commons 文件名**：`{r['title']}`",
            f"- **Commons 文件页**：{r['page_url']}",
            f"- **原图直链**：{r['original_url']}",
            f"- **作者（Artist）**：{r['artist']}",
            f"- **许可名称（LicenseShortName）**：{r['license']}",
            f"- **许可链接（LicenseUrl）**：{r['license_url']}",
            f"- **画面说明**：{r['description'] or '（Commons 未提供说明）'}",
            "",
        ]
    CREDITS.write_text("\n".join(lines), encoding="utf-8")


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--only", default="")
    args = parser.parse_args()
    session = requests.Session()
    records = []
    failures = []
    for slug in TARGETS:
        if args.only and slug not in args.only.split(","):
            continue
        try:
            record = fetch_one(session, slug, args.dry_run)
            records.append(record)
            if args.dry_run:
                print(f"{slug:15} {record['license']:14} {record['original_width']}x{record['original_height']} {record['title']}")
        except Exception as exc:  # noqa: BLE001 - report every candidate failure at the end
            failures.append((slug, str(exc)))
            print(f"[fail] {slug}: {exc}", file=sys.stderr)
    if not args.dry_run:
        existing = []
        if CREDITS.exists():
            existing = json.loads(CREDITS.with_suffix(".json").read_text(encoding="utf-8")) if CREDITS.with_suffix(".json").exists() else []
        merged = {r["slug"]: r for r in existing}
        merged.update({r["slug"]: r for r in records})
        ordered = [merged[s] for s in TARGETS if s in merged]
        write_credits(ordered)
        CREDITS.with_suffix(".json").write_text(json.dumps(ordered, ensure_ascii=False, indent=2), encoding="utf-8")
        print(f"downloaded {len(records)} images; failures {len(failures)}; credits -> {CREDITS}")
    if failures:
        for slug, message in failures:
            print(f"  {slug}: {message}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
