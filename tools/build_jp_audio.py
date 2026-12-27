# -*- coding: utf-8 -*-
"""
V4.0 Wave 4A Offline Japanese Dual-Voice Neural Audio Pack Builder.
Voices: ja-JP-NanamiNeural (female) + ja-JP-KeitaNeural (male) alternating naturally.
Reuses all existing 728 MP3 clips without re-downloading!
Expands coverage to ~2,190 unique MP3 clips (<= 22 MB):
  1. All 107 Kana (basic 46 + dakuten 25 + yoon 36)
  2. All 24 Pitch minimal pairs
  3. High-frequency Vocab: N5(500) + N4(400) + N3(350) + N2(280) + N1(240) = 1,770
  4. All 296 roguelike_drills.json sentences (184 cloze + 112 chunks = 100% coverage!)

Outputs:
  assets/audio/jp/*.mp3
  data/audio_manifest.json   (key -> res://assets/audio/jp/xxx.mp3, backward-compatible string map)
  data/audio_voices.json     (key -> "nanami" | "keita")

Run with edge-tts uv Python interpreter:
  <uv-python> tools/build_jp_audio.py
"""

import asyncio
import json
import os
import re
from pathlib import Path

import edge_tts

ROOT = Path(__file__).resolve().parent.parent
DATA_DIR = ROOT / "data"
OUT_DIR = ROOT / "assets" / "audio" / "jp"
MANIFEST_PATH = DATA_DIR / "audio_manifest.json"
VOICES_PATH = DATA_DIR / "audio_voices.json"
OUT_DIR.mkdir(parents=True, exist_ok=True)

VOICE_FEMALE = "ja-JP-NanamiNeural"
VOICE_MALE = "ja-JP-KeitaNeural"
PROXY = "http://127.0.0.1:7897"
CONCURRENCY = 12


def safe_filename(key: str) -> str:
    s = re.sub(r"[^a-zA-Z0-9_\-]", "_", key)
    return s[:64] + ".mp3"


def has_cjk(text: str) -> bool:
    return any("\u4e00" <= ch <= "\u9fff" for ch in text)


def clean_vocab_tts_text(item: dict) -> str:
    r = str(item.get("reading", "")).strip()
    s = str(item.get("surface", "")).strip()
    for delim in [";", "；", "/", "／", "（", "("]:
        if delim in r:
            r = r.split(delim)[0].strip()
        if delim in s:
            s = s.split(delim)[0].strip()
    r = re.sub(r"[～〜~]", "", r).strip()
    s = re.sub(r"[～〜~]", "", s).strip()
    if r and re.fullmatch(r"[\u3040-\u30ffー・\s]+", r):
        return r
    return s


def is_good_vocab_entry(item: dict) -> bool:
    m = str(item.get("meaning_zh", "")).strip()
    s = str(item.get("surface", "")).strip()
    if not s or not m or not has_cjk(m):
        return False
    if any(tok in m for tok in ["／", "：", "指示连体词", "礼貌说法"]):
        return False
    if len(s) > 10:
        return False
    return True


