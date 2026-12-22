"""把 v0.3 新增语料（content/source/v03_*.json）合并进 lvyu_content.xlsx。

幂等：按 id 判重，已存在的行不重复写入，可以反复运行。
用法：PYTHONIOENCODING=utf-8 python tools/import_v03.py
"""
from __future__ import annotations

import json
from pathlib import Path

from openpyxl import load_workbook

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "content" / "source"

GP_SLUGS = [
    ("双峰塔", "klcc"),
    ("独立广场", "merdeka"),
    ("壁画", "georgetown"),
    ("极乐寺", "kekloksi"),
    ("红屋", "stadthuys"),
    ("鸡场街", "jonker"),
    ("椰浆饭", "nasilemak"),
    ("叻沙", "laksa"),
    ("拉茶", "tehtarik"),
    ("峇迪", "batik"),
    ("峇都丁宜", "batuferringhi"),
    ("法摩沙", "afamosa"),
]


def read_json(name: str) -> dict:
    path = SRC / name
    if not path.exists():
        return {}
    return json.loads(path.read_text(encoding="utf-8"))


def col(ws, header: str) -> int:
    headers = [str(c.value).strip() if c.value else "" for c in ws[1]]
    return headers.index(header) + 1


def existing_ids(ws, header: str) -> set[str]:
    idx = col(ws, header)
    out: set[str] = set()
    for row in ws.iter_rows(min_row=2, values_only=True):
        v = row[idx - 1]
        if v is not None and str(v).strip():
            out.add(str(v).strip())
    return out


def append_rows(ws, rows: list[list[object]]) -> None:
    for row in rows:
        ws.append(row)


def import_expressions(wb) -> int:
    data = read_json("v03_expressions_a.json")
    ws = wb["01_常用表达"]
    seen = existing_ids(ws, "group_id")
    added = 0
    for group in data.get("expressions", []):
        if group["id"] in seen:
            continue
        for i, item in enumerate(group.get("items", []), start=1):
            append_rows(ws, [[
                group["id"], group["title"], i,
                item["zh"], "", item.get("en", ""), item.get("ms", ""),
                group.get("level", "A1"), "v03:exp",
            ]])
            added += 1
    return added


def import_dialogues(wb) -> int:
    ws = wb["03_情景对话"]
    seen = existing_ids(ws, "scene_id")
    added = 0
    for name in ("v03_expressions_a.json", "v03_dialogues_b.json"):
        for scene in read_json(name).get("dialogues", []):
            sid = scene["id"]
            if sid in seen:
                continue
            level = scene.get("level", "A1")
            for i, ex in enumerate(scene.get("exchanges", []), start=1):
                eid = f"{sid}.{i:02d}"
                p = ex["prompt"]
                append_rows(ws, [[
                    sid, eid, "prompt", 1,
                    p["zh"], "", p.get("en", ""), p.get("ms", ""),
                    level, "v03:dlg",
                ]])
                added += 1
                for j, a in enumerate(ex.get("answers", []), start=1):
                    append_rows(ws, [[
                        sid, eid, "answer", j,
                        a["zh"], "", a.get("en", ""), a.get("ms", ""),
                        level, "v03:dlg",
                    ]])
                    added += 1
    return added


def import_guides(wb) -> int:
    ws = wb["02_导览讲解"]
    seen = existing_ids(ws, "script_id")
    added = 0
    for script in read_json("v03_guides.json").get("scripts", []):
        sid = script["id"]
        title = script["title"]
        if sid == "gd.rotijala":
            # 正文讲的是 roti canai（印度煎饼），roti jala 是网饼：顺着内容改 id
            sid = "gd.roticanai"
        if sid in seen:
            continue
        for i, s in enumerate(script.get("sentences", []), start=1):
            append_rows(ws, [[
                sid, title, script.get("kind", "attraction"),
                script.get("city", "全马"), i,
                s["zh"], "", s.get("en", ""), s.get("ms", ""),
                script.get("level", "A2"), "v03:guide",
            ]])
            added += 1
    return added


