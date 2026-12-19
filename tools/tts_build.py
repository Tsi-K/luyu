#!/usr/bin/env python3
"""批量生成示范音（Edge TTS 默认，Azure 可切换）。

从 assets/content/*.json 的已构建内容里读出所有可配音句子，按条合成 mp3，
并回填 assets/content/media.json 的 audio 表（id -> assets/audio/xxx.mp3）。

用法：
  python tools/tts_build.py --limit 3          # 只生成前 3 条，试听
  python tools/tts_build.py                    # 全量生成（已存在的会跳过）
  python tools/tts_build.py --force            # 覆盖重生成
  python tools/tts_build.py --provider azure   # 需要 AZURE_SPEECH_KEY / AZURE_SPEECH_REGION

产物命名与 MATERIALS.md §2 保持一致：id 里的 "." 换成 "_" 存 mp3。
"""

from __future__ import annotations

import argparse
import asyncio
import json
import os
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CONTENT = ROOT / "assets" / "content"
AUDIO = ROOT / "assets" / "audio"

# 音色策略：表达用女声、对话提问女声 / 回答男声、讲解男声。
VOICE_WOMAN = "zh-CN-XiaoxiaoNeural"
VOICE_MAN = "zh-CN-YunxiNeural"

# 语速：学习者友好，讲解略慢。
RATE_EXP = "-10%"
RATE_DIALOGUE = "-10%"
RATE_GUIDE = "-5%"
RATE_ACADEMY = "-10%"


def load_json(name: str) -> dict:
    with (CONTENT / name).open(encoding="utf-8") as fh:
        return json.load(fh)


def collect_lines() -> list[dict]:
    """返回 [{id, text, voice, rate}]，顺序即生成顺序。"""
    lines: list[dict] = []

    for group in load_json("expressions.json")["groups"]:
        for item in group["items"]:
            lines.append(
                dict(id=item["id"], text=item["zh"], voice=VOICE_WOMAN, rate=RATE_EXP)
            )

    for scene in load_json("dialogue.json")["scenes"]:
        for ex in scene["exchanges"]:
            lines.append(
                dict(
                    id=ex["prompt"]["id"],
                    text=ex["prompt"]["zh"],
                    voice=VOICE_WOMAN,
                    rate=RATE_DIALOGUE,
                )
            )
            for ans in ex["answers"]:
                lines.append(
                    dict(id=ans["id"], text=ans["zh"], voice=VOICE_MAN, rate=RATE_DIALOGUE)
                )

    for script in load_json("guide.json")["scripts"]:
        for sentence in script["sentences"]:
            lines.append(
                dict(
                    id=sentence["id"],
                    text=sentence["zh"],
                    voice=VOICE_MAN,
                    rate=RATE_GUIDE,
                )
            )

    # 口语练习：随机问答只给「问题」配音（示范答案是草稿，不配音）。
    for task in load_json("oral.json")["tasks"]:
        if task.get("type") != "randomQa":
            continue
        lines.append(
            dict(
                id=f"{task['id']}.q",
                text=task["prompt"]["zh"],
                voice=VOICE_WOMAN,
                rate=RATE_DIALOGUE,
            )
        )

    # 词表：单词发音，跟表达同一档语速。
    for entry in load_json("lexicon.json")["entries"]:
        lines.append(
            dict(
                id=entry["id"],
                text=entry["zh"],
                voice=VOICE_WOMAN,
                rate=RATE_EXP,
            )
        )

    # 南洋通关：听辨门 / 语音挑战的示范句。此前这两处只走系统 TTS，
    # Android / Windows 原生语音听起来机械；这里一并生成神经语音并登记，
    # 页面优先播放这些 mp3，资源缺失时才回退系统 TTS。
    lines.extend(collect_academy_lines())
    return lines


def _dart_string(raw: str) -> str:
    return raw.replace(r"\'", "'").replace(r"\\", "\\")


def collect_academy_lines() -> list[dict]:
    """从学院关卡数据里提取 ttsText（听辨门）与 speaking.targetZh（语音挑战）。"""
    lines: list[dict] = []
    academy = ROOT / "lib" / "features" / "academy"
    for name in ("academy_catalog.dart", "academy_places.dart", "academy_boosters.dart"):
        source = (academy / name).read_text(encoding="utf-8")
        for chunk in source.split("JourneyStage(")[1:]:
            id_match = re.search(r"""id:\s*['"]([^'"]+)['"]""", chunk)
            if id_match is None:
                continue
            audio_id = f"academy.{id_match.group(1)}"
            tts_match = re.search(
                r"""ttsText:\s*(?:'((?:\\.|[^'])*)'|"((?:\\.|[^"])*)")""",
                chunk,
            )
            if tts_match is not None:
                raw_text = tts_match.group(1) if tts_match.group(1) is not None else tts_match.group(2)
                lines.append(
                    dict(
                        id=audio_id,
                        text=_dart_string(raw_text),
                        voice=VOICE_WOMAN,
                        rate=RATE_ACADEMY,
                    )
                )
            if "speaking: SpeakingTask(" in chunk:
                speaking = chunk.split("speaking: SpeakingTask(", 1)[1]
                target_match = re.search(
                    r"""targetZh:\s*(?:'((?:\\.|[^'])*)'|"((?:\\.|[^"])*)")""",
                    speaking,
                )
                if target_match is not None:
                    raw_target = (
                        target_match.group(1)
                        if target_match.group(1) is not None
                        else target_match.group(2)
                    )
                    lines.append(
                        dict(
                            id=audio_id,
                            text=_dart_string(raw_target),
                            voice=VOICE_WOMAN,
                            rate=RATE_ACADEMY,
                        )
                    )
    return lines


