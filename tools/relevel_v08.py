#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""0.8.0 内容分级迁移：把自定的 A0/A1/A2 重标为 CEFR 三级 A1/A2/B1。

这不是机械加一：每一行按 docs/LEVEL_FRAMEWORK.md 的四项证据重新判级
（任务复杂度 / 语言复杂度 / 熟悉度 / 独立程度），显式映射写在本文件里，
便于教研逐条复核。脚本幂等：重复运行结果一致。

用法：
    PYTHONPATH=build/pydeps python tools/relevel_v08.py
    PYTHONPATH=build/pydeps python tools/content_build.py
"""
from __future__ import annotations

from collections import Counter
from pathlib import Path

from openpyxl import load_workbook

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "content" / "source" / "luyu_content.xlsx"

A1, A2, B1 = "A1", "A2", "B1"

# 01_常用表达：按 (group_id, order) 逐句定级。
EXPRESSION_LEVELS: dict[str, list[str]] = {
    "exp.polite": [A1] * 12,
    "exp.intro": [A1] * 6,
    # 7 条件句、12 开放反馈问句 → A2；其余为固定服务套语。
    "exp.service": [A1, A1, A1, A1, A1, A1, A2, A1, A1, A1, A1, A2],
    # 3 填表、5 楼层+房卡、6 餐厅+时间、10 条件句 → A2。
    "exp.checkin": [A1, A1, A2, A1, A2, A2, A1, A1, A1, A2],
    # 报修、补充物品、预约时间、延退及收费、无热水 → A2。
    "exp.room": [A1, A1, A2, A2, A2, A2, A2, A2, A1, A1],
    # 集合时间、财物提醒、行程单、时长 → A2。
    "exp.tour": [A1, A1, A2, A1, A1, A2, A1, A1, A2, A2],
    # 忌口、过敏备注、辣度说明 → A2。
    "exp.dining": [A1, A1, A1, A2, A2, A1, A2, A1, A1, A1],
    # 退税门槛/开单/乘机规定 → A2。
    "exp.shopping": [A1, A2, A2, A1, A1, A1, A1, A1, A2, A1],
    # 挂失、借充电器、身体不适、找行李、报警、使馆 → A2。
    "exp.emergency": [A1, A1, A2, A1, A2, A2, A2, A1, A2, A2],
}

# 07_岗位短句：每个岗位 6 句。
ROLE_LEVELS: dict[str, list[str]] = {
    "guide": [A1, A1, A1, A2, A2, B1],
    "frontdesk": [A1, A1, A1, A1, B1, A2],
    "housekeeping": [A1, A1, A2, A1, B1, A2],
    "homestay": [A1, A1, A2, A2, A2, B1],
    "interpreter": [A1, A1, A2, A2, B1, A2],
    "fnb": [A1, A1, A2, A1, B1, A2],
    "retail": [A1, A1, A2, A1, B1, A2],
}

# 03_情景对话：按 exchange_id 定级（问句与答句同一回合）。
DIALOGUE_LEVELS: dict[str, str] = {
    "dlg.directions.01": A2, "dlg.directions.02": A2, "dlg.directions.03": A2,
    "dlg.directions.04": A1, "dlg.directions.05": A1,
    "dlg.payment.01": A2, "dlg.payment.02": A2, "dlg.payment.03": A2,
    "dlg.payment.04": A2, "dlg.payment.05": A2,
    "dlg.time.01": A1, "dlg.time.02": A2, "dlg.time.03": A2,
    "dlg.time.04": A1, "dlg.time.05": A2,
    "dlg.food.01": B1, "dlg.food.02": B1, "dlg.food.03": B1,
    "dlg.food.04": A2, "dlg.food.05": B1,
    "dlg.checkin.01": A2, "dlg.checkin.02": A2, "dlg.checkin.03": A2,
    "dlg.checkin.04": B1, "dlg.checkin.05": A2,
    "dlg.room.01": A2, "dlg.room.02": A2, "dlg.room.03": A2,
    "dlg.room.04": A2, "dlg.room.05": A2,
    "dlg.dining.01": A2, "dlg.dining.02": A2, "dlg.dining.03": A2,
    "dlg.dining.04": A2, "dlg.dining.05": A2,
    "dlg.shopping.01": A2, "dlg.shopping.02": A2, "dlg.shopping.03": B1,
    "dlg.shopping.04": A2, "dlg.shopping.05": A2,
    "dlg.pickup.01": A1, "dlg.pickup.02": A1, "dlg.pickup.03": A1,
    "dlg.pickup.04": A1, "dlg.pickup.05": A2,
    "dlg.taxi.01": A2, "dlg.taxi.02": A2, "dlg.taxi.03": A2,
    "dlg.taxi.04": A2, "dlg.taxi.05": A1,
    "dlg.clinic.01": A2, "dlg.clinic.02": B1, "dlg.clinic.03": B1,
    "dlg.clinic.04": B1, "dlg.clinic.05": B1,
    "dlg.bank.01": A2, "dlg.bank.02": A2, "dlg.bank.03": A2,
    "dlg.bank.04": A2, "dlg.bank.05": A1,
}

# 02_导览讲解：4 句以内、90 字以内的单点介绍 → A2；其余成段讲解 → B1。
GUIDE_LEVELS: dict[str, str] = {
    "gd.klcc": A2, "gd.tanjungaru": A2, "gd.tunkuabdulrahman": A2,
    "gd.merdeka": B1, "gd.peranakan": B1, "gd.bakkutteh": B1,
    "gd.satay": B1, "gd.nyonya": B1, "gd.musangking": B1,
    "gd.pewter": B1, "gd.georgetown": B1, "gd.kekloksi": B1,
    "gd.batuferringhi": B1, "gd.stadthuys": B1, "gd.afamosa": B1,
    "gd.jonker": B1, "gd.nasilemak": B1, "gd.laksa": B1,
    "gd.tehtarik": B1, "gd.roticanai": B1, "gd.batik": B1,
    "gd.songket": B1, "gd.clinic": B1, "gd.bank": B1,
}

# 04_口语练习。
ORAL_A2: set[str] = {
    "qa.002", "qa.003", "qa.005", "qa.010", "qa.016", "qa.017", "qa.018",
    "qa.019", "qa.020", "qa.021", "qa.025", "qa.029", "qa.031", "qa.032",
    "qa.034", "qa.035", "qa.037", "qa.038",
    "gp.klcc", "gp.tanjungaru", "gp.tunkuabdulrahman",
}
ORAL_B1: set[str] = {"qa.040"} | {
    "gp.merdeka", "gp.peranakan", "gp.bakkutteh", "gp.satay", "gp.nyonya",
    "gp.musangking", "gp.pewter", "gp.georgetown", "gp.kekloksi",
    "gp.stadthuys", "gp.jonker", "gp.nasilemak", "gp.laksa", "gp.tehtarik",
    "gp.batik", "gp.batuferringhi", "gp.afamosa",
    "itin.a", "itin.b", "itin.c",
}

# 两条早期模板误把占位人名填进「联系电话 / 工作地点」，借本次重标一并修正。
EXPRESSION_FIXES: dict[tuple[str, int], dict[str, str | None]] = {
    ("exp.service", 8): {
        "zh": "需要帮助请打这个电话。",
        "pinyin": None,
        "en": "If you need help, please call this number.",
        "ms": "Jika perlukan bantuan, sila hubungi nombor ini.",
    },
    ("exp.service", 9): {
        "zh": "我的工作地点在大堂服务台。",
        "pinyin": None,
        "en": "My workstation is at the lobby service desk.",
        "ms": "Tempat kerja saya di kaunter perkhidmatan lobi.",
    },
}


def apply_levels(ws, key_col: str, level_col: str, resolver) -> Counter:
    headers = [str(c.value).strip() if c.value else "" for c in ws[1]]
    ki, li = headers.index(key_col) + 1, headers.index(level_col) + 1
    counts: Counter = Counter()
    missing: list[str] = []
    for r in range(2, ws.max_row + 1):
        if ws.cell(r, 1).value in (None, ""):
            continue
        key = ws.cell(r, ki).value
        level = resolver(r, str(key))
        if level is None:
            missing.append(f"{ws.title} row {r} key {key}")
            continue
        ws.cell(r, li).value = level
        counts[level] += 1
    if missing:
        raise SystemExit("未定级：" + "; ".join(missing[:20]))
    return counts


def main() -> None:
    wb = load_workbook(SOURCE)

    def expression_level(r: int, group: str) -> str | None:
        ws = wb["01_常用表达"]
        headers = [str(c.value).strip() if c.value else "" for c in ws[1]]
        order = int(ws.cell(r, headers.index("order") + 1).value)
        levels = EXPRESSION_LEVELS.get(group)
        return levels[order - 1] if levels and 0 < order <= len(levels) else None

    def role_level(r: int, role: str) -> str | None:
        ws = wb["07_岗位短句"]
        headers = [str(c.value).strip() if c.value else "" for c in ws[1]]
        order = int(ws.cell(r, headers.index("order") + 1).value)
        levels = ROLE_LEVELS.get(role)
        return levels[order - 1] if levels and 0 < order <= len(levels) else None

    def dialogue_level(r: int, exchange_id: str) -> str | None:
        return DIALOGUE_LEVELS.get(exchange_id)

    def guide_level(r: int, script_id: str) -> str | None:
        return GUIDE_LEVELS.get(script_id)

    def oral_level(r: int, task_id: str) -> str | None:
        if task_id in ORAL_B1:
            return B1
        if task_id in ORAL_A2:
            return A2
        if task_id.startswith("qa.") or task_id.startswith("gp.") or task_id.startswith("itin."):
            return A1
        return None

    # 先修文案，再定级（键是 group_id + order，不受文案影响）。
    ws = wb["01_常用表达"]
    headers = [str(c.value).strip() if c.value else "" for c in ws[1]]
    for r in range(2, ws.max_row + 1):
        gid = ws.cell(r, headers.index("group_id") + 1).value
        order = ws.cell(r, headers.index("order") + 1).value
        fix = EXPRESSION_FIXES.get((str(gid), int(order or 0)))
        if fix:
            for col, value in fix.items():
                ws.cell(r, headers.index(col) + 1).value = value

    summary: dict[str, Counter] = {}
    summary["expressions"] = apply_levels(
        wb["01_常用表达"], "group_id", "level", expression_level
    )
    summary["role"] = apply_levels(
        wb["07_岗位短句"], "role_id", "level", role_level
    )
    summary["dialogue"] = apply_levels(
        wb["03_情景对话"], "exchange_id", "level", dialogue_level
    )
    summary["guide"] = apply_levels(
        wb["02_导览讲解"], "script_id", "level", guide_level
    )
    summary["oral"] = apply_levels(
        wb["04_口语练习"], "task_id", "level", oral_level
    )
    wb.save(SOURCE)
    for name, counts in summary.items():
        print(f"{name}: {dict(sorted(counts.items()))}")


if __name__ == "__main__":
    main()
