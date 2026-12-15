# 内容源（唯一编辑入口）

`luyu_content.xlsx` 是内容的**唯一人工编辑入口**。改完运行构建脚本，JSON 会重新生成，
应用随之更新。`raw.json` 是迁移脚本的中间产物，用来追溯原文，不要手改。

## 谁能改哪一列

| 角色 | 可以改 | 不能改 |
| --- | --- | --- |
| 教研 / 你 | `zh`（中文原文）、`level`（难度）、`sample_answer`、`must_include` | `*_id`、`source_ref` |
| 马来语母语者 | 只改 `ms` 列 | 其它任何列 |
| 英文润色 | 只改 `en` 列 | 其它任何列 |
| 我 | 结构、拼音、校验规则、脚本 | 内容事实（价格、史实） |

`id` 由构建脚本按「分组 + 两位序号」生成，Excel 里那一列是只读的。改文案不会断链，
改分组才会 —— 这是为了让人改内容时不会把引用改坏。

## 工作簿结构

| 工作表 | 粒度 | 关键列 |
| --- | --- | --- |
| `00_说明` | — | 填写规则、字段说明 |
| `01_常用表达` | 一行一句 | `group_id, group_title, order, zh, pinyin, en, ms, level, source_ref` |
| `02_导览讲解` | 一行一个跟读句 | `script_id, title, kind, city, order, zh, ...` |
| `03_情景对话` | 一行一句（问或答） | `scene_id, exchange_id, role(prompt/answer), order, zh, ...` |
| `04_口语练习` | 一行一题 | `task_id, type, order, prompt_zh, sample_answer, must_include, target_sec, level` |
| `05_游客画像` | 一行一画像 | `profile_id, narrative, days, pax, start_city, interests, diet, budget` |
| `06_词表` | 一行一词 | `vocab_id, zh, pinyin, pos, en, ms, example_zh, ref_id` |

## 两条命令

```bash
# 1. 从 docx 重新迁移（只在原文大改时用；会覆盖 xlsx，注意先备份）
python tools/migrate_docx.py

# 2. 校验 + 生成 JSON（日常只跑这一条）
python tools/content_build.py
```

构建失败时退出码为 1，并且**不会写出半成品 JSON**。报错形如
`03_情景对话 第 12 行 E 列：中文原文为空`，直接去那一格改即可。

当前机上的 Python：

```bash
PY="/c/Users/Admin/.dsh/dsh-runtimes/dsh-primary-runtime/dependencies/python/python.exe"
PYTHONIOENCODING=utf-8 "$PY" tools/content_build.py
```

## 对照译文（机翻回填）

xlsx 的 `en` / `ms` 列仍可直接填。留空时构建脚本会按中文查
`translations_en.json`（英文）与 `translations_ms.json`（马来文）回填；
目前两表均已覆盖全部条目，均为机翻/初稿，待人工校对后可直接改 xlsx 对应列覆盖。

## 已知待补（构建报告里会持续提示）

1. `04_口语练习` 的 `sample_answer` 未写，`draft=true`，学生端不显示答案。
2. 价格数字（门票 35、榴莲 13/5）只把单位换成马币，数值仍待教研核实。
3. 英文 / 马来文对照为机翻，待校对。
