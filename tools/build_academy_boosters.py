#!/usr/bin/env python3
"""Generate academy_boosters.dart from content/source/v093_academy.json.

Two extra stages per existing node double the academy exercise count without
changing the 8-job / 5-place map geometry: an advanced listening check and a
longer consolidation speaking task.
"""
from __future__ import annotations

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "content" / "source" / "v093_academy.json"
OUT = ROOT / "lib" / "features" / "academy" / "academy_boosters.dart"


def q(value: str) -> str:
    return json.dumps(value, ensure_ascii=False)


def main() -> None:
    data = json.loads(SRC.read_text(encoding="utf-8"))["boosters"]
    lines = [
        "import 'academy_models.dart';",
        "",
        "/// v0.9.3 加练关（每个现有节点补 1 个进阶听辨 + 1 个巩固开口）。",
        "///",
        "/// 由 `tools/build_academy_boosters.py` 从 `content/source/v093_academy.json` 生成；",
        "/// 不改变原节点 id、图标、地图坐标或 8 岗位 / 5 地点的布局，只把每关练习量翻倍。",
        "const Map<String, List<JourneyStage>> kAcademyBoosters = <String, List<JourneyStage>>{",
    ]
    for booster in data:
        node_id = booster["nodeId"]
        listen = booster["listen"]
        speak = booster["speak"]
        lines += [
            f"  {q(node_id)}: <JourneyStage>[",
            "    JourneyStage(",
            f"      id: {q(node_id + '.extra_listening')},",
            "      kind: JourneyStageKind.listening,",
            "      title: '进阶听辨',",
            f"      prompt: {q(listen['prompt'])},",
            f"      ttsText: {q(listen['ttsText'])},",
            "      options: <StageOption>[",
        ]
        for text, correct, feedback in listen["options"]:
            flag = ", correct: true" if correct else ""
            lines.append(f"        StageOption({q(text)}{flag}, feedback: {q(feedback)}),")
        lines += [
            "      ],",
            f"      explanation: {q(listen['explanation'])},",
            "    ),",
            "    JourneyStage(",
            f"      id: {q(node_id + '.extra_speaking')},",
            "      kind: JourneyStageKind.speaking,",
            "      title: '巩固开口',",
            "      prompt: '把这段处理说得更完整、更自然，录音后对比示范。',",
            "      speaking: SpeakingTask(",
            f"        targetZh: {q(speak['targetZh'])},",
            f"        pinyin: {q(speak['pinyin'])},",
            "        keywords: <String>["
            + ", ".join(q(k) for k in speak["keywords"])
            + "],",
            f"        tip: {q(speak['tip'])},",
            "        targetSeconds: 18,",
            "      ),",
            "    ),",
            "  ],",
        ]
    lines += [
        "};",
        "",
        "/// 给一个原节点追加加练关，其余元数据原样保留。",
        "JourneyNode withAcademyBoosters(JourneyNode node) {",
        "  final List<JourneyStage>? extra = kAcademyBoosters[node.id];",
        "  if (extra == null || extra.isEmpty) {",
        "    return node;",
        "  }",
        "  return JourneyNode(",
        "    id: node.id,",
        "    track: node.track,",
        "    title: node.title,",
        "    subtitle: node.subtitle,",
        "    place: node.place,",
        "    role: node.role,",
        "    iconKey: node.iconKey,",
        "    accentIndex: node.accentIndex,",
        "    hook: node.hook,",
        "    stages: <JourneyStage>[...node.stages, ...extra],",
        "  );",
        "}",
        "",
    ]
    OUT.write_text("\n".join(lines), encoding="utf-8")
    print(f"wrote {OUT} ({len(data)} nodes, {len(data) * 2} extra stages)")


if __name__ == "__main__":
    main()