def audio_path(item_id: str) -> Path:
    return AUDIO / (item_id.replace(".", "_") + ".mp3")


async def synth_edge(line: dict, path: Path) -> None:
    import edge_tts  # type: ignore

    communicate = edge_tts.Communicate(line["text"], line["voice"], rate=line["rate"])
    await communicate.save(str(path))


async def synth_azure(line: dict, path: Path) -> None:
    """Azure 版本：只需要环境变量，安装 azure-cognitiveservices-speech 即可用。"""
    import azure.cognitiveservices.speech as speechsdk  # type: ignore

    key = os.environ.get("AZURE_SPEECH_KEY")
    region = os.environ.get("AZURE_SPEECH_REGION")
    if not key or not region:
        raise SystemExit("缺少 AZURE_SPEECH_KEY / AZURE_SPEECH_REGION")
    config = speechsdk.SpeechConfig(subscription=key, region=region)
    config.speech_synthesis_voice_name = line["voice"]
    config.speech_synthesis_output_format = (
        speechsdk.SpeechSynthesisOutputFormat.Audio48Khz96KBitRateMonoMp3
    )
    rate = float(line["rate"].rstrip("%")) / 100.0 + 1.0
    ssml = (
        f'<speak version="1.0" xml:lang="zh-CN"><voice name="{line["voice"]}">'
        f'<prosody rate="{rate:.2f}">{line["text"]}</prosody></voice></speak>'
    )
    synthesizer = speechsdk.SpeechSynthesizer(speech_config=config, audio_config=None)
    result = synthesizer.speak_ssml_async(ssml).get()
    if result.reason != speechsdk.ResultReason.SynthesizingAudioCompleted:
        raise RuntimeError(f"Azure 合成失败：{line['id']} {result.reason}")
    path.write_bytes(result.audio_data)


async def generate(lines: list[dict], provider: str, force: bool, workers: int) -> int:
    AUDIO.mkdir(parents=True, exist_ok=True)
    todo = [ln for ln in lines if force or not audio_path(ln["id"]).exists()]
    if not todo:
        print(f"全部 {len(lines)} 条已存在，无需生成。")
        return 0
    sem = asyncio.Semaphore(workers)
    done = 0
    failed: list[str] = []

    async def one(line: dict) -> None:
        nonlocal done
        path = audio_path(line["id"])
        async with sem:
            try:
                if provider == "edge":
                    await synth_edge(line, path)
                else:
                    await synth_azure(line, path)
                done += 1
                print(f"[{done}/{len(todo)}] {line['id']} -> {path.name}", flush=True)
            except Exception as exc:  # noqa: BLE001
                failed.append(f"{line['id']}: {exc}")
                print(f"[失败] {line['id']}: {exc}", flush=True)
                if path.exists():
                    path.unlink()

    await asyncio.gather(*(one(ln) for ln in todo))
    if failed:
        print(f"\n{len(failed)} 条失败：")
        for item in failed:
            print(" -", item)
        return 1
    return 0


def update_media(lines: list[dict]) -> None:
    media_file = CONTENT / "media.json"
    media = load_json("media.json") if media_file.exists() else {"audio": {}, "images": {}}
    audio = media.setdefault("audio", {})
    for line in lines:
        if audio_path(line["id"]).exists():
            audio[line["id"]] = f"assets/audio/{audio_path(line['id']).name}"
    media_file.write_text(
        json.dumps(media, ensure_ascii=False, indent=2, sort_keys=True) + "\n",
        encoding="utf-8",
    )
    print(f"media.json: {len(audio)} 条音频登记完成")


def main() -> int:
    parser = argparse.ArgumentParser(description="批量生成示范音并回填 media.json")
    parser.add_argument("--provider", choices=["edge", "azure"], default="edge")
    parser.add_argument("--limit", type=int, default=0, help="只生成前 N 条，用于试听")
    parser.add_argument("--force", action="store_true", help="覆盖已存在的音频")
    parser.add_argument("--workers", type=int, default=6, help="并发数，默认 6")
    args = parser.parse_args()

    lines = collect_lines()
    if args.limit:
        lines = lines[: args.limit]
    print(f"待处理 {len(lines)} 条（provider={args.provider}）")
    code = asyncio.run(generate(lines, args.provider, args.force, args.workers))
    update_media(lines if not args.limit else collect_lines())
    return code


if __name__ == "__main__":
    sys.exit(main())
