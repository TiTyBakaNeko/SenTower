extends Node

## Autoload V7: Persistent Save Manager with atomic writes, throttled flushes and
## explicit schema migration.  The public API remains compatible with v1-v6 callers.
## Manages meta shards, 6 permanent talents, personal wordbook, nemesis history, tower best runs & legacy RPG stats.

const SAVE_PATH: String = "user://save.json"
const SAVE_TMP_PATH: String = "user://save.json.tmp"
const SAVE_BACKUP_PATH: String = "user://save.json.bak"
const SAVE_CORRUPT_PATH: String = "user://save.json.corrupt"
const CURRENT_SCHEMA_VERSION: int = 5
const FLUSH_INTERVAL_SEC: float = 15.0
const TIER_ORDER: Array[String] = ["kana", "n5", "n4", "n3", "n2", "n1"]

var data: Dictionary = {}
var current_stage: Dictionary = {}
var current_battle_mode: String = "roguelike" # roguelike | campaign | bounty | tower
var current_tower_floor: int = 1
var current_chapter_idx: int = 0
var active_nav_tab: String = "campaign"
var recovered_from_backup: bool = false
var save_recovery_message: String = ""
var _dirty: bool = false
var _dirty_elapsed: float = 0.0


func _ready() -> void:
	set_process(false)
	if OS.has_feature("mobile"):
		# 稳锁 60fps，避免 120Hz/144Hz 屏无意义双倍耗电与发热降频
		Engine.max_fps = 60
	load_save()
	_ensure_starter_content()
	set_process(_dirty)


func _process(delta: float) -> void:
	if not _dirty:
		set_process(false)
		return
	_dirty_elapsed += delta
	if _dirty_elapsed >= FLUSH_INTERVAL_SEC:
		flush_save()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_CLOSE_REQUEST:
		flush_save()


func _today_key() -> String:
	var dt: Dictionary = Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [int(dt.get("year", 2026)), int(dt.get("month", 1)), int(dt.get("day", 1))]


func default_save() -> Dictionary:
	return {
		"version": 5,
		"schema_version": CURRENT_SCHEMA_VERSION,
		"coins": 50,
		"xp": 0,
		"hero_lv": 1,
		"streak": 1,
		"show_furigana": true,
		"voice_enabled": true,
		"bgm_enabled": true,
		"sfx_enabled": true,
		"show_fps": false,
		"listening_questions": true,
		"pace_mode": "normal",
		"furi_mode": "auto",
		"bgm_volume_db": -10.0,
		"placement_level": "KANA",
		"unlocked_chapter": 0,
		"highest_boss_ch": -1,
		"cleared_stages": {},
		"briefed_stages": {},
		"mistake_counts": {},
		"error_tags": {},
		"fsrs_cards": {},
		"lesson_steps": {},
		"learning_days": {},
		"daily_goals": {"new": 15, "review": 30},
		"item_mistakes": {},
		"nemesis_lapses_baseline": {},
		"nemesis_reward_date": "",
		"nemesis_reward_claims_today": 0,
		"total_correct": 0,
		"total_wrong": 0,
		"tower_best_floor": 1,
		"player_name": "旅人",
		"daily_date": _today_key(),
		"daily_metrics": {"flawless_clears": 0, "correct_today": 0, "max_combo_today": 0},
		"daily_claimed": {},
		# V3 Roguelike meta-progression fields
		"shards": 0,
		"talents": {
			"vitality": 0,
			"hourglass": 0,
			"sharpness": 0,
			"reroll_luck": 0,
			"start_shield": 0,
			"shard_boost": 0,
		},
		"wordbook_ids": [],
		"nemesis_history": [],
		"best_runs": {},
		"total_flashes": 0,
		"max_flash_combo": 0,
		"collected_relics": [],
		"total_runs": 0,
		"total_clears": 0,
		# V4.0 Wave 4B fields
		"selected_class_id": "flash",
		"endless_best_floor": 0,
		"endless_max_hit": 0,
		"endless_max_combo": 0,
		"shard_temper_lv": 0,
		"daily_cleared_dates": {},
		"daily_reward_claimed_dates": {},
		"daily_best_scores": {},
		"daily_attempts": {},
		"daily_seals": 0,
		"tutorial_seen": false,
		# V6.0 Four-Tier Curriculum Progression (Schema v5)
		"current_tier": "n5",
		"current_unit_id": "n5-u01",
		"unit_progress": {},
		"tier_promoted": {
			"kana": false,
			"n5": false,
			"n4": false,
			"n3": false,
			"n2": false,
			"n1": false,
		},
		"tier_skipped": {
			"kana": false,
			"n5": false,
			"n4": false,
			"n3": false,
			"n2": false,
			"n1": false,
		},
		"equipped": {
			"weapon": "starter_wp",
			"armor": "starter_ar",
			"charm": "starter_ch",
		},
		"inventory": [
			{"uid": "starter_wp", "id": "wp_wood", "slot": "weapon", "name": "樱木言灵刀", "rarity": "common", "atk": 12, "hp": 0, "crit": 0.05, "break_mult": 0.10, "affix": "morph_dmg", "affix_val": 0.10, "affix_name": "音便初悟", "plus": 0, "desc": "活用连招伤害 +10%"},
			{"uid": "starter_ar", "id": "ar_linen", "slot": "armor", "name": "青绀旅装羽织", "rarity": "common", "atk": 0, "hp": 45, "crit": 0.0, "break_mult": 0.0, "affix": "grammar_shield", "affix_val": 0.15, "affix_name": "初学护衣", "plus": 0, "desc": "语境/语法答错减伤 15%"},
			{"uid": "starter_ch", "id": "ch_bell", "slot": "charm", "name": "清音纸铃护符", "rarity": "common", "atk": 5, "hp": 20, "crit": 0.03, "break_mult": 0.15, "affix": "pitch_fever", "affix_val": 0.10, "affix_name": "听风耳坠", "plus": 0, "desc": "盲听音调额外 +10% FEVER"},
		],
	}


func _ensure_v3_fields(dict: Dictionary) -> Dictionary:
	var def: Dictionary = default_save()
	for k in def.keys():
		if not dict.has(k):
			dict[k] = def[k]
	var t_def: Dictionary = def["talents"]
	var t_cur = dict.get("talents", {})
	if not (t_cur is Dictionary):
		t_cur = {}
	for tk in t_def.keys():
		if not t_cur.has(tk):
			t_cur[tk] = 0
	dict["talents"] = t_cur
	if not (dict.get("wordbook_ids") is Array):
		dict["wordbook_ids"] = []
	if not (dict.get("nemesis_history") is Array):
		dict["nemesis_history"] = []
	if not (dict.get("best_runs") is Dictionary):
		dict["best_runs"] = {}
	if not (dict.get("collected_relics") is Array):
		dict["collected_relics"] = []
	if not ClassCatalog.get_class_def(str(dict.get("selected_class_id", "flash"))).has("id"):
		dict["selected_class_id"] = "flash"
	var scid: String = str(dict.get("selected_class_id", "flash"))
	if not (scid in ["flash", "frost", "revenge", "sakura"]):
		dict["selected_class_id"] = "flash"
	if not (dict.get("daily_cleared_dates") is Dictionary):
		dict["daily_cleared_dates"] = {}
	for daily_key in ["daily_reward_claimed_dates", "daily_best_scores", "daily_attempts"]:
		if not (dict.get(daily_key) is Dictionary):
			dict[daily_key] = {}
	dict["endless_best_floor"] = maxi(0, int(dict.get("endless_best_floor", 0)))
	dict["endless_max_hit"] = maxi(0, int(dict.get("endless_max_hit", 0)))
	dict["endless_max_combo"] = maxi(0, int(dict.get("endless_max_combo", 0)))
	dict["shard_temper_lv"] = maxi(0, int(dict.get("shard_temper_lv", 0)))
	dict["daily_seals"] = maxi(0, int(dict.get("daily_seals", 0)))
	if not (str(dict.get("pace_mode", "normal")) in ["steady", "normal", "turbo"]):
		dict["pace_mode"] = "normal"
	if not (str(dict.get("furi_mode", "auto")) in ["auto", "always", "never"]):
		dict["furi_mode"] = "auto"
	if not dict.has("sfx_enabled"):
		dict["sfx_enabled"] = true
	if not dict.has("listening_questions"):
		dict["listening_questions"] = true
	if not dict.has("show_fps"):
		dict["show_fps"] = false
	if not dict.has("tutorial_seen"):
		dict["tutorial_seen"] = false
	# V6.0 Schema v5 Curriculum fields (100% backward-compatible with v2/v3/v4)
	var ct: String = str(dict.get("current_tier", "n5")).to_lower()
	if not (ct in TIER_ORDER):
		ct = "n5"
	dict["current_tier"] = ct
	if not (dict.get("current_unit_id") is String) or str(dict.get("current_unit_id", "")) == "":
		dict["current_unit_id"] = "kana-u01" if ct == "kana" else "n5-u01"
	if not (dict.get("unit_progress") is Dictionary):
		dict["unit_progress"] = {}
	for dict_key in ["tier_promoted", "tier_skipped"]:
		var d_cur = dict.get(dict_key, {})
		if not (d_cur is Dictionary):
			d_cur = {}
		for tk in TIER_ORDER:
			if not d_cur.has(tk):
				d_cur[tk] = false
		dict[dict_key] = d_cur
	dict["version"] = CURRENT_SCHEMA_VERSION
	dict["schema_version"] = CURRENT_SCHEMA_VERSION
	_validate_save_ranges(dict)
	return dict


