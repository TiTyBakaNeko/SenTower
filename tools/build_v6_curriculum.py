# -*- coding: utf-8 -*-
"""
V6.0 Curriculum Builder: 0 -> N1 Four-Tier Stepped Curriculum Generator.
Outputs: data/curriculum.json
Structure:
  6 tiers (kana, n5, n4, n3, n2, n1)
    -> 57 chapters (volumes, 5-6 units each)
      -> 328 units (lessons)

Strict integrity assertions:
  - Union of all JLPT unit vocab_ids == exact 7,972 entries (0 missing, 0 duplicates)
  - Union of all JLPT unit grammar_ids == exact 511 entries (0 missing, 0 duplicates)
"""

import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA_DIR = ROOT / "data"
OUT_PATH = DATA_DIR / "curriculum.json"

CHAPTER_NAMES = {
    "kana": ["清音至音调入门"],
    "n5": [
        "初遇与基础",
        "日常与动作",
        "时间与形容",
        "校园与出行",
        "生活与交流",
        "初心综合收官",
    ],
    "n4": [
        "进阶表达与状态",
        "动词变形与意向",
        "社会与职场入门",
        "心理与因果接续",
        "进阶综合试炼",
    ],
    "n3": [
        "语境衔接篇",
        "日常深化篇",
        "情感与态度篇",
        "校园与社会篇",
        "生活实务篇",
        "观点与推论篇",
        "行动与变化篇",
        "条件与让步篇",
        "职场沟通篇",
        "文化与习惯篇",
        "信息与媒体篇",
        "抽象表达篇",
        "复合动词篇",
        "书面入门篇",
        "桥梁综合收官",
    ],
    "n2": [
        "报刊核心篇",
        "商务交涉篇",
        "逻辑推演篇",
        "社会议题篇",
        "心理描写篇",
        "评价与立场篇",
        "制度与规则篇",
        "趋势与因果篇",
        "学术与评论篇",
        "惯用与副词篇",
        "高阶书面篇",
        "实战综合收官",
    ],
    "n1": [
        "雅言初窥篇",
        "思辨与论证篇",
        "政经与法理篇",
        "文学与修辞篇",
        "古语残留篇",
        "极限书面篇",
        "心理微差篇",
        "抽象概念篇",
        "社会剖析篇",
        "学术专精篇",
        "外交与时评篇",
        "历史与文化篇",
        "自然与科学篇",
        "组织与管理篇",
        "高阶副词篇",
        "疑难汉字篇",
        "巅峰综合篇",
        "紫宸终极试炼",
    ],
}

LESSON_THEME_POOL = {
    "n5": [
        "核心初识", "寒暄与代词", "数字与方位", "日常名词", "阶段小考",
        "基本动作", "饮食与采购", "移动与出行", "物品与场所", "阶段小考",
        "时间与星期", "常用形容", "天气与季节", "感受与程度", "阶段小考",
        "学校与学习", "家庭与称谓", "兴趣与活动", "身体与状态", "阶段小考",
        "接续与助词", "请求与许可", "经历与计划", "生活习惯", "阶段小考",
        "副词与高频", "常用搭配", "易混词辨析", "综合巩固", "卷末大试炼",
    ],
    "n4": [
        "日常深化", "状态与准备", "尝试与持续", "基础副词", "动作进阶", "阶段小考",
        "可能与能力", "意愿与计划", "命令与禁止", "给予与接受", "敬语初识", "阶段小考",
        "职场与电话", "学校与社团", "旅行与交通", "健康与医疗", "家务与生活", "阶段小考",
        "因果与转折", "假设与条件", "变化与趋势", "传闻与推测", "阶段小考",
        "复合表达", "易混辨析", "书面入门", "高频巩固", "卷末大试炼",
    ],
}


def load_json(name: str):
    return json.loads((DATA_DIR / name).read_text(encoding="utf-8"))


def split_evenly(items: list, n_buckets: int) -> list[list]:
    total = len(items)
    base, rem = divmod(total, n_buckets)
    buckets = []
    idx = 0
    for i in range(n_buckets):
        size = base + (1 if i < rem else 0)
        buckets.append(items[idx : idx + size])
        idx += size
    return buckets