def collect_tasks():
    """Returns (jobs: list[(fname, tts_text, voice_id, voice_tag)], manifest: dict, voices_map: dict)."""
    jobs = []
    seen_files = set()
    manifest = {}
    voices_map = {}

    existing_manifest = {}
    if MANIFEST_PATH.exists():
        try:
            existing_manifest = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))
        except Exception:
            existing_manifest = {}

    existing_voices = {}
    if VOICES_PATH.exists():
        try:
            existing_voices = json.loads(VOICES_PATH.read_text(encoding="utf-8"))
        except Exception:
            existing_voices = {}

    # Preserve existing files and their recorded voices without re-downloading
    def add_job(stem: str, text: str, keys: list[str], preferred_tag: str):
        txt = text.strip()
        if not txt:
            return
        fname = safe_filename(stem)
        res_path = f"res://assets/audio/jp/{fname}"
        fp = OUT_DIR / fname
        actual_tag = preferred_tag
        if fp.exists() and fp.stat().st_size > 400:
            actual_tag = existing_voices.get(keys[0], "nanami") if keys else "nanami"
        if fname not in seen_files:
            seen_files.add(fname)
            voice_id = VOICE_MALE if actual_tag == "keita" else VOICE_FEMALE
            jobs.append((fname, txt, voice_id, actual_tag))
        for k in keys:
            if k:
                manifest[k] = res_path
                voices_map[k] = actual_tag

    # 1. All 107 Kana (basic 46 + dakuten 25 + yoon 36) -> crystal-clear Tokyo female standard
    kana = json.load(open(DATA_DIR / "kana.json", encoding="utf-8"))
    for grp in ["basic", "dakuten", "yoon"]:
        for it in kana.get(grp, []):
            hira = str(it.get("hira", "")).strip()
            rom = str(it.get("romaji", "")).strip()
            if hira and rom:
                add_job(f"k_{grp}_{rom}", hira, [f"kana-{rom}", hira], "nanami")

    # 2. All 24 pitch minimal pairs
    for idx, p in enumerate(kana.get("pitch_pairs", [])):
        pid = str(p.get("id", "")).strip()
        rd = str(p.get("reading", "")).strip()
        w = str(p.get("word", "")).strip()
        if pid and (rd or w):
            tag = "nanami" if idx % 2 == 0 else "keita"
            add_job(f"pitch_{pid}", rd if rd else w, [pid, w], tag)

    # 3. V6.0 Vocab: 100% N5 (718/718) + 100% N4 (668/668) + keep existing N3(350)/N2(280)/N1(240)
    quotas = [("N5", None), ("N4", None), ("N3", 350), ("N2", 280), ("N1", 240)]
    global_vocab_idx = 0
    for lv, limit in quotas:
        arr = json.load(open(DATA_DIR / f"vocab_{lv.lower()}.json", encoding="utf-8"))
        picked = 0
        for it in arr:
            if limit is not None and picked >= limit:
                break
            vid = str(it.get("id", "")).strip()
            if not vid:
                continue
            # Keep N3/N2/N1 selection identical to V4.0 to avoid re-downloading new clips
            if limit is not None and vid not in existing_manifest and not is_good_vocab_entry(it):
                continue
            if limit is not None and not is_good_vocab_entry(it):
                continue
            tts_txt = clean_vocab_tts_text(it)
            if not tts_txt:
                tts_txt = str(it.get("surface", "")).replace("～", "").replace("〜", "").strip()
            if not tts_txt:
                continue
            # Alternate Nanami & Keita (~50/50 for authentic JLPT listening variety)
            tag = "keita" if (global_vocab_idx % 2 == 1) else "nanami"
            add_job(vid, tts_txt, [vid], tag)
            picked += 1
            global_vocab_idx += 1

    # 4. ALL 296 drills from data/roguelike_drills.json (100% full sentence coverage!)
    drills = json.load(open(DATA_DIR / "roguelike_drills.json", encoding="utf-8"))
    sent_idx = 0
    for ck in drills.get("chunks", []):
        cid = str(ck.get("id", "")).strip()
        full_jp = "".join(str(x) for x in ck.get("chunks", [])).strip()
        if cid and full_jp:
            tag = "keita" if (sent_idx % 2 == 1) else "nanami"
            add_job(cid, full_jp, [cid], tag)
            sent_idx += 1
    for cz in drills.get("cloze", []):
        cid = str(cz.get("id", "")).strip()
        full_jp = str(cz.get("prompt", "")).replace("【　　】", str(cz.get("answer", ""))).strip()
        if cid and full_jp and "【" not in full_jp:
            tag = "keita" if (sent_idx % 2 == 1) else "nanami"
            add_job(cid, full_jp, [cid], tag)
            sent_idx += 1

    return jobs, manifest, voices_map