func _validate_save_ranges(dict: Dictionary) -> void:
	# Corrupt or hand-edited values are clamped before they can reach gameplay.
	dict["coins"] = clampi(int(dict.get("coins", 0)), 0, 2147483647)
	dict["xp"] = clampi(int(dict.get("xp", 0)), 0, 2147483647)
	dict["hero_lv"] = clampi(int(dict.get("hero_lv", 1)), 1, 999)
	dict["shards"] = clampi(int(dict.get("shards", 0)), 0, 2147483647)
	dict["total_correct"] = maxi(0, int(dict.get("total_correct", 0)))
	dict["total_wrong"] = maxi(0, int(dict.get("total_wrong", 0)))
	for key in ["daily_cleared_dates", "daily_reward_claimed_dates", "daily_best_scores", "daily_attempts", "unit_progress", "fsrs_cards", "learning_days", "lesson_steps", "daily_goals", "item_mistakes", "nemesis_lapses_baseline"]:
		if not (dict.get(key) is Dictionary):
			dict[key] = {}
	var dg: Dictionary = dict.get("daily_goals", {})
	dg["new"] = clampi(int(dg.get("new", 15)), 5, 100)
	dg["review"] = clampi(int(dg.get("review", 30)), 5, 200)
	dict["daily_goals"] = dg
	var im: Dictionary = dict.get("item_mistakes", {})
	for mk in im.keys().duplicate():
		var mv: int = int(im[mk]) if (typeof(im[mk]) in [TYPE_INT, TYPE_FLOAT]) else 0
		if mv <= 0:
			im.erase(mk)
		else:
			im[mk] = mv
	dict["item_mistakes"] = im
	var nlb: Dictionary = dict.get("nemesis_lapses_baseline", {})
	for bk in nlb.keys().duplicate():
		var bv: int = int(nlb[bk]) if (typeof(nlb[bk]) in [TYPE_INT, TYPE_FLOAT]) else 0
		if bv <= 0:
			nlb.erase(bk)
		else:
			nlb[bk] = bv
	dict["nemesis_lapses_baseline"] = nlb
	if not (dict.get("nemesis_reward_date") is String):
		dict["nemesis_reward_date"] = ""
	dict["nemesis_reward_claims_today"] = maxi(0, int(dict.get("nemesis_reward_claims_today", 0)) if (typeof(dict.get("nemesis_reward_claims_today", 0)) in [TYPE_INT, TYPE_FLOAT]) else 0)
	var ls: Dictionary = dict.get("lesson_steps", {})
	for lk in ls.keys().duplicate():
		var lv_raw = ls[lk]
		if not (typeof(lv_raw) in [TYPE_INT, TYPE_FLOAT]):
			ls.erase(lk)
			continue
		ls[lk] = clampi(int(lv_raw), -1, 200)
	dict["lesson_steps"] = ls
	var ld: Dictionary = dict.get("learning_days", {})
	for dk in ld.keys().duplicate():
		if not (ld[dk] is Dictionary):
			ld.erase(dk)
			continue
		var d_rec: Dictionary = ld[dk]
		d_rec["new"] = maxi(0, int(d_rec.get("new", 0)) if (typeof(d_rec.get("new", 0)) in [TYPE_INT, TYPE_FLOAT]) else 0)
		d_rec["review"] = maxi(0, int(d_rec.get("review", 0)) if (typeof(d_rec.get("review", 0)) in [TYPE_INT, TYPE_FLOAT]) else 0)
		ld[dk] = d_rec
	dict["learning_days"] = ld
	var inv: Array = dict.get("inventory", [])
	if not (inv is Array):
		dict["inventory"] = []
	else:
		for i in range(inv.size()):
			if inv[i] is Dictionary:
				var item: Dictionary = inv[i]
				item["plus"] = clampi(int(item.get("plus", 0)), 0, 10)
				inv[i] = item
		dict["inventory"] = inv
	var cards: Dictionary = dict.get("fsrs_cards", {})
	for cid in cards.keys():
		if not (cards[cid] is Dictionary):
			cards.erase(cid)
			continue
		var card: Dictionary = cards[cid]
		card["stability"] = clampf(float(card.get("stability", 1.0)), 0.1, 365.0)
		card["difficulty"] = clampf(float(card.get("difficulty", 5.0)), 1.0, 10.0)
		card["mastery_tier"] = clampi(int(card.get("mastery_tier", 1)), 1, 3)
		card["reps"] = maxi(0, int(card.get("reps", 0)))
		cards[cid] = card
	dict["fsrs_cards"] = cards


func _mark_dirty() -> void:
	_dirty = true
	_dirty_elapsed = 0.0
	set_process(true)


const LEGACY_DEMO_FSRS_IDS: Array[String] = ["p01", "p03", "vb-029", "g-n5-001", "g-n3-001", "vb-zaru"]


func is_untouched_legacy_demo_save(dict: Dictionary) -> bool:
	if int(dict.get("total_runs", 0)) != 0:
		return false
	if int(dict.get("total_clears", 0)) != 0:
		return false
	if int(dict.get("total_correct", 0)) != 0:
		return false
	if int(dict.get("total_wrong", 0)) != 0:
		return false
	if int(dict.get("total_flashes", 0)) != 0:
		return false
	if int(dict.get("endless_best_floor", 0)) != 0:
		return false
	if int(dict.get("daily_seals", 0)) != 0:
		return false
	var up = dict.get("unit_progress", {})
	if up is Dictionary and not (up as Dictionary).is_empty():
		return false
	var cs = dict.get("cleared_stages", {})
	if cs is Dictionary and not (cs as Dictionary).is_empty():
		return false
	var nh = dict.get("nemesis_history", [])
	if nh is Array and not (nh as Array).is_empty():
		return false
	var tl = dict.get("talents", {})
	if tl is Dictionary:
		for tk in (tl as Dictionary).keys():
			if int((tl as Dictionary)[tk]) != 0:
				return false

	# Check legacy demo fingerprints
	if int(dict.get("coins", 0)) == 260 and int(dict.get("shards", 0)) == 120:
		return true
	var wb = dict.get("wordbook_ids", [])
	if wb is Array and (wb as Array).size() == 2 and str(wb[0]) == "v-n5-0002" and str(wb[1]) == "v-n5-0004":
		return true
	var inv = dict.get("inventory", [])
	if inv is Array:
		for item in (inv as Array):
			if item is Dictionary and str((item as Dictionary).get("uid", "")) in ["bonus_wp", "bonus_ch"]:
				return true
	var cards = dict.get("fsrs_cards", {})
	if cards is Dictionary and not (cards as Dictionary).is_empty():
		var all_demo: bool = true
		for cid in (cards as Dictionary).keys():
			if not (str(cid) in LEGACY_DEMO_FSRS_IDS):
				all_demo = false
				break
			var c = (cards as Dictionary)[cid]
			if not (c is Dictionary) or int((c as Dictionary).get("reps", 0)) != 0:
				all_demo = false
				break
		if all_demo:
			return true
	return false


func clean_legacy_demo_save_if_needed(dict: Dictionary) -> bool:
	if not is_untouched_legacy_demo_save(dict):
		return false
	var def: Dictionary = default_save()
	dict["coins"] = int(def["coins"])
	dict["shards"] = int(def["shards"])
	dict["wordbook_ids"] = []
	dict["fsrs_cards"] = {}
	dict["inventory"] = (def["inventory"] as Array).duplicate(true)
	dict["equipped"] = (def["equipped"] as Dictionary).duplicate(true)
	return true


func _ensure_starter_content() -> void:
	data = _ensure_v3_fields(data)
	var changed: bool = clean_legacy_demo_save_if_needed(data)
	var cards: Dictionary = data.get("fsrs_cards", {})

	if str(data.get("placement_level", "")) == "PRE":
		data["placement_level"] = "KANA"
		changed = true
	for cid in cards.keys():
		var c: Dictionary = cards[cid]
		if str(c.get("level", "")) == "PRE":
			c["level"] = "假名入门"
			cards[cid] = c
			changed = true
	data["fsrs_cards"] = cards

	if str(data.get("daily_date", "")) != _today_key():
		data["daily_date"] = _today_key()
		data["daily_metrics"] = {"flawless_clears": 0, "correct_today": 0, "max_combo_today": 0}
		data["daily_claimed"] = {}
		changed = true

	var inv: Array = data.get("inventory", [])
	if inv.is_empty():
		var def := default_save()
		data["inventory"] = def["inventory"]
		data["equipped"] = def["equipped"]
		changed = true

	if changed:
		save()


func load_save(path: String = SAVE_PATH) -> void:
	recovered_from_backup = false
	save_recovery_message = ""
	if not FileAccess.file_exists(path):
		data = default_save()
		return
	var parsed: Variant = _read_save_dict(path)
	if parsed is Dictionary:
		var version: int = int((parsed as Dictionary).get("schema_version", (parsed as Dictionary).get("version", 1)))
		if version > CURRENT_SCHEMA_VERSION:
			data = default_save()
			save_recovery_message = "检测到未来版本存档，已拒绝覆盖"
			return
		data = migrate_save_dict(parsed as Dictionary)
		data["hero_lv"] = maxi(1, int(data.get("hero_lv", get_level_rank())))
		if clean_legacy_demo_save_if_needed(data):
			save(path)
		return
	# Preserve a damaged primary before attempting the backup.
	var corrupt_path: String = SAVE_CORRUPT_PATH if path == SAVE_PATH else path + ".corrupt"
	_copy_absolute(path, corrupt_path)
	var backup_path: String = SAVE_BACKUP_PATH if path == SAVE_PATH else path + ".bak"
	var backup: Variant = _read_save_dict(backup_path)
	if backup is Dictionary:
		data = migrate_save_dict(backup as Dictionary)
		recovered_from_backup = true
		save_recovery_message = "主存档损坏，已从备份恢复"
		return
	data = default_save()
	save_recovery_message = "主存档与备份均损坏，已初始化新存档"


func _read_save_dict(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var raw: String = f.get_as_text()
	f.close()
	if raw.strip_edges() == "":
		return null
	var parser := JSON.new()
	if parser.parse(raw) != OK:
		return null
	var parsed: Variant = parser.data
	return parsed if parsed is Dictionary else null


func _copy_absolute(from_path: String, to_path: String) -> bool:
	if not FileAccess.file_exists(from_path):
		return false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(to_path))
	return DirAccess.copy_absolute(ProjectSettings.globalize_path(from_path), ProjectSettings.globalize_path(to_path)) == OK