def sort_vocab_for_learning(items: list[dict], manifest: dict) -> list[dict]:
    """Order vocabulary by a 0->N1 knowledge ladder before balancing units."""
    def sort_key(it: dict):
        s = str(it.get("surface", "")).strip()
        m = str(it.get("meaning_zh", it.get("meaning", ""))).strip()
        vid = str(it.get("id", ""))
        is_affix = 1 if (s.startswith("～") or s.startswith("〜") or s.endswith("～") or s.endswith("〜")) else 0
        has_voice = 0 if vid in manifest else 1
        has_noise = 1 if any(tok in m for tok in ["／", "：", "；"]) else 0
        meaning_rank = 0
        if any(tok in m for tok in ["抽象", "制度", "政策", "学术", "哲学", "法律", "经济"]):
            meaning_rank = 3
        elif any(tok in m for tok in ["场所", "交通", "学校", "工作", "身体", "天气"]):
            meaning_rank = 1
        elif any(tok in m for tok in ["的", "地", "得", "什么", "哪里", "多少"]):
            meaning_rank = 0
        # Prefer short high-frequency words, then concrete scenes, then abstract compounds.
        len_bucket = min(len(s), 6)
        return (meaning_rank, is_affix, has_noise, has_voice, len_bucket, vid)

    return sorted(items, key=sort_key)


def sort_grammar_for_learning(items: list[dict]) -> list[dict]:
    """Place grammar on prerequisite steps from particles and existence to N1 nuance."""
    def rank(it: dict) -> tuple:
        text = " ".join(str(it.get(k, "")) for k in ("pattern", "meaning", "connection")).lower()
        if any(tok in text for tok in ["です", "ます", "は", "が", "を", "に", "で", "存在", "判断"]):
            return (0, str(it.get("id", "")))
        if any(tok in text for tok in ["て形", "ない形", "た形", "变形", "意向", "形容"]):
            return (1, str(it.get("id", "")))
        if any(tok in text for tok in ["条件", "ば", "なら", "たら", "と", "接续", "因果"]):
            return (2, str(it.get("id", "")))
        if any(tok in text for tok in ["可能", "被动", "使役", "授受", "敬语"]):
            return (3, str(it.get("id", "")))
        if any(tok in text for tok in ["書面", "书面", "尊敬", "谦逊", "正式"]):
            return (4, str(it.get("id", "")))
        return (5, str(it.get("id", "")))
    return sorted(items, key=rank)


def pick_lesson_title(tier_id: str, unit_idx_1: int, is_milestone: bool, grammar_items: list[dict]) -> str:
    prefix = f"第 {unit_idx_1:02d} 课"
    if tier_id in LESSON_THEME_POOL and unit_idx_1 - 1 < len(LESSON_THEME_POOL[tier_id]):
        return f"{prefix} · {LESSON_THEME_POOL[tier_id][unit_idx_1 - 1]}"
    if is_milestone:
        return f"{prefix} · 阶段小考"
    if grammar_items:
        pat = str(grammar_items[0].get("pattern", "")).strip()
        pat_clean = re.sub(r"[～〜・（）\(\)\s]+", "", pat)[:6]
        if pat_clean:
            return f"{prefix} · 「{pat_clean}」"
    return f"{prefix} · 核心词海"


