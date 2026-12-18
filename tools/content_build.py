#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""Excel -> JSON 构建脚本。

流水线：content/source/luyu_content.xlsx（人工编辑）→ assets/content/*.json（运行时）
        → content/report/content_report.md（给教研看）

三条硬规则：
1. 有错误就 exit 1，绝不产出半成品 JSON（避免线上出现半截内容）。
2. id 由本脚本生成，Excel 里那列只读；报错精确到「工作表 第几行 第几列」。
3. 拼音自动生成，但允许 Excel 里人工覆盖（校对过的优先）。

用法：
    python tools/content_build.py            # 构建
    python tools/content_build.py --check    # 只校验，不写文件
"""
from __future__ import annotations

import argparse
import json
import re
import sys
from collections import OrderedDict
from datetime import date
from pathlib import Path

from openpyxl import load_workbook

try:
    from pypinyin import Style, lazy_pinyin
except ModuleNotFoundError:  # pragma: no cover - 依赖缺失时给出可执行的提示
    print("[构建失败] 缺少 pypinyin，请先 pip install pypinyin", file=sys.stderr)
    raise SystemExit(1)

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "content" / "source" / "luyu_content.xlsx"
TRANSLATIONS = ROOT / "content" / "source" / "translations_en.json"
TRANSLATIONS_MS = ROOT / "content" / "source" / "translations_ms.json"
OUT_DIR = ROOT / "assets" / "content"
REPORT = ROOT / "content" / "report" / "content_report.md"

# 0.8.0 起统一为 CEFR 三级任务难度（定级依据 docs/LEVEL_FRAMEWORK.md）。
LEVELS = {"A1", "A2", "B1"}
ROLE_IDS = {
    "guide",
    "frontdesk",
    "housekeeping",
    "homestay",
    "interpreter",
    "fnb",
    "retail",
}
TOPIC_TITLES = {
    "directions": ("问路", "wèn lù", "Asking the way"),
    "payment": ("支付", "zhī fù", "Payment"),
    "time": ("时间", "shí jiān", "Time"),
    "food": ("饮食", "yǐn shí", "Food"),
    "checkin": ("酒店入住", "jiǔ diàn rù zhù", "Hotel check-in"),
    "room": ("客房服务", "kè fáng fú wù", "Housekeeping"),
    "dining": ("餐厅点单", "cān tīng diǎn dān", "Restaurant orders"),
    "shopping": ("免税购物", "miǎn shuì gòu wù", "Duty-free shopping"),
    "pickup": ("导游接机", "dǎo yóu jiē jī", "Airport pickup"),
    "taxi": ("打车出行", "dǎ chē chū xíng", "Taxis"),
    "clinic": ("就医买药", "jiù yī mǎi yào", "Clinic and pharmacy"),
    "bank": ("银行换汇", "yín háng huàn huì", "Money exchange"),
}
RUBRIC = {
    "randomQa": {
        "content": "覆盖题干要求的全部信息点（必含信息逐条命中）",
        "language": "量词、敬语、语序正确",
        "fluency": "语句连贯，无明显停顿",
    },
    "guidePractice": {
        "content": "按关键词讲全要点，顺序合理",
        "language": "景点/菜品术语与量词准确",
        "fluency": "语速 100–120 字/分钟，停顿自然",
    },
    "itinerary": {
        "content": "满足全部约束（人数、天数、出发地、兴趣、忌口、预算）",
        "language": "推荐语准确、措辞礼貌",
        "fluency": "结构清晰：先讲路线，再讲理由",
    },
}


class BuildError(Exception):
    def __init__(self, where: str, message: str):
        super().__init__(f"{where}：{message}")
        self.where = where
        self.message = message


_HAN_RUN = re.compile(r"[\u4e00-\u9fff]+")
_LATIN = re.compile(r"[0-9A-Za-z]+(?:\.[0-9A-Za-z]+)*")


def to_pinyin(text: str) -> str:
    """带调符号、按字空格切分；标点与拉丁词/数字原样保留。

    数字不注音，但必须留在拼音串里，学生才能对照原文读出金额、年份与时间。
    标点紧贴前一个音节，不额外加空格（"duō shǎo qián？"）。
    """
    tokens: list[tuple[str, str]] = []
    i = 0
    n = len(text)
    while i < n:
        ch = text[i]
        if "\u4e00" <= ch <= "\u9fff":
            j = i
            while j < n and "\u4e00" <= text[j] <= "\u9fff":
                j += 1
            for syllable in lazy_pinyin(text[i:j], style=Style.TONE):
                if syllable:
                    tokens.append(("word", syllable))
            i = j
        elif ch.isspace():
            i += 1
        else:
            match = _LATIN.match(text, i)
            if match:
                tokens.append(("word", match.group(0)))
                i = match.end()
            else:
                tokens.append(("punct", ch))
                i += 1

    out: list[str] = []
    last = ""
    for kind, token in tokens:
        if kind == "word":
            if last == "word":
                out.append(" ")
            out.append(token)
            last = "word"
        else:
            out.append(token)
            last = "punct"
    return "".join(out)


def load_translations(path: Path) -> dict[str, str]:
    if not path.exists():
        return {}
    return json.loads(path.read_text(encoding="utf-8"))


ENGLISH = load_translations(TRANSLATIONS)
MALAY = load_translations(TRANSLATIONS_MS)


def cell(row, column: int) -> str:
    value = row[column - 1]
    if value is None:
        return ""
    return str(value).strip()


def read_sheet(wb, name: str) -> list[dict[str, str]]:
    if name not in wb.sheetnames:
        raise BuildError(name, "工作表缺失")
    ws = wb[name]
    headers = [str(c.value).strip() if c.value else "" for c in ws[1]]
    rows: list[dict[str, str]] = []
    for index, raw in enumerate(ws.iter_rows(min_row=2, values_only=True), start=2):
        if all(v is None or str(v).strip() == "" for v in raw):
            continue
        record = {headers[i]: ("" if raw[i] is None else str(raw[i]).strip())
                  for i in range(len(headers))}
        record["__row__"] = str(index)
        rows.append(record)
    return rows


def l10n(zh: str, pinyin: str = "", en: str = "", ms: str = "") -> dict:
    if not en:
        en = ENGLISH.get(zh.strip(), "")
    if not ms:
        ms = MALAY.get(zh.strip(), "")
    return {
        "zh": zh,
        "pinyin": pinyin or to_pinyin(zh),
        "en": en,
        "ms": ms,
    }


def check_text(zh: str, where: str, issues: list[dict]) -> None:
    if not zh:
        issues.append({"level": "error", "code": "E_EMPTY_ZH", "where": where, "message": "中文原文为空"})
        return
    if re.search(r"人民币|元|块钱", zh):
        issues.append({
            "level": "warning",
            "code": "W_CURRENCY",
            "where": where,
            "message": f"含人民币口径金额，应统一为 RM：{zh[:24]}",
        })


def build_expressions(wb, issues: list[dict]) -> dict:
    rows = read_sheet(wb, "01_常用表达")
    groups: OrderedDict[str, dict] = OrderedDict()
    seen: set[str] = set()
    for row in rows:
        where = f"01_常用表达 第 {row['__row__']} 行"
        zh = row["zh"]
        check_text(zh, f"{where} D 列", issues)
        group_id = row["group_id"] or "exp.polite"
        level = row["level"] or "A1"
        if level not in LEVELS:
            issues.append({"level": "error", "code": "E_LEVEL", "where": f"{where} H 列", "message": f"难度非法：{level}"})
        group = groups.setdefault(
            group_id,
            {
                "id": group_id,
                "board": "expressions",
                "title": l10n(row["group_title"] or group_id),
                "level": level,
                "order": len(groups) + 1,
                "items": [],
            },
        )
        order = len(group["items"]) + 1
        item_id = f"{group_id}.{order:02d}"
        if item_id in seen:
            issues.append({"level": "error", "code": "E_ID_DUP", "where": where, "message": f"id 重复：{item_id}"})
        seen.add(item_id)
        group["items"].append(
            {
                "id": item_id,
                "order": order,
                **l10n(zh, row["pinyin"], row["en"], row["ms"]),
                "level": level,
                "translationStatus": "ready" if (row["en"] or ENGLISH.get(zh.strip())) else "pending",
                "sourceRef": row["source_ref"] or "",
            }
        )
    _append_role_phrases(wb, groups, seen, issues)
    return {"schemaVersion": 1, "groups": list(groups.values())}


def _append_role_phrases(
    wb,
    groups: OrderedDict[str, dict],
    seen: set[str],
    issues: list[dict],
) -> None:
    """岗位短句并入常用表达：同一套卡片、音频与跟读链路。

    单独成表是为了让教研按岗位填内容；运行时靠 group.roleId 识别岗位专属组。
    """
    if "07_岗位短句" not in wb.sheetnames:
        return
    for row in read_sheet(wb, "07_岗位短句"):
        where = f"07_岗位短句 第 {row['__row__']} 行"
        role_id = row["role_id"].strip()
        if role_id not in ROLE_IDS:
            issues.append({
                "level": "error",
                "code": "E_ROLE",
                "where": f"{where} C 列",
                "message": f"role_id 非法：{role_id or '（空）'}",
            })
        zh = row["zh"]
        check_text(zh, f"{where} E 列", issues)
        level = row["level"] or "A1"
        if level not in LEVELS:
            issues.append({
                "level": "error",
                "code": "E_LEVEL",
                "where": f"{where} I 列",
                "message": f"难度非法：{level}",
            })
        group_id = row["group_id"] or f"exp.role.{role_id}"
        group = groups.setdefault(
            group_id,
            {
                "id": group_id,
                "board": "expressions",
                "title": l10n(row["group_title"] or group_id),
                "level": level,
                "order": len(groups) + 1,
                "roleId": role_id,
                "items": [],
            },
        )
        order = len(group["items"]) + 1
        item_id = f"{group_id}.{order:02d}"
        if item_id in seen:
            issues.append({
                "level": "error",
                "code": "E_ID_DUP",
                "where": where,
                "message": f"id 重复：{item_id}",
            })
        seen.add(item_id)
        group["items"].append(
            {
                "id": item_id,
                "order": order,
                **l10n(zh, row["pinyin"], row["en"], row["ms"]),
                "level": level,
                "translationStatus": "ready" if (row["en"] or ENGLISH.get(zh.strip())) else "pending",
                "sourceRef": row["source_ref"] or f"role:{role_id}",
            }
        )


def build_guide(wb, issues: list[dict]) -> dict:
    rows = read_sheet(wb, "02_导览讲解")
    scripts: OrderedDict[str, dict] = OrderedDict()
    seen: set[str] = set()
    for row in rows:
        where = f"02_导览讲解 第 {row['__row__']} 行"
        zh = row["zh"]
        check_text(zh, f"{where} F 列", issues)
        script_id = row["script_id"]
        script = scripts.setdefault(
            script_id,
            {
                "id": script_id,
                "kind": row["kind"] or "attraction",
                "city": row["city"],
                "title": l10n(row["title"]),
                "order": len(scripts) + 1,
                "level": row["level"] or "B1",
                "mediaId": f"img.{script_id.split('.', 1)[-1]}",
                "keywords": [],
                "sentences": [],
            },
        )
        order = len(script["sentences"]) + 1
        item_id = f"{script_id}.p{order}"
        if item_id in seen:
            issues.append({"level": "error", "code": "E_ID_DUP", "where": where, "message": f"id 重复：{item_id}"})
        seen.add(item_id)
        script["sentences"].append(
            {
                "id": item_id,
                "order": order,
                **l10n(zh, row["pinyin"], row["en"], row["ms"]),
                "level": row["level"] or "B1",
                "sourceRef": row["source_ref"] or "",
            }
        )
    return {"schemaVersion": 1, "scripts": list(scripts.values())}


def build_dialogue(wb, issues: list[dict]) -> dict:
    rows = read_sheet(wb, "03_情景对话")
    scenes: OrderedDict[str, dict] = OrderedDict()
    exchanges: dict[str, dict] = {}
    for row in rows:
        where = f"03_情景对话 第 {row['__row__']} 行"
        scene_id = row["scene_id"]
        topic = scene_id.split(".")[-1]
        title_zh, title_pinyin, title_en = TOPIC_TITLES.get(topic, (topic, "", ""))
        scene = scenes.setdefault(
            scene_id,
            {
                "id": scene_id,
                "topic": topic,
                "title": l10n(title_zh, title_pinyin, title_en),
                "order": len(scenes) + 1,
                "level": row["level"] or "A2",
                "exchanges": [],
            },
        )
        key = row["exchange_id"]
        if key not in exchanges:
            exchanges[key] = {
                "id": key,
                "order": len(scene["exchanges"]) + 1,
                "prompt": None,
                "answers": [],
            }
            scene["exchanges"].append(exchanges[key])
        zh = row["zh"]
        check_text(zh, f"{where} E 列", issues)
        payload = {**l10n(zh, row["pinyin"], row["en"], row["ms"]), "order": 1,
                   "level": row["level"] or "A2", "sourceRef": row["source_ref"] or ""}
        if row["role"] == "answer":
            payload["id"] = f"{key}.a{len(exchanges[key]['answers']) + 1}"
            payload["order"] = len(exchanges[key]["answers"]) + 1
            exchanges[key]["answers"].append(payload)
        else:
            payload["id"] = f"{key}.q"
            if exchanges[key]["prompt"] is not None:
                issues.append({"level": "error", "code": "E_PROMPT_DUP", "where": where,
                               "message": f"同一回合有两个提问：{key}"})
            exchanges[key]["prompt"] = payload
    for key, ex in exchanges.items():
        if ex["prompt"] is None:
            issues.append({"level": "error", "code": "E_NO_ANSWER", "where": key, "message": "回合缺少提问"})
        if not ex["answers"]:
            issues.append({"level": "error", "code": "E_NO_ANSWER", "where": key, "message": "提问没有答句"})
    return {"schemaVersion": 1, "scenes": list(scenes.values())}


def build_oral(wb, profiles: dict[str, dict], issues: list[dict]) -> dict:
    rows = read_sheet(wb, "04_口语练习")
    tasks = []
    for row in rows:
        where = f"04_口语练习 第 {row['__row__']} 行"
        task_id = row["task_id"]
        task_type = row["type"]
        zh = row["prompt_zh"]
        check_text(zh, f"{where} D 列", issues)
        must = [k.strip() for k in re.split(r"[、,，;；]", row["must_include"]) if k.strip()]
        task = {
            "id": task_id,
            "type": task_type,
            "order": int(row["order"]) if row["order"].isdigit() else 0,
            "prompt": l10n(zh),
            "level": row["level"] or "A2",
            "sampleAnswer": row["sample_answer"],
            "mustInclude": must,
            "targetSec": int(row["target_sec"]) if row["target_sec"].isdigit() else 60,
            "draft": not row["sample_answer"],
            "rubric": RUBRIC.get(task_type, RUBRIC["randomQa"]),
            "keywords": must if task_type == "guidePractice" else [],
            "sourceRef": row["source_ref"] or "",
        }
        if task_type == "itinerary":
            profile = profiles.get(task_id, {})
            task["constraints"] = {
                "days": profile.get("days", 0),
                "pax": profile.get("pax", 0),
                "startCity": profile.get("start_city", ""),
                "interests": profile.get("interests", []),
                "diet": profile.get("diet", []),
                "budget": profile.get("budget", ""),
            }
            if task["constraints"]["days"] == 0:
                issues.append({"level": "error", "code": "E_PROFILE_EMPTY", "where": where,
                               "message": "游客画像缺少天数/人数，请补 05_游客画像"})
        tasks.append(task)
    # 同一题型内重排 order，避免 0 / 重复
    counter: dict[str, int] = {}
    for task in tasks:
        counter[task["type"]] = counter.get(task["type"], 0) + 1
        task["order"] = counter[task["type"]]
    return {"schemaVersion": 1, "tasks": tasks}


def read_profiles(wb) -> dict[str, dict]:
    rows = read_sheet(wb, "05_游客画像")
    out: dict[str, dict] = {}
    for row in rows:
        def split(value: str) -> list[str]:
            return [x.strip() for x in re.split(r"[、,，;；]", value) if x.strip()]

        out[row["profile_id"]] = {
            "days": int(row["days"]) if row["days"].isdigit() else 0,
            "pax": int(row["pax"]) if row["pax"].isdigit() else 0,
            "start_city": row["start_city"],
            "interests": split(row["interests"]),
            "diet": split(row["diet"]),
            "budget": row["budget"],
        }
    return out


def build_lexicon(wb, issues: list[dict]) -> dict:
    rows = read_sheet(wb, "06_词表")
    entries = []
    for row in rows:
        where = f"06_词表 第 {row['__row__']} 行"
        zh = row["zh"]
        if not zh:
            issues.append({"level": "error", "code": "E_EMPTY_ZH", "where": where, "message": "词条为空"})
            continue
        entries.append(
            {
                "id": row["vocab_id"],
                "zh": zh,
                "pinyin": row["pinyin"] or to_pinyin(zh),
                "pos": row["pos"],
                "en": row["en"],
                "ms": row["ms"] or MALAY.get(zh, ""),
                "example": row["example_zh"],
                "refId": row["ref_id"],
            }
        )
    return {"schemaVersion": 1, "entries": entries}


def write_json(path: Path, payload: dict) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(payload, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def make_report(modules: dict[str, dict], issues: list[dict]) -> str:
    def count_items(module: dict) -> int:
        total = 0
        for group in module.get("groups", []):
            total += len(group["items"])
        for script in module.get("scripts", []):
            total += len(script["sentences"])
        for scene in module.get("scenes", []):
            total += len(scene["exchanges"])
        total += len(module.get("tasks", []))
        total += len(module.get("entries", []))
        return total

    errors = [i for i in issues if i["level"] == "error"]
    warnings = [i for i in issues if i["level"] == "warning"]
    lines = [
        "# 内容完整性报告",
        "",
        f"> 生成日期：{date.today().isoformat()}　内容版本：1",
        "",
        "## 1. 条目统计",
        "",
        "| 模块 | 条目 |",
        "| --- | ---: |",
    ]
    name_map = {
        "expressions": "常用表达（句）",
        "guide": "导览讲解（跟读句）",
        "dialogue": "情景对话（回合）",
        "oral": "口语练习（题）",
        "lexicon": "词表（词）",
    }
    for key, title in name_map.items():
        lines.append(f"| {title} | {count_items(modules[key])} |")
    lines.append("")
    lines.append(f"**错误 {len(errors)} 条、警告 {len(warnings)} 条。**"
                 + (" 错误必须清零才能发布。" if errors else ""))
    lines.append("")
    if issues:
        lines += ["## 2. 问题清单", "", "| 级别 | 代码 | 位置 | 说明 |", "| --- | --- | --- | --- |"]
        for issue in issues[:300]:
            lines.append(
                f"| {'错误' if issue['level'] == 'error' else '警告'} | `{issue['code']}` | "
                f"{issue['where']} | {issue['message'].replace('|', '/')} |"
            )
        lines.append("")
    else:
        lines += ["## 2. 问题清单", "", "没有发现问题。", ""]
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true", help="只校验，不写 JSON")
    args = parser.parse_args()

    if not SOURCE.exists():
        print(f"[构建失败] 找不到 {SOURCE}，先运行 tools/migrate_docx.py", file=sys.stderr)
        return 1

    wb = load_workbook(SOURCE, data_only=True)
    issues: list[dict] = []

    expressions = build_expressions(wb, issues)
    guide = build_guide(wb, issues)
    dialogue = build_dialogue(wb, issues)
    profiles = read_profiles(wb)
    oral = build_oral(wb, profiles, issues)
    lexicon = build_lexicon(wb, issues)

    modules = {
        "expressions": expressions,
        "guide": guide,
        "dialogue": dialogue,
        "oral": oral,
        "lexicon": lexicon,
    }

    # 讲解页的关键词来自同名的讲解练习，构建时对齐，避免两处各写一份
    # 以 gp.<slug> 与 gd.<slug> 的后缀对齐，改标题文案不会丢关键词
    keyword_by_slug = {
        task["id"][3:]: task["keywords"]
        for task in oral["tasks"]
        if task["type"] == "guidePractice" and task["id"].startswith("gp.")
    }
    for script in guide["scripts"]:
        slug = script["id"][3:] if script["id"].startswith("gd.") else script["id"]
        script["keywords"] = keyword_by_slug.get(slug, [])

    # 未翻译与缺答案统一进警告，别让教研以为「构建通过 = 内容齐了」
    for module_name, module in modules.items():
        for group in module.get("groups", []):
            for item in group["items"]:
                if item["translationStatus"] != "ready":
                    message = "缺英文对照" if not item["text"]["en"] else "缺马来语对照"
                    issues.append({"level": "warning", "code": "W_TRANSLATION",
                                   "where": f"{module_name}/{item['id']}", "message": message})
        for task in module.get("tasks", []):
            if task["draft"]:
                issues.append({"level": "warning", "code": "W_SAMPLE_DRAFT",
                               "where": f"{module_name}/{task['id']}",
                               "message": "示范答案为 draft 或未写，学生端不显示"})

    report = make_report(modules, issues)
    REPORT.parent.mkdir(parents=True, exist_ok=True)
    REPORT.write_text(report, encoding="utf-8")

    errors = [i for i in issues if i["level"] == "error"]
    if args.check:
        print(report)
        return 1 if errors else 0
    if errors:
        print(f"[构建失败] {len(errors)} 条错误，未写入 JSON。详见 {REPORT}", file=sys.stderr)
        for issue in errors[:20]:
            print(f"  - {issue['where']}：{issue['message']}", file=sys.stderr)
        return 1

    write_json(OUT_DIR / "expressions.json", expressions)
    write_json(OUT_DIR / "guide.json", guide)
    write_json(OUT_DIR / "dialogue.json", dialogue)
    write_json(OUT_DIR / "oral.json", oral)
    write_json(OUT_DIR / "lexicon.json", lexicon)
    media_path = OUT_DIR / "media.json"
    if not media_path.exists():
        write_json(media_path, {"audio": {}, "images": {}})

    total = sum(
        [len(g["items"]) for g in expressions["groups"]]
        + [len(s["sentences"]) for s in guide["scripts"]]
        + [len(s["exchanges"]) for s in dialogue["scenes"]]
        + [len(oral["tasks"]), len(lexicon["entries"])]
    )
    write_json(
        OUT_DIR / "manifest.json",
        {
            "schemaVersion": 1,
            "generatedAt": date.today().isoformat(),
            "modules": ["expressions", "guide", "dialogue", "oral", "lexicon", "media"],
            "counts": {
                "expressions": sum(len(g["items"]) for g in expressions["groups"]),
                "guideSentences": sum(len(s["sentences"]) for s in guide["scripts"]),
                "dialogues": sum(len(s["exchanges"]) for s in dialogue["scenes"]),
                "oralTasks": len(oral["tasks"]),
                "lexicon": len(lexicon["entries"]),
            },
        },
    )

    print(f"构建完成：{total} 条内容、{len(errors)} 错误、{len(issues) - len(errors)} 警告")
    print(f"  JSON -> {OUT_DIR}")
    print(f"  报告 -> {REPORT}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