func migrate_save_dict(parsed: Dictionary) -> Dictionary:
	var version: int = int(parsed.get("schema_version", parsed.get("version", 1)))
	var migrated: Dictionary = parsed.duplicate(true)
	if version <= 1:
		migrated = migrate_v1_to_v2(migrated)
		version = 2
	if version == 2:
		migrated = migrate_v2_to_v3(migrated)
		version = 3
	if version == 3:
		migrated = migrate_v3_to_v4(migrated)
		version = 4
	if version == 4:
		migrated = migrate_v4_to_v5(migrated)
	var def: Dictionary = default_save()
	for k in migrated.keys():
		def[k] = migrated[k]
	return _ensure_v3_fields(def)


func migrate_v1_to_v2(old: Dictionary) -> Dictionary:
	var out: Dictionary = old.duplicate(true)
	if out.has("gold") and not out.has("coins"):
		out["coins"] = out["gold"]
	return out


func migrate_v2_to_v3(old: Dictionary) -> Dictionary:
	var out: Dictionary = old.duplicate(true)
	if not out.has("shards"):
		out["shards"] = 0
	return out


func migrate_v3_to_v4(old: Dictionary) -> Dictionary:
	var out: Dictionary = old.duplicate(true)
	if not out.has("selected_class_id"):
		out["selected_class_id"] = "flash"
	return out


func migrate_v4_to_v5(old: Dictionary) -> Dictionary:
	var out: Dictionary = old.duplicate(true)
	if not out.has("current_tier"):
		out["current_tier"] = "n5"
	return out


func save(path: String = SAVE_PATH) -> bool:
	_mark_dirty()
	return flush_save(path)