def build_kana_tier(kana: dict, drills: dict) -> dict:
    basic = kana.get("basic", [])
    dakuten = kana.get("dakuten", [])
    yoon = kana.get("yoon", [])
    pitch_pairs = kana.get("pitch_pairs", [])

    # Split basic 46: あ~な (25) and は~ん (21)
    basic_part1 = [f"kana-{x['romaji']}" for x in basic[:25]]
    basic_part2 = [f"kana-{x['romaji']}" for x in basic[25:]]
    dakuten_ids = [f"kana-{x['romaji']}" for x in dakuten]
    yoon_ids = [f"kana-{x['romaji']}" for x in yoon]
    pitch_ids = [str(x["id"]) for x in pitch_pairs]

    # Collect KANA cloze/chunk ids for extra drill flavor
    kana_cloze_ids = [str(c["id"]) for c in drills.get("cloze", []) if str(c.get("level", "")).upper() == "KANA"]
    kana_chunk_ids = [str(c["id"]) for c in drills.get("chunks", []) if str(c.get("level", "")).upper() == "KANA"]

    units = [
        {
            "id": "kana-u01",
            "tier": "kana",
            "chapter_idx": 0,
            "order": 1,
            "title": "第 01 课 · 清音 あ～な行",
            "short_title": "清音 あ～な行",
            "vocab_ids": basic_part1,
            "grammar_ids": [],
            "drill_ids": kana_cloze_ids[:4],
            "is_milestone": False,
        },
        {
            "id": "kana-u02",
            "tier": "kana",
            "chapter_idx": 0,
            "order": 2,
            "title": "第 02 课 · 清音 は～わ行与拨音",
            "short_title": "清音 は～わ行",
            "vocab_ids": basic_part2,
            "grammar_ids": [],
            "drill_ids": kana_cloze_ids[4:8],
            "is_milestone": False,
        },
        {
            "id": "kana-u03",
            "tier": "kana",
            "chapter_idx": 0,
            "order": 3,
            "title": "第 03 课 · 浊音与半浊音",
            "short_title": "浊音与半浊音",
            "vocab_ids": dakuten_ids,
            "grammar_ids": [],
            "drill_ids": kana_cloze_ids[8:12],
            "is_milestone": False,
        },
        {
            "id": "kana-u04",
            "tier": "kana",
            "chapter_idx": 0,
            "order": 4,
            "title": "第 04 课 · 拗音组合",
            "short_title": "拗音组合",
            "vocab_ids": yoon_ids,
            "grammar_ids": [],
            "drill_ids": kana_chunk_ids[:4],
            "is_milestone": False,
        },
        {
            "id": "kana-u05",
            "tier": "kana",
            "chapter_idx": 0,
            "order": 5,
            "title": "第 05 课 · 促音 · 长音 · 拨音拍感",
            "short_title": "促音长音拨音",
            "vocab_ids": basic_part1[:6] + basic_part2[-6:] + dakuten_ids[:4],
            "grammar_ids": [],
            "drill_ids": kana_chunk_ids[4:8],
            "is_milestone": False,
        },
        {
            "id": "kana-u06",
            "tier": "kana",
            "chapter_idx": 0,
            "order": 6,
            "title": "第 06 课 · 高低音调核与综合试炼",
            "short_title": "音调综合试炼",
            "vocab_ids": pitch_ids,
            "grammar_ids": [],
            "drill_ids": kana_chunk_ids[8:12],
            "is_milestone": True,
        },
    ]

    return {
        "id": "kana",
        "title": "假名入门域",
        "short_label": "假名",
        "tower_id": "tower_kana",
        "color": "#2B7DC4",
        "exam_unlock_ratio": 0.70,
        "vocab_total": len(basic) + len(dakuten) + len(yoon) + len(pitch_pairs),
        "grammar_total": 0,
        "chapter_count": 1,
        "unit_count": len(units),
        "chapters": [
            {
                "id": "kana-ch01",
                "index": 0,
                "title": "卷一：清音至音调入门",
                "short_title": "卷一：清音至音调入门",
                "units": units,
            }
        ],
    }


