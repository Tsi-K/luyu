"""轮询 GitHub Actions：等某个分支/标签的最新 run 结束。

用法：TSI_PAT=xxx python scripts/ci_watch.py v0.1.6
"""

import json
import os
import sys
import time
import urllib.request

TOKEN = os.environ.get("TSI_PAT", "")
REF = sys.argv[1] if len(sys.argv) > 1 else "main"
API = f"https://api.github.com/repos/Tsi-K/luyu/actions/runs?branch={REF}&per_page=1"


def fetch() -> dict:
    req = urllib.request.Request(
        API,
        headers={
            "Authorization": f"Bearer {TOKEN}",
            "Accept": "application/vnd.github+json",
            "User-Agent": "luyu-ci-watch",
        },
    )
    with urllib.request.urlopen(req, timeout=20) as resp:
        return json.loads(resp.read().decode("utf-8"))


def main() -> int:
    if not TOKEN.startswith(("ghp_", "github_pat_")):
        print("missing/invalid TSI_PAT", file=sys.stderr)
        return 2
    last = None
    for i in range(1, 41):
        try:
            runs = fetch().get("workflow_runs", [])
        except Exception as exc:  # noqa: BLE001 - 网络失败继续等
            print(f"[{i}] fetch failed: {exc}")
            time.sleep(15)
            continue
        if not runs:
            print(f"[{i}] no runs for {REF}")
            time.sleep(15)
            continue
        run = runs[0]
        status, concl = run.get("status"), run.get("conclusion")
        if (status, concl) != last:
            print(f"[{i}] {run['id']} status={status} conclusion={concl}")
            last = (status, concl)
        if status == "completed":
            print(f"RUN_URL {run['html_url']}")
            print(f"FINAL {concl}")
            return 0 if concl == "success" else 1
        time.sleep(15)
    print("TIMEOUT still running", file=sys.stderr)
    return 3


if __name__ == "__main__":
    raise SystemExit(main())