func flush_save(path: String = SAVE_PATH) -> bool:
	var serialized: String = JSON.stringify(data, "\t")
	if serialized.strip_edges() == "":
		return false
	var tmp_abs: String = ProjectSettings.globalize_path(SAVE_TMP_PATH if path == SAVE_PATH else path + ".tmp")
	var target_abs: String = ProjectSettings.globalize_path(path)
	var backup_abs: String = ProjectSettings.globalize_path(SAVE_BACKUP_PATH if path == SAVE_PATH else path + ".bak")
	var f: FileAccess = FileAccess.open(tmp_abs, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(serialized)
	var bytes_written: int = f.get_position()
	f.flush()
	f.close()
	if bytes_written <= 0 or bytes_written < serialized.to_utf8_buffer().size():
		DirAccess.remove_absolute(tmp_abs)
		return false
	if FileAccess.file_exists(target_abs):
		DirAccess.remove_absolute(backup_abs)
		if DirAccess.copy_absolute(target_abs, backup_abs) != OK:
			DirAccess.remove_absolute(tmp_abs)
			return false
	DirAccess.remove_absolute(target_abs)
	if DirAccess.rename_absolute(tmp_abs, target_abs) != OK:
		return false
	_dirty = false
	_dirty_elapsed = 0.0
	set_process(false)
	return true


func export_json() -> String:
	return JSON.stringify(data, "\t")


func import_json(raw: String) -> bool:
	var parsed = JSON.parse_string(raw)
	if not (parsed is Dictionary):
		return false
	data = migrate_save_dict(parsed)
	return save()


# --- V4.0 Wave 4B Classes, Endless Abyss, Daily Challenge & JLPT Mastery ---

func get_selected_class_id() -> String:
	var cid: String = str(data.get("selected_class_id", "flash"))
	return cid if cid in ["flash", "frost", "revenge", "sakura"] else "flash"


func set_selected_class_id(cid: String) -> bool:
	if not (cid in ["flash", "frost", "revenge", "sakura"]):
		return false
	data["selected_class_id"] = cid
	save()
	return true


func get_endless_records() -> Dictionary:
	return {
		"best_floor": int(data.get("endless_best_floor", 0)),
		"max_hit": int(data.get("endless_max_hit", 0)),
		"max_combo": int(data.get("endless_max_combo", 0)),
	}


func record_endless_result(reached_floor: int, max_hit: int, max_combo: int) -> void:
	data["endless_best_floor"] = maxi(int(data.get("endless_best_floor", 0)), reached_floor)
	data["endless_max_hit"] = maxi(int(data.get("endless_max_hit", 0)), max_hit)
	data["endless_max_combo"] = maxi(int(data.get("endless_max_combo", 0)), max_combo)
	save()


func is_daily_cleared(date_str: String = "") -> bool:
	var key: String = date_str if date_str != "" else Time.get_date_string_from_system()
	var m: Dictionary = data.get("daily_cleared_dates", {})
	return bool(m.get(key, false))


func get_daily_seals() -> int:
	return int(data.get("daily_seals", 0))


func mark_daily_cleared(date_str: String = "") -> bool:
	var key: String = date_str if date_str != "" else Time.get_date_string_from_system()
	var m: Dictionary = data.get("daily_cleared_dates", {})
	var first_time: bool = not bool(m.get(key, false))
	m[key] = true
	data["daily_cleared_dates"] = m
	var attempts: Dictionary = data.get("daily_attempts", {})
	attempts[key] = int(attempts.get(key, 0)) + 1
	data["daily_attempts"] = attempts
	if first_time:
		data["daily_seals"] = int(data.get("daily_seals", 0)) + 1
	var claimed: Dictionary = data.get("daily_reward_claimed_dates", {})
	if first_time:
		claimed[key] = true
	data["daily_reward_claimed_dates"] = claimed
	_mark_dirty()
	return first_time


func get_daily_attempts(date_str: String = "") -> int:
	var key: String = date_str if date_str != "" else Time.get_date_string_from_system()
	return int((data.get("daily_attempts", {}) as Dictionary).get(key, 0))


func is_daily_reward_claimed(date_str: String = "") -> bool:
	var key: String = date_str if date_str != "" else Time.get_date_string_from_system()
	return bool((data.get("daily_reward_claimed_dates", {}) as Dictionary).get(key, false))


func record_daily_best_score(score: int, date_str: String = "") -> int:
	var key: String = date_str if date_str != "" else Time.get_date_string_from_system()
	var scores: Dictionary = data.get("daily_best_scores", {})
	var best: int = maxi(int(scores.get(key, 0)), score)
	scores[key] = best
	data["daily_best_scores"] = scores
	_mark_dirty()
	return best


func get_jlpt_mastery_stats() -> Array[Dictionary]:
	# Real-time mastery breakdown across N5..N1 using FSRS cards (mastery_tier >= 2 counts as mastered).
	var cards: Dictionary = data.get("fsrs_cards", {})
	var out: Array[Dictionary] = []
	for lv in ["N5", "N4", "N3", "N2", "N1"]:
		var arr: Array = DataManager.vocab_by_level.get(lv, [])
		var total: int = arr.size()
		var seen: int = 0
		var mastered: int = 0
		for it in arr:
			if not (it is Dictionary):
				continue
			var vid: String = str(it.get("id", ""))
			if cards.has(vid):
				seen += 1
				var c: Dictionary = cards[vid]
				var tier: int = int(c.get("mastery_tier", FSRS.compute_mastery_tier(c)))
				if tier >= 2 or int(c.get("reps", 0)) >= 2:
					mastered += 1
		var pct: float = (float(mastered) * 100.0 / float(maxi(1, total))) if total > 0 else 0.0
		out.append({
			"level": lv,
			"total": total,
			"seen": seen,
			"mastered": mastered,
			"pct": pct,
		})
	return out


# --- V3 Meta Shards & Permanent Talents ---

func get_shards() -> int:
	return int(data.get("shards", 0))


func add_shards(amount: int) -> void:
	data["shards"] = maxi(0, get_shards() + amount)
	save()


func get_talent_lv(tid: String) -> int:
	var t: Dictionary = data.get("talents", {})
	var meta: Dictionary = BlessingCatalog.get_talent(tid)
	var mx: int = int(meta.get("max_lv", 5)) if not meta.is_empty() else 5
	return clampi(int(t.get(tid, 0)), 0, mx)


func get_talent_bonuses() -> Dictionary:
	var vit: int = get_talent_lv("vitality")
	var hg: int = get_talent_lv("hourglass")
	var sh: int = get_talent_lv("sharpness")
	var rr: int = get_talent_lv("reroll_luck")
	var sld: int = get_talent_lv("start_shield")
	var sb: int = get_talent_lv("shard_boost")
	return {
		"max_hp": vit * 8,
		"base_time": float(hg) * 0.16,
		"atk": sh * 3,
		"free_rerolls": rr,
		"start_shield": sld,
		"shard_mult": 1.0 + float(sb) * 0.15,
	}


func are_all_talents_maxed() -> bool:
	for t in BlessingCatalog.TALENTS:
		if get_talent_lv(str(t["id"])) < int(t["max_lv"]):
			return false
	return true


func get_shard_temper_lv() -> int:
	return maxi(0, int(data.get("shard_temper_lv", 0)))


func temper_shards() -> Dictionary:
	if not are_all_talents_maxed():
		return {"ok": false, "msg": "需先将全部 6 项天赋升至满级"}
	var cost: int = 200
	if get_shards() < cost:
		return {"ok": false, "msg": "言灵碎片不足（需要 %d）" % cost}
	data["shards"] = get_shards() - cost
	data["shard_temper_lv"] = get_shard_temper_lv() + 1
	save()
	return {"ok": true, "lv": get_shard_temper_lv(), "cost": cost, "msg": "灵石淬炼升至 %d 阶！（无尽荣誉徽记）" % get_shard_temper_lv()}


func get_pace_reward_mult() -> float:
	match get_pace_mode():
		"steady": return 0.85
		"turbo": return 1.25
		_: return 1.0


func get_roguelike_base_stats() -> Dictionary:
	# V9.1: Strictly decoupled from legacy hero_lv, while routing equipped gear & +plus upgrades
	# (delta above starter +0 kit: atk=17, hp=65, crit=0.08, break_mult=0.25) with balanced caps.
	var tb: Dictionary = get_talent_bonuses()
	var raw_atk: float = 0.0
	var raw_hp: float = 0.0
	var raw_crit: float = 0.0
	var raw_break: float = 0.0
	var affixes: Dictionary = {}
	for slot in ["weapon", "armor", "charm"]:
		var g: Dictionary = get_equipped_gear(slot)
		if not g.is_empty():
			var gs: Dictionary = GameConfig.calc_gear_stats(g)
			raw_atk += float(gs["atk"])
			raw_hp += float(gs["hp"])
			raw_crit += float(gs["crit"])
			raw_break += float(gs["break_mult"])
			var ak: String = str(gs.get("affix", ""))
			if ak != "":
				affixes[ak] = float(affixes.get(ak, 0.0)) + float(gs.get("affix_val", 0.0))
	var gear_atk_bonus: int = clampi(int(round(maxf(0.0, raw_atk - 17.0) * 0.10)), 0, 16)
	var gear_hp_bonus: int = clampi(int(round(maxf(0.0, raw_hp - 65.0) * 0.24)), 0, 120)
	var gear_crit_bonus: float = clampf(maxf(0.0, raw_crit - 0.08) * 0.28, 0.0, 0.12)
	var gear_break_bonus: float = clampf(maxf(0.0, raw_break - 0.25) * 0.16, 0.0, 0.18)
	return {
		"lv": get_level_rank(),
		"atk": 32 + int(tb["atk"]) + gear_atk_bonus,
		"max_hp": 132 + int(tb["max_hp"]) + gear_hp_bonus,
		"crit": minf(0.65, 0.12 + gear_crit_bonus),
		"break_mult": 1.35 + gear_break_bonus,
		"gear_atk_bonus": gear_atk_bonus,
		"gear_hp_bonus": gear_hp_bonus,
		"gear_crit_bonus": gear_crit_bonus,
		"gear_break_bonus": gear_break_bonus,
		"affixes": affixes,
		"base_time_bonus": float(tb["base_time"]),
		"start_shield": int(tb["start_shield"]),
		"free_rerolls": int(tb["free_rerolls"]),
		"shard_mult": float(tb["shard_mult"]),
	}


func upgrade_talent(tid: String) -> Dictionary:
	var meta: Dictionary = BlessingCatalog.get_talent(tid)
	if meta.is_empty():
		return {"ok": false, "msg": "未知天赋"}
	var cur: int = get_talent_lv(tid)
	var max_lv: int = int(meta.get("max_lv", 5))
	if cur >= max_lv:
		return {"ok": false, "msg": "该天赋已满级"}
	var cost: int = BlessingCatalog.get_talent_cost(tid, cur)
	if get_shards() < cost:
		return {"ok": false, "msg": "言灵碎片不足（需要 %d）" % cost}
	data["shards"] = get_shards() - cost
	var t: Dictionary = data.get("talents", {})
	t[tid] = cur + 1
	data["talents"] = t
	save()
	return {"ok": true, "lv": cur + 1, "cost": cost, "msg": "%s 升至 Lv.%d！" % [str(meta["name"]), cur + 1]}


# --- V3 Wordbook & Nemesis History ---

func get_wordbook_ids() -> Array[String]:
	var out: Array[String] = []
	for x in data.get("wordbook_ids", []):
		var s: String = str(x).strip_edges()
		if s != "" and not out.has(s):
			out.append(s)
	return out


func is_in_wordbook(item_id: String) -> bool:
	return get_wordbook_ids().has(item_id)


func toggle_wordbook(item_id: String) -> bool:
	var id_s: String = item_id.strip_edges()
	if id_s == "":
		return false
	var list: Array = get_wordbook_ids()
	var added: bool = false
	if list.has(id_s):
		list.erase(id_s)
	else:
		list.push_front(id_s)
		added = true
	data["wordbook_ids"] = list
	save()
	return added


func get_nemesis_history() -> Array[String]:
	var out: Array[String] = []
	for x in data.get("nemesis_history", []):
		var s: String = str(x).strip_edges()
		if s != "" and not out.has(s):
			out.append(s)
	return out


func add_nemesis_history(item_id: String) -> void:
	var id_s: String = item_id.strip_edges()
	if id_s == "":
		return
	var list: Array = get_nemesis_history()
	list.erase(id_s)
	list.push_front(id_s)
	if list.size() > 80:
		list.resize(80)
	data["nemesis_history"] = list
	_mark_dirty()


func remove_nemesis_history(item_id: String) -> void:
	var list: Array = get_nemesis_history()
	list.erase(item_id)
	data["nemesis_history"] = list
	save()


func unlock_relic_codex(relic_id: String) -> void:
	var list: Array = data.get("collected_relics", [])
	if not list.has(relic_id):
		list.append(relic_id)
		data["collected_relics"] = list
		save()


func record_run_result(tower_id: String, reached_floor: int, cleared: bool, earned_shards: int, earned_xp: int, flashes: int, max_combo: int, nemesis_ids: Array) -> Dictionary:
	var prev_lv: int = get_level_rank()
	data["shards"] = get_shards() + earned_shards
	data["xp"] = get_xp() + earned_xp
	data["hero_lv"] = get_level_rank()
	data["total_flashes"] = int(data.get("total_flashes", 0)) + flashes
	data["max_flash_combo"] = maxi(int(data.get("max_flash_combo", 0)), max_combo)
	data["total_runs"] = int(data.get("total_runs", 0)) + 1
	if cleared:
		data["total_clears"] = int(data.get("total_clears", 0)) + 1

	var best: Dictionary = data.get("best_runs", {})
	var cur_b: Dictionary = best.get(tower_id, {"best_floor": 0, "clears": 0})
	cur_b["best_floor"] = maxi(int(cur_b.get("best_floor", 0)), reached_floor)
	if cleared:
		cur_b["clears"] = int(cur_b.get("clears", 0)) + 1
	best[tower_id] = cur_b
	data["best_runs"] = best

	# Sync tower progression
	data["tower_best_floor"] = maxi(int(data.get("tower_best_floor", 1)), reached_floor)
	if cleared:
		var tower_unlock_map: Dictionary = {
			"tower_kana": 1, "tower_n5": 2, "tower_n4": 3, "tower_n3": 4, "tower_n2": 5, "tower_n1": 5,
		}
		if tower_unlock_map.has(tower_id):
			var nxt: int = int(tower_unlock_map[tower_id])
			data["unlocked_chapter"] = maxi(int(data.get("unlocked_chapter", 0)), nxt)
			data["highest_boss_ch"] = maxi(int(data.get("highest_boss_ch", -1)), nxt - (1 if tower_id != "tower_n1" else 0))

	for nid in nemesis_ids:
		add_nemesis_history(str(nid))

	if max_combo > 0:
		record_daily_metric("max_combo_today", max_combo, true)
	if cleared:
		record_daily_metric("flawless_clears", 1, false)
	save()
	return {"leveled_up": get_level_rank() > prev_lv, "new_lv": get_level_rank(), "shards": earned_shards}


func get_tower_best(tower_id: String) -> Dictionary:
	var best: Dictionary = data.get("best_runs", {})
	var b = best.get(tower_id, {"best_floor": 0, "clears": 0})
	if b is Dictionary:
		return b
	return {"best_floor": 0, "clears": 0}


func get_total_flashes() -> int:
	return int(data.get("total_flashes", 0))


func get_max_flash_combo() -> int:
	return int(data.get("max_flash_combo", 0))


# --- Existing Core Save Helpers (retained for compatibility) ---

func is_sfx_enabled() -> bool:
	return bool(data.get("sfx_enabled", true))


func is_tutorial_seen() -> bool:
	return bool(data.get("tutorial_seen", false))


func mark_tutorial_seen() -> void:
	data["tutorial_seen"] = true
	save()


func set_tutorial_seen(seen: bool) -> void:
	data["tutorial_seen"] = seen
	save()


func set_sfx_enabled(enabled: bool) -> void:
	data["sfx_enabled"] = enabled
	save()


func toggle_sfx() -> bool:
	var nxt: bool = not is_sfx_enabled()
	set_sfx_enabled(nxt)
	return nxt


func listening_questions_enabled() -> bool:
	return bool(data.get("listening_questions", true))


func toggle_listening_questions() -> bool:
	var enabled := not listening_questions_enabled()
	data["listening_questions"] = enabled
	if not enabled:
		VoicePlayer.stop()
		VoicePlayer.study_muted.emit()
	save()
	return enabled


func is_show_fps() -> bool:
	return bool(data.get("show_fps", false))


func set_show_fps(enabled: bool) -> void:
	data["show_fps"] = enabled
	save()
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		var st := tree.root.get_node_or_null("SceneTransition")
		if st != null and st.has_method("set_fps_overlay_enabled"):
			st.call("set_fps_overlay_enabled", enabled)


func toggle_show_fps() -> bool:
	var nxt: bool = not is_show_fps()
	set_show_fps(nxt)
	return nxt


func get_pace_mode() -> String:
	var m: String = str(data.get("pace_mode", "normal"))
	return m if m in ["steady", "normal", "turbo"] else "normal"


func set_pace_mode(mode: String) -> void:
	if mode in ["steady", "normal", "turbo"]:
		data["pace_mode"] = mode
		save()


func get_pace_base_time() -> float:
	match get_pace_mode():
		"steady": return 6.0
		"turbo": return 3.2
		_: return 4.5


func get_furi_mode() -> String:
	var m: String = str(data.get("furi_mode", "auto"))
	return m if m in ["auto", "always", "never"] else "auto"


func set_furi_mode(mode: String) -> void:
	if mode in ["auto", "always", "never"]:
		data["furi_mode"] = mode
		data["show_furigana"] = (mode != "never")
		save()


func is_furigana_on() -> bool:
	return bool(data.get("show_furigana", true))


func set_furigana(enabled: bool) -> void:
	data["show_furigana"] = enabled
	save()


func get_coins() -> int:
	return int(data.get("coins", 0))


func get_xp() -> int:
	return int(data.get("xp", 0))


func get_xp_for_next_lv(lv: int = -1) -> int:
	var cur: int = lv if lv > 0 else get_level_rank()
	return 100 + (cur - 1) * 45


func get_level_rank() -> int:
	var xp: int = get_xp()
	var lv: int = 1
	var remain: int = xp
	while remain >= get_xp_for_next_lv(lv) and lv < 99:
		remain -= get_xp_for_next_lv(lv)
		lv += 1
	return lv


func get_level_progress() -> Dictionary:
	var xp: int = get_xp()
	var lv: int = 1
	var remain: int = xp
	while remain >= get_xp_for_next_lv(lv) and lv < 99:
		remain -= get_xp_for_next_lv(lv)
		lv += 1
	return {"lv": lv, "cur": remain, "need": get_xp_for_next_lv(lv)}


func get_rank_seal() -> String:
	return GameConfig.get_rank_seal_name(int(data.get("highest_boss_ch", -1)))


func get_mastered_count() -> int:
	var cnt: int = 0
	var cards: Dictionary = data.get("fsrs_cards", {})
	for k in cards.keys():
		if int((cards[k] as Dictionary).get("mastery_tier", 1)) >= 3:
			cnt += 1
	return cnt


func get_mastery_counts() -> Dictionary:
	var c1: int = 0
	var c2: int = 0
	var c3: int = 0
	var cards: Dictionary = data.get("fsrs_cards", {})
	for k in cards.keys():
		var t: int = int((cards[k] as Dictionary).get("mastery_tier", FSRS.compute_mastery_tier(cards[k])))
		if t >= 3: c3 += 1
		elif t == 2: c2 += 1
		else: c1 += 1
	return {"tier1": c1, "tier2": c2, "tier3": c3, "total": c1 + c2 + c3}


func is_stage_briefed(stage_id: String) -> bool:
	var b: Dictionary = data.get("briefed_stages", {})
	return bool(b.get(stage_id, false))


func mark_stage_briefed(stage_id: String) -> void:
	var b: Dictionary = data.get("briefed_stages", {})
	b[stage_id] = true
	data["briefed_stages"] = b
	save()


func get_inventory() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for it in data.get("inventory", []):
		if it is Dictionary:
			out.append(it)
	return out


func get_equipped_gear(slot: String) -> Dictionary:
	var eq: Dictionary = data.get("equipped", {})
	var uid: String = str(eq.get(slot, ""))
	for it in get_inventory():
		if str(it.get("uid", "")) == uid:
			return it
	return {}


func is_equipped(uid: String) -> bool:
	var eq: Dictionary = data.get("equipped", {})
	return str(eq.get("weapon", "")) == uid or str(eq.get("armor", "")) == uid or str(eq.get("charm", "")) == uid


func equip_gear(uid: String) -> bool:
	for it in get_inventory():
		if str(it.get("uid", "")) == uid:
			var eq: Dictionary = data.get("equipped", {})
			eq[str(it.get("slot", "weapon"))] = uid
			data["equipped"] = eq
			save()
			return true
	return false


func upgrade_gear(uid: String) -> Dictionary:
	var inv: Array = data.get("inventory", [])
	for i in range(inv.size()):
		var it: Dictionary = inv[i]
		if str(it.get("uid", "")) == uid:
			var plus: int = int(it.get("plus", 0))
			if plus >= 10:
				return {"ok": false, "msg": "已达最高强化等级 +10"}
			var cost: int = GameConfig.get_upgrade_cost(it)
			if get_coins() < cost:
				return {"ok": false, "msg": "金币不足（需要 %d 金币）" % cost}
			data["coins"] = get_coins() - cost
			it["plus"] = plus + 1
			inv[i] = it
			data["inventory"] = inv
			save()
			return {"ok": true, "msg": "%s 强化至 +%d！" % [str(it["name"]), plus + 1], "cost": cost}
	return {"ok": false, "msg": "未找到该装备"}


func add_loot_gear(gear: Dictionary) -> void:
	var inv: Array = data.get("inventory", [])
	inv.append(gear)
	data["inventory"] = inv
	save()


func get_hero_stats() -> Dictionary:
	var lv: int = get_level_rank()
	var tb: Dictionary = get_talent_bonuses()
	var atk: int = 24 + (lv - 1) * 5 + int(tb["atk"])
	var max_hp: int = 100 + (lv - 1) * 8 + int(tb["max_hp"])
	var max_mp: int = 60 + (lv - 1) * 4
	var crit: float = 0.10
	var break_mult: float = 1.50
	var affixes: Dictionary = {}
	for slot in ["weapon", "armor", "charm"]:
		var g: Dictionary = get_equipped_gear(slot)
		if not g.is_empty():
			var gs: Dictionary = GameConfig.calc_gear_stats(g)
			atk += int(gs["atk"])
			max_hp += int(gs["hp"])
			crit += float(gs["crit"])
			break_mult += float(gs["break_mult"])
			var ak: String = str(gs.get("affix", ""))
			if ak != "":
				affixes[ak] = float(affixes.get(ak, 0.0)) + float(gs.get("affix_val", 0.0))
	return {
		"lv": lv,
		"atk": atk,
		"max_hp": max_hp,
		"max_mp": max_mp,
		"crit": minf(0.75, crit),
		"break_mult": break_mult,
		"affixes": affixes,
		"base_time_bonus": float(tb["base_time"]),
		"start_shield": int(tb["start_shield"]),
		"free_rerolls": int(tb["free_rerolls"]),
		"shard_mult": float(tb["shard_mult"]),
	}


func get_affix_total(affix_key: String) -> float:
	var affs: Dictionary = get_hero_stats().get("affixes", {})
	return float(affs.get(affix_key, 0.0))


func record_daily_metric(metric: String, value: int, is_max: bool = false) -> void:
	var dm: Dictionary = data.get("daily_metrics", {})
	if is_max:
		dm[metric] = maxi(int(dm.get(metric, 0)), value)
	else:
		dm[metric] = int(dm.get(metric, 0)) + value
	data["daily_metrics"] = dm


func get_daily_quest_states() -> Array[Dictionary]:
	var dm: Dictionary = data.get("daily_metrics", {})
	var claimed: Dictionary = data.get("daily_claimed", {})
	var out: Array[Dictionary] = []
	for tpl in GameConfig.DAILY_QUEST_TEMPLATES:
		var qid: String = str(tpl["id"])
		var cur: int = int(dm.get(str(tpl["metric"]), 0))
		var tgt: int = int(tpl["target"])
		out.append({
			"id": qid,
			"title": str(tpl["title"]),
			"desc": str(tpl["desc"]),
			"cur": mini(cur, tgt),
			"target": tgt,
			"done": cur >= tgt,
			"claimed": bool(claimed.get(qid, false)),
			"reward_coins": int(tpl["reward_coins"]),
			"reward_xp": int(tpl["reward_xp"]),
		})
	return out


func claim_daily_quest(qid: String) -> Dictionary:
	var states: Array[Dictionary] = get_daily_quest_states()
	for st in states:
		if str(st["id"]) == qid:
			if not bool(st["done"]):
				return {"ok": false, "msg": "委托尚未完成"}
			if bool(st["claimed"]):
				return {"ok": false, "msg": "奖励已领取"}
			var claimed: Dictionary = data.get("daily_claimed", {})
			claimed[qid] = true
			data["daily_claimed"] = claimed
			data["coins"] = get_coins() + int(st["reward_coins"])
			data["xp"] = get_xp() + int(st["reward_xp"])
			data["shards"] = get_shards() + 25
			save()
			return {"ok": true, "msg": "领取成功！+%d 金币 +%d EXP +25 碎片" % [int(st["reward_coins"]), int(st["reward_xp"])]}
	return {"ok": false, "msg": "未找到委托"}


func is_chapter_unlocked(ch_index: int) -> bool:
	return ch_index <= int(data.get("unlocked_chapter", 0))


func get_stage_stars(stage_id: String) -> int:
	var cleared: Dictionary = data.get("cleared_stages", {})
	return int(cleared.get(stage_id, 0))


func get_chapter_cleared_count(ch_idx: int) -> int:
	if ch_idx < 0 or ch_idx >= DataManager.chapters.size():
		return 0
	var ch: Dictionary = DataManager.chapters[ch_idx]
	var n: int = 0
	for st in ch.get("stages", []):
		if get_stage_stars(str(st.get("id", ""))) > 0:
			n += 1
	return n


func record_stage_clear(stage_id: String, stars: int, reward_coins: int = 65, reward_xp: int = 80, loot: Dictionary = {}, force_boss_unlock_ch: int = -1) -> Dictionary:
	var prev_lv: int = get_level_rank()
	var cleared: Dictionary = data.get("cleared_stages", {})
	var prev_s: int = int(cleared.get(stage_id, 0))
	cleared[stage_id] = maxi(prev_s, clampi(stars, 1, 3))
	data["cleared_stages"] = cleared
	data["coins"] = get_coins() + reward_coins
	data["xp"] = get_xp() + reward_xp
	var new_lv: int = get_level_rank()
	data["hero_lv"] = new_lv

	if stars >= 3:
		record_daily_metric("flawless_clears", 1, false)

	if force_boss_unlock_ch >= 0:
		data["unlocked_chapter"] = maxi(int(data.get("unlocked_chapter", 0)), mini(5, force_boss_unlock_ch))
		data["highest_boss_ch"] = maxi(int(data.get("highest_boss_ch", -1)), force_boss_unlock_ch - 1)
	else:
		var ch: Dictionary = DataManager.find_chapter_for_stage(stage_id)
		var ch_idx: int = int(ch.get("index", 0))
		var st: Dictionary = DataManager.find_stage(stage_id)
		if bool(st.get("is_boss", false)):
			data["unlocked_chapter"] = maxi(int(data.get("unlocked_chapter", 0)), mini(5, ch_idx + 1))
			data["highest_boss_ch"] = maxi(int(data.get("highest_boss_ch", -1)), ch_idx)

	if not loot.is_empty():
		add_loot_gear(loot)
	save()
	return {"leveled_up": new_lv > prev_lv, "prev_lv": prev_lv, "new_lv": new_lv, "seal": get_rank_seal()}


func apply_placement_level(level_code: String) -> void:
	var u: String = level_code.to_upper()
	var idx_map: Dictionary = {"PRE": 0, "KANA": 0, "N5": 1, "N4": 2, "N3": 3, "N2": 4, "N1": 5}
	var target_idx: int = int(idx_map.get(u, 0))
	data["placement_level"] = "KANA" if u in ["PRE", "KANA"] else u
	data["unlocked_chapter"] = maxi(int(data.get("unlocked_chapter", 0)), target_idx)
	current_chapter_idx = target_idx
	save()


static func compute_date_key_offset(base_key: String, delta_days: int) -> String:
	var parts: PackedStringArray = base_key.split("-")
	if parts.size() != 3:
		return base_key
	var dt := {
		"year": int(parts[0]),
		"month": int(parts[1]),
		"day": int(parts[2]),
		"hour": 12,
		"minute": 0,
		"second": 0,
	}
	var unix_s: int = Time.get_unix_time_from_datetime_dict(dt) + delta_days * 86400
	var out_dt: Dictionary = Time.get_date_dict_from_unix_time(unix_s)
	return "%04d-%02d-%02d" % [int(out_dt.get("year", 2026)), int(out_dt.get("month", 1)), int(out_dt.get("day", 1))]


# One item contributes to only one goal per local day, even across modes.
func record_learning(item_id: String, is_new: bool) -> bool:
	return _record_learning_on_date(item_id, is_new, _today_key())


func _record_learning_on_date(item_id: String, is_new: bool, day_key: String) -> bool:
	if item_id.is_empty() or day_key.is_empty():
		return false
	var days: Dictionary = data.get_or_add("learning_days", {})
	if not (days.get(day_key) is Dictionary):
		days[day_key] = {"new": 0, "review": 0, "items": {}}
		for key in days:
			if key != day_key and days[key] is Dictionary:
				days[key].erase("items")
	var day: Dictionary = days[day_key]
	if not (day.get("items") is Dictionary):
		day["items"] = {}
	var seen: Dictionary = day.items
	if seen.has(item_id):
		return false
	seen[item_id] = true
	var field := "new" if is_new else "review"
	day[field] = maxi(0, int(day.get(field, 0))) + 1
	_mark_dirty()
	return true


func get_daily_goals() -> Dictionary:
	var dg = data.get("daily_goals", {})
	if not (dg is Dictionary):
		return {"new": 15, "review": 30}
	return {
		"new": clampi(int((dg as Dictionary).get("new", 15)), 5, 100),
		"review": clampi(int((dg as Dictionary).get("review", 30)), 5, 200),
	}


func set_daily_goals(new_target: int, review_target: int) -> Dictionary:
	var clean := {
		"new": clampi(new_target, 5, 100),
		"review": clampi(review_target, 5, 200),
	}
	data["daily_goals"] = clean
	save()
	return clean


func _day_counts_safe(day_key: String) -> Dictionary:
	var days = data.get("learning_days", {})
	if not (days is Dictionary):
		return {"new": 0, "review": 0, "total": 0}
	var raw = (days as Dictionary).get(day_key, null)
	if not (raw is Dictionary):
		return {"new": 0, "review": 0, "total": 0}
	var d: Dictionary = raw
	var nv: int = maxi(0, int(d.get("new", 0)) if (d.get("new", 0) is int or d.get("new", 0) is float) else 0)
	var rv: int = maxi(0, int(d.get("review", 0)) if (d.get("review", 0) is int or d.get("review", 0) is float) else 0)
	return {"new": nv, "review": rv, "total": nv + rv}


func get_learning_streak(ref_date_key: String = "") -> int:
	var today: String = ref_date_key if ref_date_key != "" else _today_key()
	var today_c: Dictionary = _day_counts_safe(today)
	var cursor: String = today
	if int(today_c["total"]) <= 0:
		# Keep streak alive if the user studied yesterday but hasn't started today yet.
		cursor = compute_date_key_offset(today, -1)
	var streak: int = 0
	for _i in range(3660):
		var c: Dictionary = _day_counts_safe(cursor)
		if int(c["total"]) <= 0:
			break
		streak += 1
		cursor = compute_date_key_offset(cursor, -1)
	return streak


func get_today_learning_progress(ref_date_key: String = "") -> Dictionary:
	var today: String = ref_date_key if ref_date_key != "" else _today_key()
	var c: Dictionary = _day_counts_safe(today)
	var goals: Dictionary = get_daily_goals()
	var nv: int = int(c["new"])
	var rv: int = int(c["review"])
	var ng: int = int(goals["new"])
	var rg: int = int(goals["review"])
	return {
		"date": today,
		"new": nv,
		"review": rv,
		"total": nv + rv,
		"new_goal": ng,
		"review_goal": rg,
		"new_pct": clampf(float(nv) / float(maxi(1, ng)), 0.0, 1.0),
		"review_pct": clampf(float(rv) / float(maxi(1, rg)), 0.0, 1.0),
		"goals_met": nv >= ng and rv >= rg,
		"streak": get_learning_streak(today),
	}


static func _heatmap_level(total: int) -> int:
	if total <= 0:
		return 0
	if total <= 4:
		return 1
	if total <= 14:
		return 2
	if total <= 29:
		return 3
	return 4


func get_learning_heatmap(num_days: int = 28, ref_date_key: String = "") -> Array[Dictionary]:
	var count: int = clampi(num_days, 7, 365)
	var today: String = ref_date_key if ref_date_key != "" else _today_key()
	var out: Array[Dictionary] = []
	for offset in range(-(count - 1), 1):
		var dkey: String = compute_date_key_offset(today, offset)
		var c: Dictionary = _day_counts_safe(dkey)
		var tot: int = int(c["total"])
		out.append({
			"date": dkey,
			"new": int(c["new"]),
			"review": int(c["review"]),
			"total": tot,
			"level": _heatmap_level(tot),
			"is_today": offset == 0,
		})
	return out


func get_learning_window_summary(num_days: int = 28, ref_date_key: String = "") -> Dictionary:
	var today: String = ref_date_key if ref_date_key != "" else _today_key()
	var cells: Array[Dictionary] = get_learning_heatmap(num_days, today)
	var active_days: int = 0
	var total_new: int = 0
	var total_review: int = 0
	var run_len: int = 0
	var max_streak: int = 0
	for cell in cells:
		var tot: int = int(cell["total"])
		total_new += int(cell["new"])
		total_review += int(cell["review"])
		if tot > 0:
			active_days += 1
			run_len += 1
			max_streak = maxi(max_streak, run_len)
		else:
			run_len = 0
	return {
		"days": cells.size(),
		"active_days": active_days,
		"total_new": total_new,
		"total_review": total_review,
		"total": total_new + total_review,
		"streak": get_learning_streak(today),
		"max_streak": max_streak,
	}


func get_historical_lapse_count(item_id: String) -> int:
	var cards = data.get("fsrs_cards", {})
	if cards is Dictionary and (cards as Dictionary).has(item_id):
		var c = (cards as Dictionary)[item_id]
		if c is Dictionary:
			return maxi(0, int((c as Dictionary).get("lapses", 0)))
	return 0


func get_item_mistake_count(item_id: String) -> int:
	# Pending (uncleared) mistake count, decoupled from FSRS historical lapses via baseline.
	var im = data.get("item_mistakes", {})
	var tracked: int = maxi(0, int((im as Dictionary).get(item_id, 0))) if im is Dictionary else 0
	var lapses: int = get_historical_lapse_count(item_id)
	var nlb = data.get("nemesis_lapses_baseline", {})
	var baseline: int = maxi(0, int((nlb as Dictionary).get(item_id, 0))) if nlb is Dictionary else 0
	var pending_lapses: int = maxi(0, lapses - baseline)
	return maxi(tracked, pending_lapses)


func record_item_mistake(item_id: String) -> void:
	var id_s: String = item_id.strip_edges()
	if id_s == "":
		return
	var im: Dictionary = data.get_or_add("item_mistakes", {})
	im[id_s] = maxi(0, int(im.get(id_s, 0))) + 1
	data["item_mistakes"] = im
	_mark_dirty()


func clear_nemesis_items(item_ids: Array[String]) -> int:
	if item_ids.is_empty():
		return 0
	var nems: Array = get_nemesis_history()
	var im: Dictionary = data.get_or_add("item_mistakes", {})
	var nlb: Dictionary = data.get_or_add("nemesis_lapses_baseline", {})
	var cleared_cnt: int = 0
	for raw_id in item_ids:
		var cid: String = str(raw_id).strip_edges()
		if cid == "":
			continue
		var cur_lapses: int = get_historical_lapse_count(cid)
		var prev_base: int = maxi(0, int(nlb.get(cid, 0)))
		var touched: bool = false
		if nems.has(cid):
			nems.erase(cid)
			touched = true
		if im.has(cid):
			im.erase(cid)
			touched = true
		if cur_lapses > prev_base:
			nlb[cid] = cur_lapses
			touched = true
		if touched:
			cleared_cnt += 1
	data["nemesis_history"] = nems
	data["item_mistakes"] = im
	data["nemesis_lapses_baseline"] = nlb
	if cleared_cnt > 0:
		save()
	return cleared_cnt


const NEMESIS_DAILY_REWARD_CAP: int = 1


func get_nemesis_reward_claims_today(ref_date_key: String = "") -> int:
	var dkey: String = ref_date_key if ref_date_key != "" else _today_key()
	if str(data.get("nemesis_reward_date", "")) != dkey:
		return 0
	return maxi(0, int(data.get("nemesis_reward_claims_today", 0)))


func can_claim_nemesis_reward(ref_date_key: String = "") -> bool:
	return get_nemesis_reward_claims_today(ref_date_key) < NEMESIS_DAILY_REWARD_CAP


func consume_nemesis_reward_claim(ref_date_key: String = "") -> bool:
	var dkey: String = ref_date_key if ref_date_key != "" else _today_key()
	var cur: int = get_nemesis_reward_claims_today(dkey)
	if cur >= NEMESIS_DAILY_REWARD_CAP:
		return false
	data["nemesis_reward_date"] = dkey
	data["nemesis_reward_claims_today"] = cur + 1
	save()
	return true


func get_due_review_summary(now_ms: int = -1) -> Dictionary:
	var raw_due: Array[Dictionary] = FSRS.get_due_cards(data.get("fsrs_cards", {}), now_ms)
	var due_cards: Array[Dictionary] = []
	var vocab_n: int = 0
	var grammar_n: int = 0
	for c in raw_due:
		var cid: String = str(c.get("id", ""))
		if cid == "":
			continue
		var is_g: bool = DataManager.grammar_by_id.has(cid) or str(c.get("ruleTag", "")).contains("grammar")
		# Exclude stale/removed IDs that cannot be resolved into real flashcards.
		if not is_g and DataManager.get_vocab_by_id(cid).is_empty() and RoguelikeRun.find_entry_by_id(cid).is_empty():
			continue
		if is_g and DataManager.get_grammar_by_id(cid).is_empty():
			continue
		due_cards.append(c)
		if is_g:
			grammar_n += 1
		else:
			vocab_n += 1
	return {
		"total": due_cards.size(),
		"vocab": vocab_n,
		"grammar": grammar_n,
		"nemesis_count": get_nemesis_history().size(),
		"cards": due_cards,
	}


func get_nemesis_liquidation_candidates(max_vocab: int = 12, max_grammar: int = 6, now_ms: int = -1) -> Dictionary:
	var ts: int = now_ms if now_ms >= 0 else int(Time.get_unix_time_from_system() * 1000.0)
	var cards: Dictionary = data.get("fsrs_cards", {})
	var due_set: Dictionary = {}
	for dc in FSRS.get_due_cards(cards, ts):
		due_set[str(dc.get("id", ""))] = true
	var nem_list: Array[String] = get_nemesis_history()
	var nem_set: Dictionary = {}
	for nid in nem_list:
		nem_set[nid] = true

	var candidate_ids: Dictionary = {}
	for nid in nem_list:
		candidate_ids[nid] = true
	for did in due_set.keys():
		candidate_ids[did] = true
	var im = data.get("item_mistakes", {})
	if im is Dictionary:
		for mid in (im as Dictionary).keys():
			if int((im as Dictionary)[mid]) > 0:
				candidate_ids[str(mid)] = true
	# Include legacy cards with pending lapses above baseline even if not yet in nemesis_history.
	for fcid in cards.keys():
		var fcid_s: String = str(fcid)
		if get_item_mistake_count(fcid_s) > 0:
			candidate_ids[fcid_s] = true

	var scored: Array[Dictionary] = []
	for raw_cid in candidate_ids.keys():
		var cid: String = str(raw_cid)
		var is_due: bool = due_set.has(cid)
		var is_nem: bool = nem_set.has(cid)
		var mistakes: int = get_item_mistake_count(cid)
		var is_grammar: bool = DataManager.grammar_by_id.has(cid)
		var due_ts: int = int((cards.get(cid, {}) as Dictionary).get("due", ts)) if cards.has(cid) else ts
		# Priority: due + high mistake > high mistake/nemesis > other due cards
		var score: int = 0
		if is_due and (is_nem or mistakes > 0):
			score = 1000 + mistakes * 20
		elif is_nem or mistakes > 0:
			score = 500 + mistakes * 20
		elif is_due:
			score = 100
		if score <= 0:
			continue
		scored.append({
			"id": cid,
			"score": score,
			"mistakes": mistakes,
			"is_due": is_due,
			"is_nemesis": is_nem,
			"is_grammar": is_grammar,
			"due": due_ts,
		})

	scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["score"]) != int(b["score"]):
			return int(a["score"]) > int(b["score"])
		return int(a["due"]) < int(b["due"])
	)

	var vocab_ids: Array[String] = []
	var grammar_ids: Array[String] = []
	var due_picked: int = 0
	var nem_picked: int = 0
	for sc in scored:
		var cid: String = str(sc["id"])
		if bool(sc["is_grammar"]):
			if grammar_ids.size() < max_grammar:
				grammar_ids.append(cid)
				if bool(sc["is_due"]):
					due_picked += 1
				if bool(sc["is_nemesis"]) or int(sc["mistakes"]) > 0:
					nem_picked += 1
		else:
			if vocab_ids.size() < max_vocab:
				vocab_ids.append(cid)
				if bool(sc["is_due"]):
					due_picked += 1
				if bool(sc["is_nemesis"]) or int(sc["mistakes"]) > 0:
					nem_picked += 1
	return {
		"vocab_ids": vocab_ids,
		"grammar_ids": grammar_ids,
		"total_candidates": scored.size(),
		"due_count": due_picked,
		"nemesis_count": nem_picked,
	}