def build_jlpt_tier(
    tier_id: str,
    title: str,
    short_label: str,
    tower_id: str,
    color: str,
    chapter_sizes: list[int],
    vocab_items: list[dict],
    grammar_items: list[dict],
    manifest: dict,
    drills: dict,
    keigo: list[dict],
    kanji_syn: list[dict],
    sentences: list[dict],
) -> dict:
    lv = tier_id.upper()
    total_units = sum(chapter_sizes)
    sorted_vocab = sort_vocab_for_learning(vocab_items, manifest)

    vocab_buckets = split_evenly(sorted_vocab, total_units)
    grammar_buckets = split_evenly(sort_grammar_for_learning(grammar_items), total_units)

    # Extra contextual drill references for metadata richness
    lv_cloze = [str(c["id"]) for c in drills.get("cloze", []) if str(c.get("level", "")).upper() == lv]
    lv_chunk = [str(c["id"]) for c in drills.get("chunks", []) if str(c.get("level", "")).upper() == lv]
    lv_keigo = [str(k["id"]) for k in keigo if str(k.get("level", "")).upper() == lv]
    lv_kanji = [str(k["id"]) for k in kanji_syn if str(k.get("level", "")).upper() == lv]
    lv_sent = [str(s["id"]) for s in sentences if str(s.get("level", "")).upper() == lv]
    extra_pool = lv_cloze + lv_chunk + lv_keigo + lv_kanji + lv_sent

    ch_names = CHAPTER_NAMES[tier_id]
    assert len(ch_names) == len(chapter_sizes), f"Chapter name count mismatch for {tier_id}"

    chapters = []
    unit_cursor = 0
    for ch_idx, ch_size in enumerate(chapter_sizes):
        units = []
        for local_i in range(ch_size):
            order_1 = unit_cursor + 1
            is_milestone = (local_i == ch_size - 1)
            vb = vocab_buckets[unit_cursor]
            gb = grammar_buckets[unit_cursor]
            unit_id = f"{tier_id}-u{order_1:02d}" if total_units < 100 else f"{tier_id}-u{order_1:03d}"
            lesson_title = pick_lesson_title(tier_id, order_1, is_milestone, gb)
            short_title = lesson_title.split(" · ", 1)[-1]
            drill_ids = []
            if extra_pool:
                start_e = (unit_cursor * 2) % len(extra_pool)
                drill_ids = [extra_pool[(start_e + k) % len(extra_pool)] for k in range(min(2, len(extra_pool)))]
            units.append({
                "id": unit_id,
                "tier": tier_id,
                "chapter_idx": ch_idx,
                "order": order_1,
                "title": lesson_title,
                "short_title": short_title,
                "vocab_ids": [str(x["id"]) for x in vb],
                "grammar_ids": [str(x["id"]) for x in gb],
                "drill_ids": drill_ids,
                "is_milestone": is_milestone,
            })
            unit_cursor += 1
        vol_num_zh = _to_cn_num(ch_idx + 1)
        chapters.append({
            "id": f"{tier_id}-ch{ch_idx + 1:02d}",
            "index": ch_idx,
            "title": f"卷{vol_num_zh}：{ch_names[ch_idx]}",
            "short_title": f"卷{vol_num_zh}：{ch_names[ch_idx]}",
            "units": units,
        })

    return {
        "id": tier_id,
        "title": title,
        "short_label": short_label,
        "tower_id": tower_id,
        "color": color,
        "exam_unlock_ratio": 0.70,
        "vocab_total": len(vocab_items),
        "grammar_total": len(grammar_items),
        "chapter_count": len(chapters),
        "unit_count": total_units,
        "chapters": chapters,
    }


def _to_cn_num(n: int) -> str:
    digits = "零一二三四五六七八九"
    if n <= 9:
        return digits[n]
    if n == 10:
        return "十"
    if n < 20:
        return "十" + digits[n - 10]
    tens, ones = divmod(n, 10)
    return digits[tens] + "十" + ("" if ones == 0 else digits[ones])


