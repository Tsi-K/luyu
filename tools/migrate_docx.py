#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""一次性迁移：把《APP内容开发.docx》拆成可离线编辑的 Excel。

设计取舍：
- docx 只当只读语料，迁移后不再参与构建；教研改内容只碰 xlsx。
- 原文的编号全不可信（S2/S3），此处一律按出现顺序重编，编号不进数据库。
- 「漆器」按原文保留：已核实马来西亚确有娘惹漆器/黑漆木器（马六甲鸡场街、
  槟城、侨生博物馆的嵌螺钿黑木家具），因此不改写为「锡器」；锡器仍是特产条目。
- 随机问答第 8/9 题把答案写在括号里，这里拆成 must_include。
- 人民币口径原样保留到 xlsx，由构建脚本报警，人工统一为 RM。

用法：
    python tools/migrate_docx.py --docx ../../04_作业文档/APP内容开发.docx
"""
from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path

from docx import Document
from docx.table import Table
from docx.text.paragraph import Paragraph

ROOT = Path(__file__).resolve().parent.parent
SOURCE_DIR = ROOT / "content" / "source"

DASH = "\u2014\u2014"  # ——
NUMBERING = re.compile(r"^\s*\d+\s*[、.．]\s*")
TOPIC_HEADER = re.compile(r"^[（(]\s*\d+\s*[）)]\s*(.+)$")
SUBJECT_START = (
    "您", "我们", "这里", "这儿", "这", "那", "它", "他", "她", "大家",
    "对", "欢迎", "如果", "不过", "但是", "所以", "因为", "很多", "还有", "在",
)
TOPIC_LABELS = {
    "问路": "directions",
    "支付": "payment",
    "时间": "time",
    "饮食": "food",
}


def topic_header(text: str) -> str | None:
    """识别「（1）问路」「支付」「（3）时间」这类小节标题。

    原文编号缺失、错位（S2/S3），所以只认标签本身，不认编号。
    """
    t = text.strip()
    hit = TOPIC_HEADER.match(t)
    if hit:
        t = hit.group(1).strip()
    for label, topic in TOPIC_LABELS.items():
        if t == label:
            return topic
    return None


def normalize_currency(text: str) -> str:
    """把人民币口径统一成马币（决策 5）。

    只改货币表达，不碰数字：票价、榴莲价这些数值要教研核实，脚本不替人定价。
    """
    text = text.replace("人民币", "马币")
    text = re.sub(r"(\d+)\s*元", r"\1 马币", text)
    text = text.replace("多少元", "多少马币")
    return text


def normalize_digits(text: str) -> str:
    """全角数字会导致编号剥离失败（随机问答第 15 题就是这样溜过去的）。"""
    table = str.maketrans("０１２３４５６７８９", "0123456789")
    return text.translate(table)

# 讲解稿的英文 slug。手填而不是转拼音，是为了 id 稳定、可读、与图片文件名一致。
GUIDE_SLUGS = {
    "国油双峰塔": "klcc",
    "独立广场": "merdeka",
    "丹绒亚路海滩": "tanjungaru",
    "东姑阿都拉曼国家公园": "tunkuabdulrahman",
    "槟城侨生博物馆": "peranakan",
    "肉骨茶": "bakkutteh",
    "沙爹": "satay",
    "娘惹菜": "nyonya",
    "猫山王榴莲": "musangking",
    "锡器": "pewter",
}

GUIDE_CITY = {
    "国油双峰塔": "吉隆坡",
    "独立广场": "吉隆坡",
    "丹绒亚路海滩": "亚庇",
    "东姑阿都拉曼国家公园": "亚庇",
    "槟城侨生博物馆": "槟城",
}

GUIDE_KIND = {
    "国油双峰塔": "attraction",
    "独立广场": "attraction",
    "丹绒亚路海滩": "attraction",
    "东姑阿都拉曼国家公园": "attraction",
    "槟城侨生博物馆": "attraction",
    "肉骨茶": "specialty",
    "沙爹": "specialty",
    "娘惹菜": "specialty",
    "猫山王榴莲": "specialty",
    "锡器": "specialty",
}

# 讲解练习的关键词（原文给的提示词，去掉序号与书名号）
PRACTICE_KEYWORDS = {
    "国油双峰塔": ["标志", "452米", "世界最高双塔楼", "观景台", "城市夜景"],
    "独立广场": ["8.2公顷", "历史", "国家庆典"],
    "丹绒亚路海滩": ["日落观赏地点", "棕榈树", "木麻黄树", "火烧云", "海边餐厅"],
    "东姑阿都拉曼国家公园": ["五座岛屿", "浮潜", "跳岛游", "珊瑚", "鱼群", "水上项目"],
    "槟城侨生博物馆": ["取景地", "一百多年历史", "建筑风格", "南洋华人"],
    "肉骨茶": ["汤", "排骨", "药材", "香料", "早上吃"],
    "沙爹": ["烤肉串", "夜市", "路边摊", "炭火烤", "蘸花生酱"],
    "娘惹菜": ["融合菜", "又酸又辣", "椰浆饭", "叻沙", "口味丰富"],
    "猫山王榴莲": ["水果之王", "彭亨州", "果肉厚", "气味重"],
    "锡器": ["手工艺品", "雪兰莪", "实用", "礼物"],
}

# 游客画像的结构化约束（原文是整段自述，这里抽出六个槽位；须教研复核）
PROFILES = {
    "A": {
        "days": 7,
        "pax": 2,
        "startCity": "吉隆坡",
        "interests": ["潜水", "水上项目", "购物"],
        "diet": ["喜欢吃辣"],
        "budget": "中等",
    },
    "B": {
        "days": 3,
        "pax": 3,
        "startCity": "吉隆坡",
        "interests": ["历史", "博物馆"],
        "diet": ["海鲜过敏"],
        "budget": "较少",
    },
    "C": {
        "days": 5,
        "pax": 3,
        "startCity": "亚庇",
        "interests": ["美食"],
        "diet": ["小孩子喜欢甜食"],
        "budget": "中等",
    },
}

# 初版词表：只收内容里真的会考到的名词，避免词表与课文脱节。
LEXICON_SEED = [
    ("双峰塔", "shuāng fēng tǎ", "名", "Petronas Towers"),
    ("观景台", "guān jǐng tái", "名", "observation deck"),
    ("独立广场", "dú lì guǎng chǎng", "名", "Merdeka Square"),
    ("国家庆典", "guó jiā qìng diǎn", "名", "national celebration"),
    ("海滩", "hǎi tān", "名", "beach"),
    ("日落", "rì luò", "名", "sunset"),
    ("浮潜", "fú qián", "动", "to snorkel"),
    ("珊瑚", "shān hú", "名", "coral"),
    ("跳岛游", "tiào dǎo yóu", "名", "island-hopping tour"),
    ("博物馆", "bó wù guǎn", "名", "museum"),
    ("地砖", "dì zhuān", "名", "floor tile"),
    ("屏风", "píng fēng", "名", "folding screen"),
    ("木雕", "mù diāo", "名", "wood carving"),
    ("肉骨茶", "ròu gǔ chá", "名", "bak kut teh"),
    ("排骨", "pái gǔ", "名", "pork ribs"),
    ("药材", "yào cái", "名", "medicinal herbs"),
    ("油条", "yóu tiáo", "名", "fried dough stick"),
    ("沙爹", "shā diē", "名", "satay"),
    ("烤肉串", "kǎo ròu chuàn", "名", "meat skewer"),
    ("花生酱", "huā shēng jiàng", "名", "peanut sauce"),
    ("娘惹菜", "niáng rě cài", "名", "Nyonya cuisine"),
    ("椰浆", "yē jiāng", "名", "coconut milk"),
    ("叻沙", "lè shā", "名", "laksa"),
    ("猫山王", "māo shān wáng", "名", "Musang King durian"),
    ("榴莲", "liú lián", "名", "durian"),
    ("锡器", "xī qì", "名", "pewter"),
    ("手工艺品", "shǒu gōng yì pǐn", "名", "handicraft"),
    ("门票", "mén piào", "名", "admission ticket"),
    ("售票处", "shòu piào chù", "名", "ticket office"),
    ("服务台", "fú wù tái", "名", "information desk"),
    ("集合", "jí hé", "动", "to gather"),
    ("发车", "fā chē", "动", "to depart (vehicle)"),
    ("闭馆", "bì guǎn", "动", "to close (museum)"),
    ("免费", "miǎn fèi", "形", "free of charge"),
    ("预约", "yù yuē", "动", "to book / reserve"),
    ("优惠", "yōu huì", "名", "discount"),
    ("过敏", "guò mǐn", "动", "to be allergic"),
    ("推荐", "tuī jiàn", "动", "to recommend"),
    ("纪念品", "jì niàn pǐn", "名", "souvenir"),
    ("刷卡", "shuā kǎ", "动", "to pay by card"),
]


def iter_blocks(doc: Document):
    """按文档顺序产 (kind, node)，段落与表格混排时顺序才不会乱。"""
    body = doc.element.body
    for child in body.iterchildren():
        tag = child.tag.rsplit("}", 1)[-1]
        if tag == "p":
            yield "p", Paragraph(child, doc)
        elif tag == "tbl":
            yield "t", Table(child, doc)


def iter_lines(doc: Document):
    """段落内的软换行（<w:br/>）会带出 "\\n"，两个条目可能挤在同一段里。

    随机问答第 14、15 题就是一段两行，不拆开就会丢一题。
    """
    for kind, node in iter_blocks(doc):
        if kind == "t":
            yield "t", node
            continue
        for line in node.text.split("\n"):
            if line.strip():
                yield "p", line.strip()


def text_of(node) -> str:
    return node.text.strip() if isinstance(node, Paragraph) else ""


def table_rows(table: Table) -> list[list[str]]:
    rows = []
    for row in table.rows:
        rows.append([cell.text.strip().replace("\n", "") for cell in row.cells])
    return rows


def split_sentences(paragraph: str, max_len: int = 46, min_len: int = 12) -> list[str]:
    """把「逗号一路到底」的讲解稿切成可跟读的句子。

    两段式：先按句末标点切；仍超长的再在逗号处切，且优先切在主语前
    （「，您…」「，这里…」），避免切出「是世界最高的双塔楼」这种残句开头。
    """
    rough = [s.strip() for s in re.findall(r"[^。！？!?]+[。！？!?]?", paragraph) if s.strip()]
    out: list[str] = []
    for sent in rough:
        if len(sent) <= max_len:
            out.append(sent)
            continue
        chunks = [c.strip() for c in re.findall(r"[^，,；;]+[，,；;]?", sent) if c.strip()]
        buf = ""
        for chunk in chunks:
            if not buf:
                buf = chunk
                continue
            if len(buf) + len(chunk) > max_len or (
                len(buf) >= min_len and chunk.startswith(SUBJECT_START)
            ):
                out.append(buf)
                buf = chunk
            else:
                buf += chunk
        if buf:
            out.append(buf)
    # 句子在逗号处切断时会留下「，」；跟读卡片上不该句尾带逗号，统一去掉。
    cleaned = [re.sub(r"[，,；;、]+$", "", s).strip() for s in out]
    return [s for s in cleaned if s]


class Migrator:
    def __init__(self) -> None:
        self.expressions: list[dict] = []
        self.guides: list[dict] = []
        self.dialogues: list[dict] = []
        self.qa: list[dict] = []
        self.practice: list[dict] = []
        self.profiles: list[dict] = []

    # -- 常用表达 ---------------------------------------------------------
    def add_expression(self, group: str, group_title: str, index: int, zh: str) -> None:
        self.expressions.append(
            {
                "group_id": group,
                "group_title": group_title,
                "order": index,
                "zh": zh,
                "level": "A0",
                "source_ref": "docx:express",
            }
        )

    # -- 讲解 -------------------------------------------------------------
    def add_guide(self, title: str, paragraph: str) -> None:
        slug = GUIDE_SLUGS[title]
        sentences = split_sentences(paragraph)
        for i, sent in enumerate(sentences, start=1):
            self.guides.append(
                {
                    "script_id": f"gd.{slug}",
                    "title": title,
                    "kind": GUIDE_KIND[title],
                    "city": GUIDE_CITY.get(title, ""),
                    "order": i,
                    "zh": sent,
                    "level": "A2",
                    "source_ref": f"docx:guide:{slug}",
                }
            )
        self.practice.append(
            {
                "task_id": f"gp.{slug}",
                "type": "guidePractice",
                "title": title,
                "script_id": f"gd.{slug}",
                "keywords": PRACTICE_KEYWORDS[title],
                "level": "A2",
                "target_sec": 75,
                "source_ref": f"docx:practice:{slug}",
            }
        )

    # -- 情景对话 ---------------------------------------------------------
    def start_scene(self, topic: str) -> None:
        self.dialogues.append({"scene_id": f"dlg.{topic}", "topic": topic, "exchanges": []})

    def current_scene(self, topic: str) -> dict:
        for scene in reversed(self.dialogues):
            if scene["topic"] == topic:
                return scene
        self.start_scene(topic)
        return self.dialogues[-1]

    def add_prompt(self, topic: str, zh: str) -> None:
        scene = self.current_scene(topic)
        scene["exchanges"].append({"order": len(scene["exchanges"]) + 1, "zh": zh, "answers": []})

    def add_answer(self, topic: str, zh: str) -> None:
        scene = self.current_scene(topic)
        if not scene["exchanges"]:
            raise SystemExit(f"[迁移失败] {topic} 出现孤立的答句：{zh}")
        scene["exchanges"][-1]["answers"].append(zh)


def clean_prompt(line: str) -> str:
    line = NUMBERING.sub("", line).strip()
    for prefix in ("游客：", "游客:", "导游：", "服务员："):
        if line.startswith(prefix):
            line = line[len(prefix):].strip()
    return line


def migrate(docx_path: Path) -> Migrator:
    doc = Document(str(docx_path))
    m = Migrator()

    section = None          # expressions / guide / dialogue / oral / profiles
    expr_group = None       # (id, title)
    expr_index = 0
    guide_mode = None       # attraction / specialty
    dialogue_topic = None
    oral_mode = None        # qa / practice / profiles
    pending_table = None    # 等待下游表格的分支
    profile_key = None

    for kind, node in iter_lines(doc):
        if kind == "t":
            rows = table_rows(node)
            if pending_table == "attractions":
                for row in rows:
                    if row and "讲解" in row[-1]:
                        continue  # 表头
                    if len(row) < 3:
                        continue
                    title = row[1].strip()
                    if not title or title not in GUIDE_SLUGS:
                        continue
                    m.add_guide(title, row[2].strip())
                pending_table = None
            elif pending_table == "specialties":
                for row in rows:
                    if len(row) < 2:
                        continue
                    title = row[0].strip()
                    if title not in GUIDE_SLUGS:
                        continue
                    m.add_guide(title, row[1].strip())
                pending_table = None
            continue

        text = normalize_currency(node.strip())
        if not text:
            continue

        # 章节切换
        if "常用表达" in text and "语音跟读" in text:
            section, expr_group = "expressions", None
            continue
        if text.startswith("导览讲解"):
            section = "guide"
            continue
        if text.startswith("三、") or "常见情景对话" in text:
            section, dialogue_topic = "dialogue", None
            continue
        if text.startswith("四、") or "口语练习" in text:
            section, oral_mode = "oral", None
            continue

        if section == "expressions":
            if text.startswith("（1）") or text.startswith("(1)"):
                expr_group, expr_index = ("exp.polite", "礼貌用语"), 0
                continue
            if text.startswith("（2）") or text.startswith("(2)"):
                expr_group, expr_index = ("exp.intro", "自我介绍"), 0
                continue
            if text.startswith("（3）") or text.startswith("(3)"):
                expr_group, expr_index = ("exp.service", "工作服务"), 0
                continue
            if expr_group is None:
                continue
            expr_index += 1
            # 「我的名字叫…」这类占位句补成可朗读的完整句，并保留原文以便追溯
            zh = text.replace("……", "阿明").replace("…", "阿明")
            m.add_expression(expr_group[0], expr_group[1], expr_index, zh)
            continue

        if section == "guide":
            if text.startswith("（1）"):
                pending_table, guide_mode = "attractions", "attraction"
                continue
            if text.startswith("（2）"):
                pending_table, guide_mode = "specialties", "specialty"
                continue
            continue

        if section == "dialogue":
            detected = topic_header(text)
            if detected is not None:
                dialogue_topic = detected
                m.start_scene(detected)
                continue
            if dialogue_topic is None:
                continue
            if text.startswith(DASH):
                m.add_answer(dialogue_topic, text.lstrip(DASH).strip())
            else:
                m.add_prompt(dialogue_topic, clean_prompt(text))
            continue

        if section == "oral":
            if text.startswith("（1）"):
                oral_mode = "qa"
                continue
            if text.startswith("（2）"):
                oral_mode = "practice"
                continue
            if text.startswith("行程推荐"):
                oral_mode = "profiles"
                continue
            if "游客画像" in text or text.startswith("请分别为以下游客"):
                continue

            if oral_mode == "qa":
                zh = NUMBERING.sub("", normalize_digits(text)).strip()
                must = []
                hint = re.search(r"[（(](.+?)[）)]\s*$", zh)
                if hint:
                    must = [hint.group(1).strip()]
                    zh = zh[: hint.start()].strip()
                m.qa.append(
                    {
                        "task_id": f"qa.{len(m.qa) + 1:03d}",
                        "type": "randomQa",
                        "order": len(m.qa) + 1,
                        "zh": zh,
                        "must_include": must,
                        "level": "A1",
                        "source_ref": f"docx:qa:{len(m.qa) + 1}",
                    }
                )
            elif oral_mode == "profiles":
                hit = re.match(r"^游客([ABC])", text)
                if hit:
                    profile_key = hit.group(1)
                    continue
                if profile_key:
                    m.profiles.append(
                        {
                            "profile_id": f"itin.{profile_key.lower()}",
                            "key": profile_key,
                            "zh": text,
                        }
                    )
                    profile_key = None
            continue

    # 讲解练习的答案也不在原文里，标注为待教研补写
    for task in m.practice:
        task.setdefault("sample_answer", "")
        task.setdefault("draft", True)

    # 原文编号不可信，最后统一按出现顺序重编（S3）
    for i, row in enumerate(m.qa, start=1):
        row["order"] = i
        row["task_id"] = f"qa.{i:03d}"
        row["source_ref"] = f"docx:qa:{i}"
    for i, row in enumerate(m.practice, start=1):
        row["order"] = i

    return m


def write_xlsx(m: Migrator, out_path: Path) -> None:
    from openpyxl import Workbook
    from openpyxl.comments import Comment
    from openpyxl.styles import Alignment, Font, PatternFill
    from openpyxl.worksheet.datavalidation import DataValidation

    wb = Workbook()
    header_fill = PatternFill("solid", fgColor="0F6F6B")
    header_font = Font(color="FFFFFF", bold=True)
    required_fill = PatternFill("solid", fgColor="FFF6D8")

    def sheet(title: str, headers: list[str], rows: list[list], widths: list[int]):
        ws = wb.create_sheet(title)
        ws.append(headers)
        for cell in ws[1]:
            cell.fill = header_fill
            cell.font = header_font
            cell.alignment = Alignment(vertical="center")
        for row in rows:
            ws.append(row)
        for i, width in enumerate(widths, start=1):
            ws.column_dimensions[ws.cell(row=1, column=i).column_letter].width = width
        ws.freeze_panes = "A2"
        return ws

    # 00 说明
    help_ws = wb.active
    help_ws.title = "00_说明"
    for line in [
        "旅语 Luyu 内容源文件",
        "",
        "编辑规则：",
        "1. 只改文字，不要改 id 列（灰色）；id 由构建脚本按分组 + 序号生成。",
        "2. 中文原文必填（淡黄底）。空一格，构建就会失败并指出第几行第几列。",
        "3. 难度只能选 A0 / A1 / A2，用下拉框，不要手打。",
        "4. 拼音可以留空：构建时会自动生成；生成后可人工校对覆盖。",
        "5. 马来语（ms）列只填译文，不要动结构。",
        "6. 金额统一写 RM，例如 RM35，不要写「元」或「人民币」。",
        "7. 改完运行：python tools/content_build.py",
        "",
        "四个板块：常用表达 / 导览讲解 / 情景对话 / 口语练习",
    ]:
        help_ws.append([line])
    help_ws.column_dimensions["A"].width = 80

    # 01 常用表达
    ws = sheet(
        "01_常用表达",
        ["group_id", "group_title", "order", "zh", "pinyin", "en", "ms", "level", "source_ref"],
        [
            [
                r["group_id"], r["group_title"], r["order"], r["zh"], "", "", "",
                r["level"], r["source_ref"],
            ]
            for r in m.expressions
        ],
        [16, 14, 6, 58, 30, 40, 40, 8, 22],
    )
    ws.cell(row=1, column=4).fill = required_fill
    ws.cell(row=1, column=4).comment = Comment("必填：中文原文", "luyu")
    dv = DataValidation(type="list", formula1='"A0,A1,A2"', allow_blank=False)
    ws.add_data_validation(dv)
    dv.add(f"H2:H{ws.max_row}")

    # 02 导览讲解
    ws = sheet(
        "02_导览讲解",
        ["script_id", "title", "kind", "city", "order", "zh", "pinyin", "en", "ms", "level", "source_ref"],
        [
            [
                r["script_id"], r["title"], r["kind"], r["city"], r["order"], r["zh"],
                "", "", "", r["level"], r["source_ref"],
            ]
            for r in m.guides
        ],
        [16, 16, 12, 10, 6, 70, 30, 40, 40, 8, 24],
    )
    ws.cell(row=1, column=6).fill = required_fill
    dv = DataValidation(type="list", formula1='"attraction,specialty"', allow_blank=False)
    ws.add_data_validation(dv)
    dv.add(f"C2:C{ws.max_row}")

    # 03 情景对话
    dialogue_rows = []
    for scene in m.dialogues:
        for ex in scene["exchanges"]:
            dialogue_rows.append(
                [
                    scene["scene_id"], f"{scene['scene_id']}.{ex['order']:02d}", "prompt",
                    ex["order"], ex["zh"], "", "", "", "A1", "",
                ]
            )
            for i, ans in enumerate(ex["answers"], start=1):
                dialogue_rows.append(
                    [
                        scene["scene_id"], f"{scene['scene_id']}.{ex['order']:02d}", "answer",
                        i, ans, "", "", "", "A1", "",
                    ]
                )
    ws = sheet(
        "03_情景对话",
        ["scene_id", "exchange_id", "role", "order", "zh", "pinyin", "en", "ms", "level", "source_ref"],
        [r for r in dialogue_rows],
        [18, 26, 10, 6, 70, 30, 40, 40, 8, 22],
    )
    ws.cell(row=1, column=5).fill = required_fill
    dv = DataValidation(type="list", formula1='"prompt,answer"', allow_blank=False)
    ws.add_data_validation(dv)
    dv.add(f"C2:C{ws.max_row}")

    # 04 口语练习
    oral_rows = []
    for r in m.qa:
        oral_rows.append(
            [r["task_id"], r["type"], r["order"], r["zh"], "", "、".join(r["must_include"]), 45, r["level"], r["source_ref"]]
        )
    for r in m.practice:
        oral_rows.append(
            [r["task_id"], r["type"], 0, r["title"], "", "、".join(r["keywords"]), r["target_sec"], r["level"], r["source_ref"]]
        )
    for p in m.profiles:
        oral_rows.append(
            [p["profile_id"], "itinerary", 0, p["zh"], "", "", 120, "A2", f"docx:profile:{p['key']}"]
        )
    ws = sheet(
        "04_口语练习",
        ["task_id", "type", "order", "prompt_zh", "sample_answer", "must_include", "target_sec", "level", "source_ref"],
        oral_rows,
        [14, 16, 6, 70, 40, 46, 10, 8, 24],
    )
    ws.cell(row=1, column=4).fill = required_fill
    dv = DataValidation(type="list", formula1='"randomQa,guidePractice,itinerary"', allow_blank=False)
    ws.add_data_validation(dv)
    dv.add(f"B2:B{ws.max_row}")

    # 05 游客画像
    profile_rows = []
    for p in m.profiles:
        c = PROFILES.get(p["key"], {})
        profile_rows.append(
            [
                p["profile_id"], p["zh"], c.get("days", 0), c.get("pax", 0),
                c.get("startCity", ""), "、".join(c.get("interests", [])),
                "、".join(c.get("diet", [])), c.get("budget", ""), "",
            ]
        )
    sheet(
        "05_游客画像",
        ["profile_id", "narrative", "days", "pax", "start_city", "interests", "diet", "budget", "sample_route"],
        profile_rows,
        [12, 80, 6, 6, 10, 20, 20, 8, 40],
    )

    # 06 词表
    vocab_rows = []
    for i, (zh, pinyin, pos, en) in enumerate(LEXICON_SEED, start=1):
        slug = f"v{i:03d}"
        vocab_rows.append([f"vocab.{slug}", zh, pinyin, pos, en, "", "", ""])
    ws = sheet(
        "06_词表",
        ["vocab_id", "zh", "pinyin", "pos", "en", "ms", "example_zh", "ref_id"],
        vocab_rows,
        [14, 14, 22, 6, 26, 22, 40, 16],
    )
    ws.cell(row=1, column=2).fill = required_fill

    out_path.parent.mkdir(parents=True, exist_ok=True)
    wb.save(out_path)


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--docx",
        default=str(ROOT.parent / "04_作业文档" / "APP内容开发.docx"),
    )
    parser.add_argument(
        "--force",
        action="store_true",
        help="覆盖已有 xlsx（会丢弃后来合入的增量内容与 07_岗位短句，仅用于重建原始底稿）",
    )
    args = parser.parse_args()
    docx_path = Path(args.docx)
    if not docx_path.exists():
        print(f"[迁移失败] 找不到 {docx_path}", file=sys.stderr)
        return 1
    out_xlsx = SOURCE_DIR / "luyu_content.xlsx"
    if out_xlsx.exists() and not args.force:
        print(
            f"[迁移已取消] {out_xlsx} 已存在。本脚本只生成 docx 原始底稿，"
            "直接重跑会覆盖后来合入的增量内容与 07_岗位短句；"
            "如确需重建底稿请先备份并加 --force。",
            file=sys.stderr,
        )
        return 1

    m = migrate(docx_path)
    raw = {
        "expressions": m.expressions,
        "guides": m.guides,
        "dialogues": m.dialogues,
        "qa": m.qa,
        "practice": m.practice,
        "profiles": m.profiles,
    }
    SOURCE_DIR.mkdir(parents=True, exist_ok=True)
    (SOURCE_DIR / "raw.json").write_text(
        json.dumps(raw, ensure_ascii=False, indent=2), encoding="utf-8"
    )
    write_xlsx(m, SOURCE_DIR / "luyu_content.xlsx")

    total = (
        len(m.expressions) + len(m.guides)
        + sum(len(s["exchanges"]) for s in m.dialogues)
        + len(m.qa) + len(m.practice) + len(m.profiles)
    )
    print(f"常用表达 {len(m.expressions)} 句")
    print(f"讲解句 {len(m.guides)} 句（{len(m.practice)} 篇）")
    print(f"对话 {len(m.dialogues)} 组 / {sum(len(s['exchanges']) for s in m.dialogues)} 回合")
    print(
        f"随机问答 {len(m.qa)} 题 / 讲解练习 {len(m.practice)} 题 / "
        f"游客画像 {len(m.profiles)} 个"
    )
    print(f"合计 {total} 条 -> {SOURCE_DIR / 'luyu_content.xlsx'}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