func review_flashcard(item_id: String, rating: int, is_blind_or_no_hint: bool = false, fallback_entry: Dictionary = {}, now_ms: int = -1, day_key: String = "") -> Dictionary:
	var id_s: String = item_id.strip_edges()
	var r: int = clampi(rating, 1, 4)
	if id_s == "":
		return {"ok": false}
	var cards: Dictionary = data.get_or_add("fsrs_cards", {})
	var is_new_card: bool = not cards.has(id_s)
	var card: Dictionary
	if not is_new_card:
		card = cards[id_s]
	else:
		var kind: String = "grammar" if fallback_entry.has("pattern") or DataManager.grammar_by_id.has(id_s) else "vocab"
		var lv: String = GameConfig.format_level_label(str(fallback_entry.get("level", "N5")))
		var lb: String = str(fallback_entry.get("pattern", fallback_entry.get("surface", id_s)))
		card = FSRS.create_card(id_s, kind, lv, lb, now_ms)
	var use_day: String = day_key if day_key != "" else _today_key()
	var counted_today: bool = _record_learning_on_date(id_s, is_new_card, use_day)
	var updated: Dictionary = FSRS.review_card(card, r, now_ms, is_blind_or_no_hint and r >= 3)
	cards[id_s] = updated
	data["fsrs_cards"] = cards
	if r <= 1:
		record_item_mistake(id_s)
		add_nemesis_history(id_s)
	save()
	return {"ok": true, "card": updated, "counted_today": counted_today, "is_new": is_new_card, "rating": r}