def main() -> None:
    kana = load_json("kana.json")
    drills = load_json("roguelike_drills.json")
    verbs = load_json("verbs_core.json")
    keigo = load_json("keigo_drills.json")
    kanji_syn = load_json("kanji_synonym.json")
    sentences = load_json("sentences.json")
    manifest = load_json("audio_manifest.json")

    specs = [
        ("n5", "N5 初心域", "N5", "tower_n5", "#2E8B57", [5] * 6),                 # 6 ch, 30 units
        ("n4", "N4 进阶域", "N4", "tower_n4", "#2A8F85", [6, 6, 6, 5, 5]),         # 5 ch, 28 units
        ("n3", "N3 桥梁域", "N3", "tower_n3", "#D9901E", [6] * 11 + [5] * 4),      # 15 ch, 86 units
        ("n2", "N2 实战域", "N2", "tower_n2", "#7A49B8", [6] * 10 + [5] * 2),      # 12 ch, 70 units
        ("n1", "N1 终极深渊", "N1", "tower_n1", "#C93B37", [6] * 18),              # 18 ch, 108 units
    ]

    tiers = [build_kana_tier(kana, drills)]
    all_expected_vocab = set()
    all_expected_grammar = set()
    all_assigned_vocab = []
    all_assigned_grammar = []

    for tier_id, title, short_lb, tower_id, color, ch_sizes in specs:
        v_list = load_json(f"vocab_{tier_id}.json")
        g_list = load_json(f"grammar_{tier_id}.json")
        all_expected_vocab.update(str(x["id"]) for x in v_list)
        all_expected_grammar.update(str(x["id"]) for x in g_list)

        tier = build_jlpt_tier(
            tier_id, title, short_lb, tower_id, color, ch_sizes,
            v_list, g_list, manifest, drills, keigo, kanji_syn, sentences,
        )
        tiers.append(tier)
        for ch in tier["chapters"]:
            for u in ch["units"]:
                all_assigned_vocab.extend(u["vocab_ids"])
                all_assigned_grammar.extend(u["grammar_ids"])

    # Strict integrity assertions
    total_chapters = sum(t["chapter_count"] for t in tiers)
    total_units = sum(t["unit_count"] for t in tiers)

    assert len(all_expected_vocab) == 7972, f"Expected 7972 vocab, got {len(all_expected_vocab)}"
    assert len(all_assigned_vocab) == 7972, f"Assigned vocab count {len(all_assigned_vocab)} != 7972 (duplicates detected)"
    assert set(all_assigned_vocab) == all_expected_vocab, "Assigned vocab set mismatch (missing or extra IDs)"

    assert len(all_expected_grammar) == 511, f"Expected 511 grammar, got {len(all_expected_grammar)}"
    assert len(all_assigned_grammar) == 511, f"Assigned grammar count {len(all_assigned_grammar)} != 511 (duplicates detected)"
    assert set(all_assigned_grammar) == all_expected_grammar, "Assigned grammar set mismatch (missing or extra IDs)"

    assert total_chapters == 57, f"Expected 57 chapters, got {total_chapters}"
    assert total_units == 328, f"Expected 328 units, got {total_units}"

    # Verify grammar distribution & zero-empty JLPT units
    for t in tiers[1:]:
        for ch in t["chapters"]:
            for u in ch["units"]:
                assert len(u["vocab_ids"]) >= 20, f"Unit {u['id']} too small: {len(u['vocab_ids'])}"

    doc = {
        "version": "7.0",
        "meta": {
            "tiers": len(tiers),
            "chapters": total_chapters,
            "units": total_units,
            "jlpt_vocab_total": len(all_expected_vocab),
            "jlpt_grammar_total": len(all_expected_grammar),
            "verbs_core_total": len(verbs),
            "drills_cloze_total": len(drills.get("cloze", [])),
            "drills_chunks_total": len(drills.get("chunks", [])),
            "keigo_total": len(keigo),
            "kanji_synonym_total": len(kanji_syn),
            "sentences_total": len(sentences),
        },
        "tiers": tiers,
    }

    OUT_PATH.write_text(json.dumps(doc, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"[OK] Wrote {OUT_PATH}")
    print(f"     Tiers={len(tiers)}, Chapters={total_chapters}, Units={total_units}")
    print(f"     Vocab union={len(set(all_assigned_vocab))}/{len(all_expected_vocab)} (0 missing, 0 dup)")
    print(f"     Grammar union={len(set(all_assigned_grammar))}/{len(all_expected_grammar)} (0 missing, 0 dup)")
    for t in tiers:
        print(f"     - {t['id']:4s}: {t['chapter_count']:2d} ch / {t['unit_count']:3d} units / vocab={t['vocab_total']:4d} / grammar={t['grammar_total']:3d}")


if __name__ == "__main__":
    main()