def slug_for(prompt: str) -> str | None:
    for key, slug in GP_SLUGS:
        if key in prompt:
            return slug
    return None


def import_oral(wb) -> int:
    ws = wb["04_口语练习"]
    data = read_json("v03_oral.json")
    if not data:
        return 0
    added = 0
    seen = existing_ids(ws, "task_id")
    prompt_col = col(ws, "prompt_zh")
    seen_prompts = {
        str(r[prompt_col - 1]).strip()
        for r in ws.iter_rows(min_row=2, values_only=True)
        if r[prompt_col - 1] is not None
    }
    max_qa = 0
    for tid in seen:
        if tid.startswith("qa."):
            max_qa = max(max_qa, int(tid.split(".")[1]))
    order = max_qa
    for qa in data.get("qa", []):
        # qa 没有天然 id，按题干判重，保证脚本可以反复跑
        if qa["zh"] in seen_prompts:
            continue
        order += 1
        tid = f"qa.{order:03d}"
        append_rows(ws, [[
            tid, "randomQa", order, qa["zh"], qa.get("sampleAnswer", ""),
            qa.get("mustInclude", ""), qa.get("targetSec", 45),
            qa.get("level", "A1"), "v03:qa",
        ]])
        seen_prompts.add(qa["zh"])
        added += 1
    # 已有讲解练习只补答案，不改人工写过的关键词
    row_index: dict[str, int] = {}
    task_col = col(ws, "task_id")
    for r in range(2, ws.max_row + 1):
        v = ws.cell(row=r, column=task_col).value
        if v:
            row_index[str(v).strip()] = r
    sample_col = col(ws, "sample_answer")
    for gp in data.get("guidePractice", []):
        slug = slug_for(gp["zh"])
        if slug is None:
            print(f"  ! 未匹配到讲解练习 slug：{gp['zh']}")
            continue
        tid = f"gp.{slug}"
        if tid in seen:
            r = row_index.get(tid)
            if r and not ws.cell(row=r, column=sample_col).value:
                ws.cell(row=r, column=sample_col).value = gp.get("sampleAnswer", "")
            continue
        append_rows(ws, [[
            tid, "guidePractice", 0, gp["zh"], gp.get("sampleAnswer", ""),
            gp.get("mustInclude", ""), gp.get("targetSec", 60),
            gp.get("level", "A2"), f"v03:practice:{slug}",
        ]])
        added += 1
    return added


def import_vocab(wb) -> int:
    data = read_json("v03_vocab.json")
    if not data:
        return 0
    ws = wb["06_词表"]
    seen_ids = existing_ids(ws, "vocab_id")
    seen_zh = existing_ids(ws, "zh")
    max_id = 0
    for vid in seen_ids:
        if vid.startswith("vocab.v"):
            max_id = max(max_id, int(vid.split(".v")[1]))
    added = 0
    for word in data.get("words", []):
        if word["zh"] in seen_zh:
            continue
        max_id += 1
        vid = f"vocab.v{max_id:03d}"
        append_rows(ws, [[
            vid, word["zh"], "", word.get("pos", ""),
            word.get("en", ""), word.get("ms", ""), "", "",
        ]])
        seen_zh.add(word["zh"])
        added += 1
    return added


def main() -> None:
    wb = load_workbook(SRC / "lvyu_content.xlsx")
    stats = {
        "01 常用表达": import_expressions(wb),
        "02 导览讲解": import_guides(wb),
        "03 情景对话": import_dialogues(wb),
        "04 口语练习": import_oral(wb),
        "06 词表": import_vocab(wb),
    }
    wb.save(SRC / "lvyu_content.xlsx")
    for name, n in stats.items():
        print(f"{name}: 新增 {n} 行")


if __name__ == "__main__":
    main()