func grant_flashcard_rewards(coins: int, xp: int) -> Dictionary:
	var prev_lv: int = get_level_rank()
	var c_add: int = maxi(0, coins)
	var x_add: int = maxi(0, xp)
	data["coins"] = get_coins() + c_add
	data["xp"] = get_xp() + x_add
	var new_lv: int = get_level_rank()
	data["hero_lv"] = new_lv
	save()
	return {"coins": c_add, "xp": x_add, "leveled_up": new_lv > prev_lv, "new_lv": new_lv}


func lesson_step(uid: String) -> int:
	var value = data.get("lesson_steps", {}).get(uid, 0)
	return int(value) if value is float or value is int else 0


func advance_lesson(uid: String, index: int, item: Dictionary, rating: int) -> bool:
	var id := str(item.get("id", ""))
	if id.is_empty() or lesson_step(uid) != index or index < 0 or rating not in [1, 2, 3]:
		return false
	var cards: Dictionary = data.get_or_add("fsrs_cards", {})
	var fresh := not cards.has(id)
	if fresh:
		var kind := "grammar" if item.has("pattern") else "vocab"
		var label := str(item.get("pattern", item.get("surface", id)))
		var card := FSRS.create_card(id, kind, str(item.get("level", "KANA")), label)
		cards[id] = FSRS.review_card(card, rating)
	record_learning(id, fresh)
	data.get_or_add("lesson_steps", {})[uid] = index + 1
	_mark_dirty()
	return true


