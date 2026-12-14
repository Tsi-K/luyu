#!/usr/bin/env python
"""为跟读打分生成参考特征（MFCC），离线跑一次即可。

与 App 内的 Dart 实现共用同一组参数：16kHz、25ms 窗、10ms 步长、
26 个 Mel 滤波器、13 维 MFCC + 每帧能量。导出为 int8 量化 + base64，
体积约为原始 float 的三分之一。
"""

from __future__ import annotations

import base64
import json
import math
import os
import sys

import numpy as np
import soundfile as sf
from scipy.signal import resample_poly

SR = 16000
WIN = 400          # 25 ms
HOP = 160          # 10 ms
NFFT = 512
NFILT = 26
NCEPS = 13

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CONTENT = os.path.join(ROOT, "assets", "content")
AUDIO = os.path.join(ROOT, "assets", "audio")
OUT = os.path.join(CONTENT, "features")


def load_mono_16k(path: str) -> np.ndarray:
    data, sr = sf.read(path, dtype="float32", always_2d=False)
    if data.ndim > 1:
        data = data.mean(axis=1)
    if sr != SR:
        g = math.gcd(SR, sr)
        data = resample_poly(data, SR // g, sr // g).astype(np.float32)
    return data


def mel_filterbank() -> np.ndarray:
    def hz2mel(f):
        return 2595.0 * np.log10(1.0 + f / 700.0)

    def mel2hz(m):
        return 700.0 * (10.0 ** (m / 2595.0) - 1.0)

    low, high = 0.0, SR / 2
    mels = np.linspace(hz2mel(low), hz2mel(high), NFILT + 2)
    bins = np.floor((NFFT + 1) * mel2hz(mels) / SR).astype(int)
    fb = np.zeros((NFILT, NFFT // 2 + 1), dtype=np.float32)
    for i in range(1, NFILT + 1):
        l, c, r = bins[i - 1], bins[i], bins[i + 1]
        for k in range(l, c):
            fb[i - 1, k] = (k - l) / max(c - l, 1)
        for k in range(c, r):
            fb[i - 1, k] = (r - k) / max(r - c, 1)
    return fb


FB = mel_filterbank()
DCT = np.array(
    [[math.cos(math.pi * k * (2 * n + 1) / (2 * NFILT)) * (1 / math.sqrt(2) if k == 0 else 1)
      for n in range(NFILT)] for k in range(NCEPS)],
    dtype=np.float32,
) * math.sqrt(2.0 / NFILT)


def mel_spectrum(sig: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    sig = np.append(sig[0], sig[1:] - 0.97 * sig[:-1]).astype(np.float32)
    if len(sig) < WIN:
        sig = np.pad(sig, (0, WIN - len(sig)))
    frames = 1 + (len(sig) - WIN) // HOP
    idx = np.arange(WIN)[None, :] + HOP * np.arange(frames)[:, None]
    win = sig[idx] * np.hamming(WIN).astype(np.float32)
    spec = np.abs(np.fft.rfft(win, n=NFFT)) ** 2
    mel = np.log(spec @ FB.T + 1e-8)
    ceps = mel @ DCT.T
    ceps -= ceps.mean(axis=0, keepdims=True)
    energy = np.log(np.sqrt((win ** 2).mean(axis=1)) + 1e-8)
    return ceps.astype(np.float32), energy.astype(np.float32)


def build(sentence_id: str, path: str) -> dict:
    sig = load_mono_16k(path)
    ceps, energy = mel_spectrum(sig)
    scale = float(np.abs(ceps).max() or 1.0)
    q = np.clip(np.round(ceps / scale * 127), -127, 127).astype(np.int8)
    return {
        "id": sentence_id,
        "durMs": int(round(len(sig) / SR * 1000)),
        "frames": q.shape[0],
        "scale": round(scale, 6),
        "mfcc": base64.b64encode(q.tobytes()).decode("ascii"),
        "energy": base64.b64encode(
            np.round(np.clip(energy, -20, 20) / 20 * 127).astype(np.int8).tobytes()
        ).decode("ascii"),
    }


def collect_texts(node, out: dict[str, dict]) -> None:
    """从内容 JSON 里收集 id -> {zh, pinyin}，供 App 按原文反查。"""
    if isinstance(node, dict):
        item_id = node.get("id")
        zh = node.get("zh")
        if isinstance(item_id, str) and isinstance(zh, str) and zh.strip():
            out.setdefault(item_id, {"zh": zh.strip(), "pinyin": node.get("pinyin") or ""})
        for value in node.values():
            collect_texts(value, out)
    elif isinstance(node, list):
        for value in node:
            collect_texts(value, out)


def main() -> int:
    texts: dict[str, dict] = {}
    for name in ("guide", "dialogue", "oral", "expressions"):
        path = os.path.join(CONTENT, f"{name}.json")
        if os.path.exists(path):
            collect_texts(json.load(open(path, encoding="utf-8")), texts)
    media = json.load(open(os.path.join(CONTENT, "media.json"), encoding="utf-8"))["audio"]
    items = {}
    missing = []
    for media_id in media:
        path = os.path.join(ROOT, "assets", "audio", media_id.replace(".", "_") + ".mp3")
        if not os.path.exists(path):
            missing.append(media_id)
            continue
        rec = build(media_id, path)
        info = texts.get(media_id, {})
        rec["zh"] = info.get("zh", "")
        rec["syllables"] = len([x for x in str(info.get("pinyin", "")).split() if x])
        items[media_id] = rec
    os.makedirs(OUT, exist_ok=True)
    out = {"version": 1, "sr": SR, "hop": HOP, "win": WIN, "nfilt": NFILT, "nceps": NCEPS, "items": items}
    path = os.path.join(OUT, "guide_mfcc.json")
    with open(path, "w", encoding="utf-8") as fh:
        json.dump(out, fh, ensure_ascii=False, separators=(",", ":"))
    print(f"写 {len(items)} 条 -> {path} ({os.path.getsize(path)/1024:.1f} KB)，缺失音频 {len(missing)}")
    if missing:
        print("缺:", missing[:8])

    # 自检：同一句自比≈0，跨句距离应明显更大
    ids = list(items)[:12]
    def arr(rec):
        q = np.frombuffer(base64.b64decode(rec["mfcc"]), dtype=np.int8)
        return q.reshape(-1, NCEPS).astype(np.float32) * rec["scale"] / 127
    def dtw(a, b):
        n, m = len(a), len(b)
        cost = np.full((n + 1, m + 1), np.inf, dtype=np.float32)
        cost[0, 0] = 0
        for i in range(1, n + 1):
            for j in range(1, m + 1):
                d = np.linalg.norm(a[i - 1] - b[j - 1])
                cost[i, j] = d + min(cost[i - 1, j], cost[i, j - 1], cost[i - 1, j - 1])
        return cost[n, m] / (n + m)
    self_d = np.mean([dtw(arr(items[k]), arr(items[k])) for k in ids[:4]])
    cross = np.mean([dtw(arr(items[ids[i]]), arr(items[ids[(i + 1) % len(ids)]])) for i in range(4)])
    print(f"自比 {self_d:.3f}  跨句 {cross:.3f}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