async def synth_one(sem: asyncio.Semaphore, fname: str, text: str, voice_id: str, voice_tag: str, stats: dict):
    out_path = OUT_DIR / fname
    if out_path.exists() and out_path.stat().st_size > 800:
        stats["skipped"] += 1
        return
    async with sem:
        last_err = None
        for attempt in range(4):
            try:
                comm = edge_tts.Communicate(text=text, voice=voice_id, proxy=PROXY)
                await comm.save(str(out_path))
                if out_path.exists() and out_path.stat().st_size > 400:
                    stats["ok"] += 1
                    stats["by_voice"][voice_tag] = stats["by_voice"].get(voice_tag, 0) + 1
                    done = stats["ok"] + stats["skipped"]
                    if done % 100 == 0 or done == stats["total"]:
                        print(
                            f"[PROGRESS] {done}/{stats['total']} "
                            f"(new={stats['ok']}, skip={stats['skipped']}, err={stats['err']})",
                            flush=True,
                        )
                    return
            except Exception as exc:
                last_err = exc
                await asyncio.sleep(0.75 * (attempt + 1))
        if out_path.exists() and out_path.stat().st_size <= 400:
            out_path.unlink(missing_ok=True)
        stats["err"] += 1
        stats["failed"].append((fname, text, voice_id, str(last_err)))
        print(f"[ERR] {fname} ({text} / {voice_id}): {last_err}", flush=True)


async def main():
    os.environ["HTTP_PROXY"] = PROXY
    os.environ["HTTPS_PROXY"] = PROXY
    jobs, manifest, voices_map = collect_tasks()
    stats = {
        "total": len(jobs),
        "ok": 0,
        "skipped": 0,
        "err": 0,
        "by_voice": {"nanami": 0, "keita": 0},
        "failed": [],
    }
    print(
        f"=== Building V4.0 Dual-Voice JP Pack: {len(jobs)} clips "
        f"(Nanami + Keita, concurrency={CONCURRENCY}) ===",
        flush=True,
    )
    sem = asyncio.Semaphore(CONCURRENCY)
    await asyncio.gather(*(synth_one(sem, fn, txt, vid, vtag, stats) for fn, txt, vid, vtag in jobs))

    valid_manifest = {}
    valid_voices = {}
    total_bytes = 0
    counted_files = set()
    final_voice_counts = {"nanami": 0, "keita": 0}
    file_voice = {}

    for k, rp in manifest.items():
        fname = rp.split("/")[-1]
        fp = OUT_DIR / fname
        if fp.exists() and fp.stat().st_size > 400:
            valid_manifest[k] = rp
            vt = voices_map.get(k, "nanami")
            valid_voices[k] = vt
            if fname not in counted_files:
                counted_files.add(fname)
                total_bytes += fp.stat().st_size
                file_voice[fname] = vt
                final_voice_counts[vt] = final_voice_counts.get(vt, 0) + 1

    MANIFEST_PATH.write_text(json.dumps(valid_manifest, ensure_ascii=False, indent=2), encoding="utf-8")
    VOICES_PATH.write_text(json.dumps(valid_voices, ensure_ascii=False, indent=2), encoding="utf-8")

    mb = total_bytes / (1024.0 * 1024.0)
    print(
        f"[DONE] clips={len(counted_files)}, manifest_keys={len(valid_manifest)}, "
        f"voices(nanami={final_voice_counts['nanami']}, keita={final_voice_counts['keita']}), "
        f"total_size={mb:.2f} MB, new={stats['ok']}, skip={stats['skipped']}, err={stats['err']}",
        flush=True,
    )
    if stats["err"] > 0:
        print(f"[WARN] Failed clips (first 10): {stats['failed'][:10]}", flush=True)
    if len(counted_files) < 2000:
        raise SystemExit(1)


if __name__ == "__main__":
    asyncio.run(main())