func finish_lesson(uid: String, count: int) -> bool:
	if count <= 0 or lesson_step(uid) != count:
		return false
	data.lesson_steps[uid] = -1
	save()
	return true


func consume_dawn(uid: String) -> bool:
	if lesson_step(uid) != -1:
		return false
	data.lesson_steps.erase(uid)
	save()
	return true


func record_answer(item_id: String, rule_tag: String, level: String, label: String, correct: bool, is_blind_or_no_hint: bool = false, error_reason: String = "", used_hint_or_furigana: bool = false, used_skill_eliminate: bool = false, retry_count: int = 0, response_time_sec: float = -1.0) -> void:
	var friendly_lv: String = GameConfig.format_level_label(level)
	if correct:
		data["total_correct"] = int(data.get("total_correct", 0)) + 1
		record_daily_metric("correct_today", 1, false)
	else:
		data["total_wrong"] = int(data.get("total_wrong", 0)) + 1
		var mistakes: Dictionary = data.get("mistake_counts", {})
		mistakes[rule_tag] = int(mistakes.get(rule_tag, 0)) + 1
		data["mistake_counts"] = mistakes
		record_item_mistake(item_id)
		if error_reason != "":
			var et: Dictionary = data.get("error_tags", {})
			et[error_reason] = int(et.get(error_reason, 0)) + 1
			data["error_tags"] = et

	var cards: Dictionary = data.get("fsrs_cards", {})
	var card: Dictionary = cards.get(item_id, FSRS.create_card(item_id, rule_tag, friendly_lv, label))
	if label != "":
		card["label"] = label
	var rating: int = 1
	if correct:
		if not used_hint_or_furigana and not used_skill_eliminate and retry_count <= 0 and is_blind_or_no_hint and (response_time_sec < 0.0 or response_time_sec <= 1.80):
			rating = 4
		elif used_hint_or_furigana or used_skill_eliminate or retry_count > 0 or (response_time_sec >= 0.0 and response_time_sec > 4.0):
			rating = 2
		else:
			rating = 3
	record_learning(item_id, not cards.has(item_id))
	cards[item_id] = FSRS.review_card(card, rating, -1, is_blind_or_no_hint and rating >= 3)
	data["fsrs_cards"] = cards
	_mark_dirty()


func get_due_review_cards() -> Array[Dictionary]:
	return FSRS.get_due_cards(data.get("fsrs_cards", {}))


func review_fsrs_card(item_id: String, rating: int) -> void:
	var cards: Dictionary = data.get("fsrs_cards", {})
	if cards.has(item_id):
		record_learning(item_id, false)
		cards[item_id] = FSRS.review_card(cards[item_id], rating)
		data["fsrs_cards"] = cards
		save()


func get_weak_tags_sorted() -> Array[Dictionary]:
	var mistakes: Dictionary = data.get("mistake_counts", {})
	var arr: Array[Dictionary] = []
	for k in mistakes.keys():
		arr.append({"tag": str(k), "count": int(mistakes[k])})
	arr.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["count"]) > int(b["count"])
	)
	return arr


func launch_stage(stage: Dictionary, battle_mode: String = "campaign") -> void:
	current_stage = stage
	current_battle_mode = battle_mode
	SceneTransition.go_to("res://scenes/DungeonBattleScene.tscn")


func launch_tower_floor(floor_num: int) -> void:
	current_tower_floor = maxi(1, floor_num)
	current_battle_mode = "tower"
	var lv: String = "N5"
	if floor_num >= 16: lv = "N1"
	elif floor_num >= 11: lv = "N2"
	elif floor_num >= 7: lv = "N3"
	elif floor_num >= 4: lv = "N4"
	var tower_id: String = "tower_%s" % lv.to_lower()
	RoguelikeRun.start_new_run(tower_id)
	SceneTransition.go_to("res://scenes/RunMapScene.tscn")


# --- V6.0 Schema v5 Four-Tier Curriculum Progression ---

func get_current_tier() -> String:
	var ct: String = str(data.get("current_tier", "n5")).to_lower()
	return ct if ct in TIER_ORDER else "n5"


func set_current_tier(tier_id: String) -> void:
	var tid: String = tier_id.to_lower()
	if tid in TIER_ORDER:
		data["current_tier"] = tid
		var uids: Array[String] = DataManager.get_tier_unit_ids(tid)
		var cur_u: Dictionary = DataManager.get_unit(get_current_unit_id())
		if str(cur_u.get("tier", "")) != tid and not uids.is_empty():
			data["current_unit_id"] = uids[0]
		save()


func get_current_unit_id() -> String:
	var uid: String = str(data.get("current_unit_id", "n5-u01"))
	if not DataManager.get_unit(uid).is_empty():
		return uid
	var fallback_ids: Array[String] = DataManager.get_tier_unit_ids(get_current_tier())
	return fallback_ids[0] if not fallback_ids.is_empty() else "n5-u01"


func set_current_unit_id(unit_id: String) -> void:
	var u: Dictionary = DataManager.get_unit(unit_id)
	if u.is_empty():
		return
	data["current_unit_id"] = unit_id
	data["current_tier"] = str(u.get("tier", get_current_tier()))
	save()


func get_unit_progress(unit_id: String) -> Dictionary:
	var up: Dictionary = data.get("unit_progress", {})
	var raw = up.get(unit_id, {})
	if raw is Dictionary:
		return {
			"stars": int((raw as Dictionary).get("stars", 0)),
			"clears": int((raw as Dictionary).get("clears", 0)),
			"best_acc": float((raw as Dictionary).get("best_acc", 0.0)),
			"last_day": str((raw as Dictionary).get("last_day", "")),
		}
	return {"stars": 0, "clears": 0, "best_acc": 0.0, "last_day": ""}


func get_unit_stars(unit_id: String) -> int:
	return int(get_unit_progress(unit_id).get("stars", 0))


func get_entry_fsrs_tier(item_id: String) -> int:
	var cards: Dictionary = data.get("fsrs_cards", {})
	if not cards.has(item_id):
		return 0
	var c: Dictionary = cards[item_id]
	var t: int = int(c.get("mastery_tier", FSRS.compute_mastery_tier(c)))
	if t >= 2 or int(c.get("reps", 0)) >= 2:
		return maxi(2, t)
	return maxi(1, t)


func is_tier_promoted(tier_id: String) -> bool:
	var tp: Dictionary = data.get("tier_promoted", {})
	return bool(tp.get(tier_id.to_lower(), false))


func is_tier_skipped(tier_id: String) -> bool:
	var ts: Dictionary = data.get("tier_skipped", {})
	return bool(ts.get(tier_id.to_lower(), false))


func is_tier_unlocked(tier_id: String) -> bool:
	var tid: String = tier_id.to_lower()
	if tid in ["kana", "n5"]:
		return true
	var idx: int = TIER_ORDER.find(tid)
	if idx < 0:
		return false
	if is_tier_skipped(tid) or is_tier_promoted(tid):
		return true
	# Check if any higher tier is already unlocked via skip exam
	for h in range(idx + 1, TIER_ORDER.size()):
		if is_tier_skipped(TIER_ORDER[h]) or is_tier_promoted(TIER_ORDER[h]):
			return true
	return is_tier_promoted(TIER_ORDER[idx - 1])


func is_unit_unlocked(unit_id: String) -> bool:
	var u: Dictionary = DataManager.get_unit(unit_id)
	if u.is_empty():
		return false
	var tid: String = str(u.get("tier", ""))
	if not is_tier_unlocked(tid):
		return false
	# Free-select all units once tier is promoted or skip-unlocked!
	if is_tier_promoted(tid) or is_tier_skipped(tid):
		return true
	var ids: Array[String] = DataManager.get_tier_unit_ids(tid)
	var idx: int = ids.find(unit_id)
	if idx <= 0:
		return true
	return get_unit_stars(ids[idx - 1]) >= 1


func is_promotion_exam_unlocked(tier_id: String) -> bool:
	var tid: String = tier_id.to_lower()
	if not is_tier_unlocked(tid):
		return false
	var ids: Array[String] = DataManager.get_tier_unit_ids(tid)
	if ids.is_empty():
		return false
	var need: int = maxi(1, int(ceil(float(ids.size()) * 0.70)))
	var cleared: int = 0
	for uid in ids:
		if get_unit_stars(uid) >= 1:
			cleared += 1
	return cleared >= need


func get_tier_summary(tier_id: String) -> Dictionary:
	var tid: String = tier_id.to_lower()
	var t: Dictionary = DataManager.get_tier(tid)
	var ids: Array[String] = DataManager.get_tier_unit_ids(tid)
	var cleared: int = 0
	var total_stars: int = 0
	var seen_vocab: Dictionary = {}
	var mastered_words: int = 0
	for uid in ids:
		var st: int = get_unit_stars(uid)
		if st >= 1:
			cleared += 1
		total_stars += st
		var u: Dictionary = DataManager.get_unit(uid)
		for raw_vid in u.get("vocab_ids", []):
			var vid: String = str(raw_vid)
			if not seen_vocab.has(vid):
				seen_vocab[vid] = true
				if get_entry_fsrs_tier(vid) >= 2:
					mastered_words += 1
	var total_units: int = ids.size()
	var need_units: int = maxi(1, int(ceil(float(total_units) * 0.70)))
	return {
		"tier_id": tid,
		"title": str(t.get("title", tid.to_upper())),
		"short_label": str(t.get("short_label", tid.to_upper())),
		"color": str(t.get("color", "#2E8B57")),
		"cleared_units": cleared,
		"total_units": total_units,
		"stars": total_stars,
		"max_stars": total_units * 3,
		"mastered_words": mastered_words,
		"total_words": seen_vocab.size(),
		"exam_need_units": need_units,
		"exam_unlocked": cleared >= need_units,
		"promoted": is_tier_promoted(tid),
		"skipped": is_tier_skipped(tid),
		"unlocked": is_tier_unlocked(tid),
	}


func record_unit_clear(unit_id: String, acc: float, hide_furi_clear: bool = false) -> Dictionary:
	var u: Dictionary = DataManager.get_unit(unit_id)
	if u.is_empty():
		return {"prev_stars": 0, "new_stars": 0, "next_unit_id": ""}
	var today: String = _today_key()
	var prev: Dictionary = get_unit_progress(unit_id)
	var prev_stars: int = int(prev["stars"])
	var prev_day: String = str(prev["last_day"])
	var clears: int = int(prev["clears"]) + 1
	var best_acc: float = maxf(float(prev["best_acc"]), acc)

	var earned_stars: int = 0
	if acc >= 0.65:
		earned_stars = 1
	if acc >= 0.80:
		earned_stars = 2
	var v_ids: Array = u.get("vocab_ids", [])
	var mastered_in_unit: int = 0
	for rv in v_ids:
		if get_entry_fsrs_tier(str(rv)) >= 2:
			mastered_in_unit += 1
	var unit_mastery_ratio: float = (float(mastered_in_unit) / float(maxi(1, v_ids.size()))) if not v_ids.is_empty() else 0.0
	if acc >= 0.90 and unit_mastery_ratio >= 0.80:
		earned_stars = 3

	var new_stars: int = maxi(prev_stars, earned_stars)
	var up: Dictionary = data.get("unit_progress", {})
	up[unit_id] = {
		"stars": new_stars,
		"clears": clears,
		"best_acc": best_acc,
		"last_day": today,
	}
	data["unit_progress"] = up

	# Advance current_unit_id to the next unit in the tier automatically
	var next_uid: String = DataManager.get_next_unit_id(unit_id)
	if next_uid != "" and get_current_unit_id() == unit_id:
		data["current_unit_id"] = next_uid
		data["current_tier"] = str(u.get("tier", get_current_tier()))
	save()

	var tsum: Dictionary = get_tier_summary(str(u.get("tier", "n5")))
	return {
		"unit_id": unit_id,
		"prev_stars": prev_stars,
		"new_stars": new_stars,
		"earned_stars": earned_stars,
		"next_unit_id": next_uid,
		"cleared_units": int(tsum["cleared_units"]),
		"total_units": int(tsum["total_units"]),
		"tier_title": str(tsum["title"]),
		"acc": acc,
	}


func mark_tier_promoted(tier_id: String) -> void:
	var tid: String = tier_id.to_lower()
	if not (tid in TIER_ORDER):
		return
	var tp: Dictionary = data.get("tier_promoted", {})
	tp[tid] = true
	data["tier_promoted"] = tp
	save()


func grant_skip_unlock(target_tier: String) -> void:
	var tid: String = target_tier.to_lower()
	var idx: int = TIER_ORDER.find(tid)
	if idx < 0:
		return
	var tp: Dictionary = data.get("tier_promoted", {})
	var ts: Dictionary = data.get("tier_skipped", {})
	for i in range(1, idx):
		tp[TIER_ORDER[i]] = true
		ts[TIER_ORDER[i]] = true
	if idx == 1:
		tp["kana"] = true
	ts[tid] = true
	data["tier_promoted"] = tp
	data["tier_skipped"] = ts
	data["current_tier"] = tid
	var uids: Array[String] = DataManager.get_tier_unit_ids(tid)
	if not uids.is_empty():
		data["current_unit_id"] = uids[0]
	save()
