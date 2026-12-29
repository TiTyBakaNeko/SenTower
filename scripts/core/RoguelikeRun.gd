extends Node

## Autoload V5.1: Roguelike 8-Floor Run Engine, 12-Item Locked Learning Pool, Nemesis Re-Queue & 5 Fast Question Types.

const BASE_ANSWER_TIME: float = 4.5
const BASE_FLASH_RATIO: float = 0.40
const POOL_SIZE: int = 12
const TOTAL_FLOORS: int = 8
const MAX_HERO_SHIELD: int = 10
const MAX_CARRY_SHIELD: int = 3
const UNBROKEN_DMG_MULT: float = 0.72
const ENDLESS_BASE_ATK: int = 22

const TOWERS: Array[Dictionary] = [
	{
		"id": "tower_kana",
		"title": "假名道场",
		"subtitle": "零基础 · 五十音与东京音调入门",
		"level": "KANA",
		"badge": "入门",
		"color": "#2B7DC4",
		"bg": "res://assets/art/bg_kana_valley.png",
		"icon_enemy": "res://assets/art/enemy_kana_fox.png",
		"enemies": ["fox", "lantern"],
		"elite": "tengu",
		"boss": "boss_tengu",
		"hp_scale": 0.84,
		"atk_dmg": 14,
		"shard_base": 35,
	},
	{
		"id": "tower_n5",
		"title": "N5 初心塔",
		"subtitle": "高频日常词 · 助词与基础短句",
		"level": "N5",
		"badge": "N5",
		"color": "#2E8B57",
		"bg": "res://assets/art/bg_sakura_road.png",
		"icon_enemy": "res://assets/art/enemy_lantern_wisp.png",
		"enemies": ["fox", "lantern", "samurai"],
		"elite": "tengu",
		"boss": "boss_shuten",
		"hp_scale": 0.90,
		"atk_dmg": 16,
		"shard_base": 45,
	},
	{
		"id": "tower_n4",
		"title": "N4 进阶塔",
		"subtitle": "核心动词 · 实用生活语法连斩",
		"level": "N4",
		"badge": "N4",
		"color": "#2A8F85",
		"bg": "res://assets/art/bg_academy_tower.png",
		"icon_enemy": "res://assets/art/enemy_verb_samurai.png",
		"enemies": ["samurai", "tengu", "lantern"],
		"elite": "raijin",
		"boss": "boss_orochi",
		"hp_scale": 0.96,
		"atk_dmg": 28,
		"shard_base": 55,
	},
	{
		"id": "tower_n3",
		"title": "N3 桥梁塔",
		"subtitle": "语境语法 · 进阶词海与表达辨析",
		"level": "N3",
		"badge": "N3",
		"color": "#D9901E",
		"bg": "res://assets/art/bg_tokyo_dusk.png",
		"icon_enemy": "res://assets/v35/enemy_yukionna.png",
		"enemies": ["tengu", "spirit", "fan_maiden"],
		"elite": "yukionna",
		"boss": "boss_tamamo",
		"hp_scale": 1.04,
		"atk_dmg": 44,
		"shard_base": 68,
	},
	{
		"id": "tower_n2",
		"title": "N2 实战塔",
		"subtitle": "报刊高频词 · 敬语交涉与长句",
		"level": "N2",
		"badge": "N2",
		"color": "#7A49B8",
		"bg": "res://assets/art/bg_ink_library.png",
		"icon_enemy": "res://assets/v35/enemy_ink_dragon.png",
		"enemies": ["spirit", "fan_maiden", "yukionna"],
		"elite": "ink_drake",
		"boss": "boss_takemikazuchi",
		"hp_scale": 1.10,
		"atk_dmg": 54,
		"shard_base": 82,
	},
	{
		"id": "tower_n1",
		"title": "N1 终极深渊",
		"subtitle": "书面词海 · 高难语境与极限一闪",
		"level": "N1",
		"badge": "N1",
		"color": "#C93B37",
		"bg": "res://assets/art/bg_kyoto_sanctum.png",
		"icon_enemy": "res://assets/art/boss_shogun.png",
		"enemies": ["spirit", "raijin", "yukionna"],
		"elite": "ink_drake",
		"boss": "boss_tsukuyomi",
		"hp_scale": 1.16,
		"atk_dmg": 62,
		"shard_base": 100,
	},
	{
		"id": "tower_revenge",
		"title": "生词复仇塔",
		"subtitle": "优先抽取我的收藏生词与历史错题",
		"level": "REVENGE",
		"badge": "复仇",
		"color": "#D64541",
		"bg": "res://assets/art/bg_endless_tower.png",
		"icon_enemy": "res://assets/art/enemy_fan_maiden.png",
		"enemies": ["lantern", "samurai", "tengu", "fan_maiden"],
		"elite": "ink_dragon",
		"boss": "boss_tsukuyomi",
		"hp_scale": 0.98,
		"atk_dmg": 30,
		"shard_base": 75,
	},
]

# Curated natural chunk-builder sentences (3-4 clean chunks, verified Japanese & Chinese)
const CHUNK_SENTENCES: Array[Dictionary] = [
	{"id": "chk-k1", "level": "KANA", "zh": "早上好，今天天气真好。", "chunks": ["おはよう、", "今日は", "いい天気", "ですね。"], "reading": "きょうはいいてんきですね"},
	{"id": "chk-k2", "level": "KANA", "zh": "这是我的雨伞。", "chunks": ["これは", "私の", "傘", "です。"], "reading": "これはわたしのかさです"},
	{"id": "chk-k3", "level": "KANA", "zh": "非常感谢你的帮助。", "chunks": ["本当に", "ありがとう", "ございます。"], "reading": "ほんとうにありがとうございます"},
	{"id": "chk-51", "level": "N5", "zh": "我每天乘电车去学校。", "chunks": ["毎日", "電車で", "学校へ", "行きます。"], "reading": "まいにちでんしゃでがっこうへいきます"},
	{"id": "chk-52", "level": "N5", "zh": "我想吃好吃的拉面。", "chunks": ["おいしい", "ラーメンを", "食べたい", "です。"], "reading": "おいしいらーめんをたべたいです"},
	{"id": "chk-53", "level": "N5", "zh": "桌子上有一本书。", "chunks": ["机の上に", "本が", "一冊", "あります。"], "reading": "つくえのうえにほんがいっさつあります"},
	{"id": "chk-54", "level": "N5", "zh": "周末和朋友看电影了。", "chunks": ["週末に", "友達と", "映画を", "見ました。"], "reading": "しゅうまつにともだちとえいがをみました"},
	{"id": "chk-41", "level": "N4", "zh": "下雨之前还是带伞吧。", "chunks": ["雨が", "降る前に", "傘を", "持って行こう。"], "reading": "あめがふるまえにかさをもっていこう"},
	{"id": "chk-42", "level": "N4", "zh": "我想试着学做日本料理。", "chunks": ["日本料理を", "作って", "みたい", "です。"], "reading": "にほんりょうりをつくってみたいです"},
	{"id": "chk-43", "level": "N4", "zh": "因为感冒所以请假了。", "chunks": ["風邪を", "ひいたので", "会社を", "休みました。"], "reading": "かぜをひいたのでかいしゃをやすみました"},
	{"id": "chk-31", "level": "N3", "zh": "趁着还记得赶紧记下来。", "chunks": ["忘れない", "うちに", "メモを", "取っておく。"], "reading": "わすれないうちにめもをとっておく"},
	{"id": "chk-32", "level": "N3", "zh": "比起坐公交电车更快。", "chunks": ["バスより", "電車の", "方が", "早いです。"], "reading": "ばすよりでんしゃのほうがはやいです"},
	{"id": "chk-33", "level": "N3", "zh": "多亏大家的帮忙才成功。", "chunks": ["みんなの", "おかげで", "無事に", "成功した。"], "reading": "みんなのおかげでぶじにせいこうした"},
	{"id": "chk-21", "level": "N2", "zh": "考虑到安全还是取消活动。", "chunks": ["安全を", "考慮して", "イベントを", "中止した。"], "reading": "あんぜんをこうりょしていべんとをちゅうしした"},
	{"id": "chk-22", "level": "N2", "zh": "既然决定了就坚持到底。", "chunks": ["決めた", "からには", "最後まで", "やり抜く。"], "reading": "きめたからにはさいごまでやりぬく"},
	{"id": "chk-23", "level": "N2", "zh": "不仅价格便宜质量也很好。", "chunks": ["安い", "ばかりでなく", "品質も", "優れている。"], "reading": "やすいばかりでなくひんしつもすぐれている"},
	{"id": "chk-11", "level": "N1", "zh": "尽管困难重重仍不放弃。", "chunks": ["困難に", "もかかわらず", "諦めずに", "挑み続ける。"], "reading": "こんなんにもかかわらずあきらめずにいどみつづける"},
	{"id": "chk-12", "level": "N1", "zh": "除了亲自确认别无他法。", "chunks": ["自分で", "確認する", "ほか", "ない。"], "reading": "じぶんでかくにんするほかない"},
	{"id": "chk-13", "level": "N1", "zh": "不得不接受这个结果。", "chunks": ["この結果を", "受け入れ", "ざるを", "得ない。"], "reading": "このけっかをうけいれざるをえない"},
]

# Run State
var active: bool = false
var run_finished: bool = false
var run_cleared: bool = false
var run_seed: int = 0
var tower_id: String = "tower_n5"
var is_revenge_rematch: bool = false
var run_mode: String = "normal" # normal | endless | daily | unit | promotion | skip
var dawn_hits := 0
var active_unit_id: String = ""
var active_unit_tier: String = ""
var active_unit_grammar_ids: Array[String] = []
var active_unit_drill_ids: Array[String] = []
var exam_target_tier: String = ""
var last_unit_clear_result: Dictionary = {}
var last_exam_result: Dictionary = {}
var nemesis_cleared_ids: Array[String] = []
var nemesis_failed_ids: Array[String] = []
var nemesis_boss_used_fallback: bool = false
var last_nemesis_result: Dictionary = {}
var _used_grammar_ids: Array[String] = []
var selected_class_id: String = "flash"
var class_crit_bonus: float = 0.0
var class_flash_mult_bonus: float = 0.0
var class_time_bonus: float = 0.0
var daily_date_str: String = ""
var daily_affix: Dictionary = {}
var endless_max_hit: int = 0
var max_single_hit: int = 0

# V5.1 Hades Synergy, Active Ultimate, Pacing & Cursed Relic Runtime State
var ultimate_charge: float = 0.0 # 0.0 .. 100.0
var ult_frost_freeze_remaining: int = 0
var ult_revenge_next_mult: float = 1.0
var ult_revenge_nemesis_execute: bool = false
var revenge_t2_buff_active: bool = false
var revenge_t4_used_this_run: bool = false
var frost_t2_correct_counter: int = 0
var frost_shield_used_this_combat: int = 0
var sakura_shield_used_this_combat: bool = false
var zanshin_regular_tick: int = 0
var bounty_flash_kills: int = 0
var blood_scroll_kills: int = 0
var current_audio_clip_dur: float = 1.50
var event_ambush_active: bool = false

# Boss Phase 2 Domain State (per combat encounter)
var phase2_active: bool = false
var phase2_domain_id: String = ""
var phase2_domain_name: String = ""
var phase2_domain_short: String = ""
var phase2_domain_desc: String = ""
var phase2_barrier_broken: bool = false
var phase2_q_counter: int = 0

const ENDLESS_BOSS_ROTATION: Array[String] = [
	"boss_tengu", "boss_shuten", "boss_orochi", "boss_tamamo", "boss_takemikazuchi", "boss_tsukuyomi"
]

var hero_hp: int = 100
var hero_max_hp: int = 100
var hero_shield: int = 0
var hero_gold: int = 50
var atk_bonus_pct: float = 0.0
var crit_bonus_pct: float = 0.0
var bonus_floor_shield: int = 0
var carry_shield: int = 0
var free_rerolls: int = 1
var reroll_cost: int = 25

var current_floor: int = 0 # 0..7
var current_node_id: String = ""
var current_node_type: String = "normal" # normal | elite | campfire | shop | event | boss
var current_event_id: String = ""
var used_event_ids: Array[String] = []
var event_ambush_pending: bool = false
var visited_nodes: Array[String] = []
var map_floors: Array = [] # Array[Array[Dictionary]]

var run_pool: Array[Dictionary] = []
var last_item_id: String = ""
var _used_cloze_ids: Array[String] = []
var _used_chunk_ids: Array[String] = []
var blessings: Dictionary = {} # bid -> stacks
var relics: Array[String] = []
var upgraded_blessing_bonus: float = 0.0

# Combat Stats (per run)
var combo: int = 0
var max_combo: int = 0
var flash_streak: int = 0
var wrath_stacks: int = 0
var total_answered: int = 0
var total_correct: int = 0
var total_wrong: int = 0
var total_flashes: int = 0
var kills: int = 0
var last_earned_shards: int = 0
var last_earned_xp: int = 0
var shop_stock: Array[Dictionary] = []
var last_dropped_relic: Dictionary = {}

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


static func get_tower(tid: String) -> Dictionary:
	for t in TOWERS:
		if str(t["id"]) == tid:
			return t
	return TOWERS[1]


func get_current_tower() -> Dictionary:
	return get_tower(tower_id)


func start_new_run(tid: String, custom_pool: Array = [], seed_val: int = -1, mode: String = "normal", daily_date: String = "") -> void:
	dawn_hits = 0
	DataManager.load_all()
	VoicePlayer.stop()
	tower_id = tid
	var tower: Dictionary = get_tower(tid)
	is_revenge_rematch = not custom_pool.is_empty()
	run_mode = mode
	daily_date_str = daily_date if daily_date != "" else (Time.get_date_string_from_system() if mode == "daily" else "")
	daily_affix = ClassCatalog.get_daily_affix(daily_date_str) if mode == "daily" else {}
	endless_max_hit = 0
	max_single_hit = 0
	ultimate_charge = 0.0
	ult_frost_freeze_remaining = 0
	ult_revenge_next_mult = 1.0
	ult_revenge_nemesis_execute = false
	revenge_t2_buff_active = false
	revenge_t4_used_this_run = false
	frost_t2_correct_counter = 0
	frost_shield_used_this_combat = 0
	sakura_shield_used_this_combat = false
	zanshin_regular_tick = 0
	bounty_flash_kills = 0
	blood_scroll_kills = 0
	current_audio_clip_dur = 1.50
	event_ambush_active = false
	reset_boss_phase2()

	if seed_val >= 0:
		run_seed = seed_val
	else:
		run_seed = int(Time.get_unix_time_from_system() * 1000.0) % 2147483000
	_rng.seed = run_seed

	# V5.1 P0-3 & P0-9: Pure roguelike baseline + balanced starter class blessings & micro-passives
	selected_class_id = SaveManager.get_selected_class_id()
	var cdef: Dictionary = ClassCatalog.get_class_def(selected_class_id)
	class_crit_bonus = float(cdef.get("crit_bonus", 0.0))
	class_flash_mult_bonus = float(cdef.get("flash_mult_bonus", 0.0))
	class_time_bonus = float(cdef.get("time_bonus", 0.0))

	var hs: Dictionary = SaveManager.get_roguelike_base_stats()
	hero_max_hp = int(hs.get("max_hp", 132)) + int(cdef.get("hp_bonus", 0))
	hero_hp = hero_max_hp
	hero_gold = 15
	atk_bonus_pct = float(cdef.get("atk_bonus_pct", 0.0)) + float(daily_affix.get("atk_bonus_pct", 0.0))
	crit_bonus_pct = float(daily_affix.get("crit_bonus", 0.0))
	bonus_floor_shield = int(daily_affix.get("start_shield", 0))
	carry_shield = 0
	free_rerolls = 1 + int(hs.get("free_rerolls", 0)) + int(daily_affix.get("bonus_rerolls", 0))
	reroll_cost = 25

	current_floor = 0
	current_node_id = ""
	current_node_type = "normal"
	current_event_id = ""
	used_event_ids.clear()
	event_ambush_pending = false
	visited_nodes.clear()
	blessings.clear()
	relics.clear()
	upgraded_blessing_bonus = 0.0
	shop_stock.clear()
	last_dropped_relic.clear()
	_used_cloze_ids.clear()
	_used_chunk_ids.clear()
	_used_grammar_ids.clear()
	if not (mode in ["unit", "promotion", "skip", "nemesis_boss"]):
		active_unit_id = ""
		active_unit_tier = ""
		active_unit_grammar_ids.clear()
		exam_target_tier = ""
	last_unit_clear_result.clear()
	last_exam_result.clear()
	nemesis_cleared_ids.clear()
	nemesis_failed_ids.clear()
	nemesis_boss_used_fallback = false
	last_nemesis_result.clear()

	for s_bid in cdef.get("start_blessings", []):
		apply_blessing(str(s_bid))

	# Initial run-start shield = permanent talent start_shield (only first battle) + floor_shield
	hero_shield = mini(MAX_HERO_SHIELD, int(hs.get("start_shield", 0)) + get_floor_start_shield())

	combo = 0
	max_combo = 0
	flash_streak = 0
	wrath_stacks = 0
	total_answered = 0
	total_correct = 0
	total_wrong = 0
	total_flashes = 0
	kills = 0
	last_earned_shards = 0
	last_earned_xp = 0
	last_item_id = ""
	run_finished = false
	run_cleared = false
	active = true

	run_pool = _build_run_pool(tower, custom_pool)
	map_floors = generate_branch_map(run_seed + 137)


func start_endless_run(tier_tower_id: String = "tower_n3", seed_val: int = -1) -> void:
	start_new_run(tier_tower_id, [], seed_val, "endless")
	current_floor = 0
	current_node_type = "normal"
	var hs: Dictionary = SaveManager.get_roguelike_base_stats()
	hero_shield = mini(MAX_HERO_SHIELD, maxi(hero_shield, int(hs.get("start_shield", 0)) + get_floor_start_shield()))
	frost_shield_used_this_combat = 0
	sakura_shield_used_this_combat = false


func advance_endless_floor() -> String:
	current_floor += 1
	var floor_1based: int = current_floor + 1
	reset_boss_phase2()
	if floor_1based % 4 == 0:
		current_node_type = "boss"
	elif floor_1based % 2 == 0:
		current_node_type = "elite"
	else:
		current_node_type = "normal"
	hero_shield = mini(MAX_HERO_SHIELD, maxi(hero_shield, get_floor_start_shield() + carry_shield))
	carry_shield = 0
	combo = 0
	flash_streak = 0
	wrath_stacks = 0
	revenge_t2_buff_active = false
	ult_frost_freeze_remaining = 0
	ult_revenge_next_mult = 1.0
	ult_revenge_nemesis_execute = false
	frost_shield_used_this_combat = 0
	sakura_shield_used_this_combat = false
	return current_node_type


func get_endless_boss_key(floor_1based: int = -1) -> String:
	var f1: int = floor_1based if floor_1based > 0 else (current_floor + 1)
	var idx: int = maxi(0, int(floor(float(f1) / 4.0)) - 1) % ENDLESS_BOSS_ROTATION.size()
	return ENDLESS_BOSS_ROTATION[idx]


func start_daily_run(date_str: String = "") -> void:
	var dstr: String = date_str if date_str != "" else Time.get_date_string_from_system()
	var seed_val: int = ClassCatalog.compute_daily_seed(dstr)
	var tid: String = ClassCatalog.get_daily_tower_id(dstr)
	start_new_run(tid, [], seed_val, "daily", dstr)


# --- V6.0 Four-Tier Curriculum Engine (Unit Run + Spiral Review + Promotion/Skip Exams) ---

func _tier_to_tower_id(tier_id: String) -> String:
	var tid: String = tier_id.to_lower()
	match tid:
		"kana": return "tower_kana"
		"n4": return "tower_n4"
		"n3": return "tower_n3"
		"n2": return "tower_n2"
		"n1": return "tower_n1"
		_: return "tower_n5"


func get_active_run_label() -> String:
	if run_mode == "unit" and active_unit_id != "":
		var u: Dictionary = DataManager.get_unit(active_unit_id)
		var tier_lbl: String = "假名" if active_unit_tier == "kana" else active_unit_tier.to_upper()
		return "%s 第 %02d 课" % [tier_lbl, int(u.get("order", 1))]
	if run_mode == "promotion" and exam_target_tier != "":
		var tl: String = "假名" if exam_target_tier == "kana" else exam_target_tier.to_upper()
		return "%s 结业大考" % tl
	if run_mode == "skip" and exam_target_tier != "":
		var tl2: String = "假名" if exam_target_tier == "kana" else exam_target_tier.to_upper()
		return "%s 跳级考核" % tl2
	if run_mode == "nemesis_boss":
		return "宿敌清算"
	if run_mode == "endless":
		return "无尽深渊"
	if run_mode == "daily":
		return "每日试炼"
	return str(get_current_tower().get("title", "试炼塔"))


func start_unit_run(unit_id: String, seed_val: int = -1) -> void:
	DataManager.load_all()
	var u: Dictionary = DataManager.get_unit(unit_id)
	if u.is_empty():
		start_new_run("tower_n5", [], seed_val)
		return
	var tier_id: String = str(u.get("tier", "n5")).to_lower()
	var mapped_tower: String = _tier_to_tower_id(tier_id)
	SaveManager.set_current_tier(tier_id)
	SaveManager.set_current_unit_id(unit_id)

	active_unit_id = unit_id
	active_unit_tier = tier_id
	exam_target_tier = ""
	active_unit_grammar_ids.clear()
	active_unit_drill_ids.clear()
	for rv_g in u.get("grammar_ids", []):
		active_unit_grammar_ids.append(str(rv_g))
	for rv_d in u.get("drill_ids", []):
		active_unit_drill_ids.append(str(rv_d))

	var unit_pool: Array[Dictionary] = _build_unit_spiral_pool(u, seed_val)
	start_new_run(mapped_tower, unit_pool, seed_val, "unit")
	if SaveManager.consume_dawn(unit_id):
		dawn_hits = 3
	# Keep full custom spiral pool size (12 words) and exact grammar injection
	active_unit_id = unit_id
	active_unit_tier = tier_id
	active_unit_grammar_ids.clear()
	active_unit_drill_ids.clear()
	for rv_g2 in u.get("grammar_ids", []):
		active_unit_grammar_ids.append(str(rv_g2))
	for rv_d2 in u.get("drill_ids", []):
		active_unit_drill_ids.append(str(rv_d2))


func _unit_drill_pool(kind: String, level: String) -> Array[Dictionary]:
	if active_unit_drill_ids.is_empty():
		return []
	var source: Array[Dictionary] = DataManager.get_roguelike_cloze_for_level(level) if kind == "cloze" else DataManager.get_roguelike_chunks_for_level(level)
	var out: Array[Dictionary] = []
	for d in source:
		if active_unit_drill_ids.has(str(d.get("id", ""))):
			out.append(d)
	return out


func _build_unit_spiral_pool(unit: Dictionary, seed_val: int = -1) -> Array[Dictionary]:
	var lrng := RandomNumberGenerator.new()
	if seed_val >= 0:
		lrng.seed = seed_val + 911
	else:
		lrng.randomize()

	var tier_id: String = str(unit.get("tier", "n5")).to_lower()
	var uid: String = str(unit.get("id", ""))
	var u_prog: Dictionary = SaveManager.get_unit_progress(uid)
	var clears: int = int(u_prog.get("clears", 0))

	# 1) Build current lesson entries split by FSRS mastery (<2 priority new words vs >=2 mastered)
	var cur_unmastered: Array[Dictionary] = []
	var cur_mastered: Array[Dictionary] = []
	var seen_ids: Dictionary = {}
	for raw_id in unit.get("vocab_ids", []):
		var eid: String = str(raw_id)
		if seen_ids.has(eid):
			continue
		var entry: Dictionary = find_entry_by_id(eid)
		if entry.is_empty():
			continue
		var norm := _normalize_pool_entry(entry)
		norm["is_review"] = false
		norm["is_nemesis"] = SaveManager.get_nemesis_history().has(eid)
		seen_ids[eid] = true
		if SaveManager.get_entry_fsrs_tier(eid) >= 2:
			cur_mastered.append(norm)
		else:
			cur_unmastered.append(norm)

	# Rotate second half on repeat clears so 2 runs cover all ~24 words in a lesson!
	if clears > 0 and cur_unmastered.size() > 10:
		var shift: int = mini(12, cur_unmastered.size() / 2) * (clears % 2)
		if shift > 0:
			var rot: Array[Dictionary] = []
			for i in range(cur_unmastered.size()):
				rot.append(cur_unmastered[(i + shift) % cur_unmastered.size()])
			cur_unmastered = rot

	# 2) Build 30% spiral review candidates from previous units in this tier
	var prev_units: Array[String] = DataManager.get_prev_unit_ids(uid)
	var review_cands: Array[Dictionary] = []
	var nem_hist: Array[String] = SaveManager.get_nemesis_history()
	var due_ids: Dictionary = {}
	var due_cards: Array[Dictionary] = SaveManager.get_due_review_cards()
	for dc in due_cards:
		due_ids[str(dc.get("id", ""))] = true

	# Due cards are global across every completed lesson.  A card does not need to
	# belong to the immediately preceding unit to be eligible for this spiral.
	var global_due: Array[Dictionary] = []
	for dc2 in due_cards:
		var due_id: String = str(dc2.get("id", ""))
		if due_id == "" or seen_ids.has(due_id):
			continue
		var due_entry: Dictionary = find_entry_by_id(due_id)
		if due_entry.is_empty():
			continue
		var due_norm: Dictionary = _normalize_pool_entry(due_entry)
		due_norm["is_review"] = true
		due_norm["is_nemesis"] = nem_hist.has(due_id)
		due_norm["_rev_prio"] = 4 if nem_hist.has(due_id) else 3
		global_due.append(due_norm)
		seen_ids[due_id] = true

	for puid in prev_units:
		var pu: Dictionary = DataManager.get_unit(puid)
		for raw_pid in pu.get("vocab_ids", []):
			var pid: String = str(raw_pid)
			if seen_ids.has(pid):
				continue
			var pe: Dictionary = find_entry_by_id(pid)
			if pe.is_empty():
				continue
			var pnorm := _normalize_pool_entry(pe)
			pnorm["is_review"] = true
			pnorm["is_nemesis"] = nem_hist.has(pid)
			pnorm["_rev_prio"] = (3 if nem_hist.has(pid) else (2 if due_ids.has(pid) else (1 if SaveManager.get_entry_fsrs_tier(pid) < 2 else 0)))
			review_cands.append(pnorm)
			seen_ids[pid] = true

	# Sort review candidates: nemesis -> due FSRS -> low mastery -> rest
	for i in range(review_cands.size() - 1, 0, -1):
		var j: int = lrng.randi_range(0, i)
		var tmp: Dictionary = review_cands[i]
		review_cands[i] = review_cands[j]
		review_cands[j] = tmp
	review_cands.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("_rev_prio", 0)) > int(b.get("_rev_prio", 0))
	)
	global_due.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("_rev_prio", 0)) > int(b.get("_rev_prio", 0))
	)
	review_cands = global_due + review_cands

	var rev_quota: int = 0
	if not prev_units.is_empty() and not review_cands.is_empty():
		rev_quota = mini(3 if (cur_unmastered.size() + cur_mastered.size()) >= 9 else 2, review_cands.size())
	var new_quota: int = POOL_SIZE - rev_quota

	var out: Array[Dictionary] = []
	for e in cur_unmastered + cur_mastered:
		if out.size() >= new_quota:
			break
		out.append(e)
	for rc in review_cands:
		if out.size() >= POOL_SIZE:
			break
		rc.erase("_rev_prio")
		out.append(rc)
	# If still short (tiny kana lesson), top up from remaining current lesson words
	for e2 in cur_unmastered + cur_mastered:
		if out.size() >= POOL_SIZE:
			break
		var exists: bool = false
		for o in out:
			if str(o.get("id", "")) == str(e2.get("id", "")):
				exists = true
				break
		if not exists:
			out.append(e2)

	# Safety: ensure at least tier vocab exists if kana pitch lesson had weird edge count
	if out.is_empty() and tier_id != "kana":
		return _collect_vocab_entries(tier_id.to_upper()).slice(0, POOL_SIZE)
	return out


func start_promotion_exam(tier_id: String, seed_val: int = -1) -> void:
	DataManager.load_all()
	var tid: String = tier_id.to_lower()
	var mapped_tower: String = _tier_to_tower_id(tid)
	var exam_pool: Array[Dictionary] = []
	var exam_grammars: Array[String] = []
	var lrng := RandomNumberGenerator.new()
	if seed_val >= 0:
		lrng.seed = seed_val + 404
	else:
		lrng.randomize()

	if tid == "kana":
		var kc: Array[Dictionary] = _collect_kana_entries()
		_shuffle_with_rng(kc)
		for k_it in kc:
			if exam_pool.size() >= 16:
				break
			exam_pool.append(k_it)
	else:
		var vc: Array[Dictionary] = _collect_vocab_entries(tid.to_upper())
		for i in range(vc.size() - 1, 0, -1):
			var j: int = lrng.randi_range(0, i)
			var tmp: Dictionary = vc[i]
			vc[i] = vc[j]
			vc[j] = tmp
		for v_it in vc:
			if exam_pool.size() >= 16:
				break
			exam_pool.append(v_it)
		var g_list: Array[Dictionary] = DataManager.get_grammar_for_level(tid.to_upper())
		var g_copy: Array[Dictionary] = g_list.duplicate()
		for i in range(g_copy.size() - 1, 0, -1):
			var j: int = lrng.randi_range(0, i)
			var tmp2: Dictionary = g_copy[i]
			g_copy[i] = g_copy[j]
			g_copy[j] = tmp2
		for gi in range(mini(6, g_copy.size())):
			exam_grammars.append(str(g_copy[gi].get("id", "")))

	active_unit_id = ""
	active_unit_tier = tid
	exam_target_tier = tid
	active_unit_grammar_ids = exam_grammars
	start_new_run(mapped_tower, exam_pool, seed_val, "promotion")
	active_unit_tier = tid
	exam_target_tier = tid
	active_unit_grammar_ids = exam_grammars


func start_skip_exam(target_tier: String, seed_val: int = -1) -> void:
	DataManager.load_all()
	var tid: String = target_tier.to_lower()
	var idx: int = SaveManager.TIER_ORDER.find(tid)
	var prev_tid: String = SaveManager.TIER_ORDER[maxi(0, idx - 1)] if idx > 0 else "n5"
	var mapped_tower: String = _tier_to_tower_id(tid)
	var lrng := RandomNumberGenerator.new()
	if seed_val >= 0:
		lrng.seed = seed_val + 808
	else:
		lrng.randomize()

	var exam_pool: Array[Dictionary] = []
	var prev_vc: Array[Dictionary] = _collect_kana_entries() if prev_tid == "kana" else _collect_vocab_entries(prev_tid.to_upper())
	var tgt_vc: Array[Dictionary] = _collect_vocab_entries(tid.to_upper())
	for arr in [prev_vc, tgt_vc]:
		for i in range(arr.size() - 1, 0, -1):
			var j: int = lrng.randi_range(0, i)
			var tmp: Dictionary = arr[i]
			arr[i] = arr[j]
			arr[j] = tmp
	var seen: Dictionary = {}
	for v_it in prev_vc.slice(0, 6) + tgt_vc.slice(0, 12):
		if exam_pool.size() >= 16:
			break
		var vid: String = str(v_it.get("id", ""))
		if vid != "" and not seen.has(vid):
			exam_pool.append(v_it)
			seen[vid] = true

	var exam_grammars: Array[String] = []
	var g_mix: Array[Dictionary] = []
	if prev_tid != "kana":
		g_mix += DataManager.get_grammar_for_level(prev_tid.to_upper()).slice(0, 40)
	g_mix += DataManager.get_grammar_for_level(tid.to_upper()).slice(0, 40)
	for i in range(g_mix.size() - 1, 0, -1):
		var j: int = lrng.randi_range(0, i)
		var tmp2: Dictionary = g_mix[i]
		g_mix[i] = g_mix[j]
		g_mix[j] = tmp2
	for gi in range(mini(6, g_mix.size())):
		exam_grammars.append(str(g_mix[gi].get("id", "")))

	active_unit_id = ""
	active_unit_tier = tid
	exam_target_tier = tid
	active_unit_grammar_ids = exam_grammars
	start_new_run(mapped_tower, exam_pool, seed_val, "skip")
	active_unit_tier = tid
	exam_target_tier = tid
	active_unit_grammar_ids = exam_grammars


func start_nemesis_liquidation(seed_val: int = -1) -> Dictionary:
	DataManager.load_all()
	var cands: Dictionary = SaveManager.get_nemesis_liquidation_candidates(12, 6)
	var v_ids: Array = cands.get("vocab_ids", [])
	var g_ids: Array = cands.get("grammar_ids", [])
	var custom_pool: Array[Dictionary] = []
	var seen_ids: Dictionary = {}
	var nem_set: Dictionary = {}
	for nid in SaveManager.get_nemesis_history():
		nem_set[nid] = true

	for raw_vid in v_ids:
		var vid: String = str(raw_vid)
		if seen_ids.has(vid):
			continue
		var entry: Dictionary = find_entry_by_id(vid)
		if entry.is_empty():
			continue
		var norm: Dictionary = _normalize_pool_entry(entry)
		norm["is_review"] = true
		norm["is_nemesis"] = nem_set.has(vid) or SaveManager.get_item_mistake_count(vid) > 0
		custom_pool.append(norm)
		seen_ids[vid] = true

	var grammar_ids: Array[String] = []
	for raw_gid in g_ids:
		var gid: String = str(raw_gid)
		if not DataManager.grammar_by_id.has(gid):
			continue
		grammar_ids.append(gid)

	var fallback_used: bool = false
	if custom_pool.is_empty():
		fallback_used = grammar_ids.is_empty()
		var tier_id: String = SaveManager.get_current_tier()
		var fb_entries: Array[Dictionary] = _collect_kana_entries() if tier_id == "kana" else _collect_vocab_entries(tier_id.to_upper())
		var fb_rng := RandomNumberGenerator.new()
		if seed_val >= 0:
			fb_rng.seed = seed_val + 733
		else:
			fb_rng.randomize()
		for i in range(fb_entries.size() - 1, 0, -1):
			var j: int = fb_rng.randi_range(0, i)
			var tmp: Dictionary = fb_entries[i]
			fb_entries[i] = fb_entries[j]
			fb_entries[j] = tmp
		for fe in fb_entries.slice(0, 6):
			var fid: String = str(fe.get("id", ""))
			if fid != "" and not seen_ids.has(fid):
				var fnorm: Dictionary = _normalize_pool_entry(fe)
				fnorm["is_review"] = true
				fnorm["is_nemesis"] = false
				custom_pool.append(fnorm)
				seen_ids[fid] = true

	active_unit_id = ""
	active_unit_tier = SaveManager.get_current_tier()
	exam_target_tier = ""
	active_unit_grammar_ids = grammar_ids
	start_new_run("tower_revenge", custom_pool, seed_val, "nemesis_boss")
	active_unit_grammar_ids = grammar_ids
	nemesis_boss_used_fallback = fallback_used
	current_floor = 0
	current_node_type = "boss"
	run_pool = custom_pool
	return {
		"vocab_count": custom_pool.size(),
		"grammar_count": grammar_ids.size(),
		"due_count": int(cands.get("due_count", 0)),
		"nemesis_count": int(cands.get("nemesis_count", 0)),
		"fallback_used": fallback_used,
	}


func reset_boss_phase2() -> void:
	phase2_active = false
	phase2_domain_id = ""
	phase2_domain_name = ""
	phase2_domain_short = ""
	phase2_domain_desc = ""
	phase2_barrier_broken = false
	phase2_q_counter = 0


func activate_boss_phase2(domain_meta: Dictionary) -> Dictionary:
	if phase2_active or domain_meta.is_empty():
		return {}
	phase2_active = true
	phase2_domain_id = str(domain_meta.get("id", ""))
	phase2_domain_name = str(domain_meta.get("name", "领域展开"))
	phase2_domain_short = str(domain_meta.get("short", ""))
	phase2_domain_desc = str(domain_meta.get("desc", ""))
	phase2_barrier_broken = false
	phase2_q_counter = 0
	var extra_shields: int = 0
	if phase2_domain_id == "domain_shuten_feast":
		extra_shields = 2
	elif phase2_domain_id == "domain_tsukuyomi_eclipse":
		extra_shields = 3
	elif phase2_domain_id == "domain_orochi_tide":
		extra_shields = 1
	return {
		"id": phase2_domain_id,
		"name": phase2_domain_name,
		"short": phase2_domain_short,
		"desc": phase2_domain_desc,
		"color": str(domain_meta.get("color", "#D64541")),
		"extra_shields": extra_shields,
	}


func get_active_enemy_hp_mult() -> float:
	var mult: float = 1.0
	if run_mode == "daily":
		mult *= float(daily_affix.get("enemy_hp_mult", 1.0))
	elif run_mode == "endless":
		var ff: float = float(current_floor)
		mult *= (1.0 + 0.14 * ff + 0.028 * ff * ff)
	return mult


func _build_run_pool(tower: Dictionary, custom_pool: Array) -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	var seen_ids: Dictionary = {}

	# 1) Custom rematch / curriculum spiral / exam pool
	var pool_cap: int = 16 if (run_mode in ["promotion", "skip"]) else POOL_SIZE
	if not custom_pool.is_empty():
		for raw in custom_pool:
			if raw is Dictionary:
				var e: Dictionary = _normalize_pool_entry(raw)
				var eid: String = str(e["id"])
				if eid != "" and not seen_ids.has(eid):
					e["seen_count"] = 0
					e["correct_count"] = 0
					e["wrong_count"] = 0
					e["run_mastered"] = false
					e["is_review"] = bool(raw.get("is_review", false))
					e["is_nemesis"] = bool(raw.get("is_nemesis", false)) or int(raw.get("wrong_count", 0)) > 0
					pool.append(e)
					seen_ids[eid] = true
			if pool.size() >= pool_cap:
				break

	var target_lv: String = str(tower.get("level", "N5"))
	if target_lv == "REVENGE":
		# Prioritize personal wordbook + nemesis history
		var priority_ids: Array[String] = []
		for nid in SaveManager.get_nemesis_history():
			if not priority_ids.has(nid):
				priority_ids.append(nid)
		for wid in SaveManager.get_wordbook_ids():
			if not priority_ids.has(wid):
				priority_ids.append(wid)
		for pid in priority_ids:
			if pool.size() >= POOL_SIZE:
				break
			var found: Dictionary = find_entry_by_id(pid)
			if not found.is_empty() and not seen_ids.has(str(found["id"])):
				var norm := _normalize_pool_entry(found)
				norm["is_nemesis"] = SaveManager.get_nemesis_history().has(pid)
				pool.append(norm)
				seen_ids[str(norm["id"])] = true
		var unlock_idx: int = clampi(int(SaveManager.data.get("unlocked_chapter", 1)), 1, 5)
		var lv_map: Array[String] = ["KANA", "N5", "N4", "N3", "N2", "N1"]
		target_lv = lv_map[unlock_idx]

	# 2) Fill remaining slots up to POOL_SIZE from tower's offline DB
	if pool.size() < POOL_SIZE:
		if target_lv == "KANA":
			var kana_cands: Array[Dictionary] = _collect_kana_entries()
			var voiced_k: Array[Dictionary] = []
			var other_k: Array[Dictionary] = []
			for kc in kana_cands:
				if VoicePlayer.has_clip(str(kc["id"])):
					voiced_k.append(kc)
				else:
					other_k.append(kc)
			_shuffle_with_rng(voiced_k)
			_shuffle_with_rng(other_k)
			for kc in voiced_k + other_k:
				if pool.size() >= POOL_SIZE:
					break
				var eid: String = str(kc["id"])
				if not seen_ids.has(eid):
					pool.append(kc)
					seen_ids[eid] = true
		else:
			var vocab_cands: Array[Dictionary] = _collect_vocab_entries(target_lv)
			var voiced_v: Array[Dictionary] = []
			var other_v: Array[Dictionary] = []
			for vc in vocab_cands:
				if VoicePlayer.has_clip(str(vc["id"])):
					voiced_v.append(vc)
				else:
					other_v.append(vc)
			_shuffle_with_rng(voiced_v)
			_shuffle_with_rng(other_v)
			# Guarantee 9 voiced cards per 12-word run pool when manifest is populated
			var v_quota: int = mini(9, POOL_SIZE - pool.size())
			for vc in voiced_v:
				if pool.size() >= POOL_SIZE or v_quota <= 0:
					break
				var eid: String = str(vc["id"])
				if not seen_ids.has(eid):
					pool.append(vc)
					seen_ids[eid] = true
					v_quota -= 1
			for vc in other_v + voiced_v:
				if pool.size() >= POOL_SIZE:
					break
				var eid: String = str(vc["id"])
				if not seen_ids.has(eid):
					pool.append(vc)
					seen_ids[eid] = true

	# Safety fallback if any level bucket was unexpectedly tiny
	if pool.size() < POOL_SIZE:
		var fb: Array[Dictionary] = _collect_vocab_entries("N5")
		_shuffle_with_rng(fb)
		for fc in fb:
			if pool.size() >= POOL_SIZE:
				break
			var eid: String = str(fc["id"])
			if not seen_ids.has(eid):
				pool.append(fc)
				seen_ids[eid] = true

	return pool


func _clean_meaning(raw_item: Dictionary) -> String:
	var zh: String = str(raw_item.get("meaning_zh", "")).strip_edges()
	if zh == "":
		zh = str(raw_item.get("meaning", "")).strip_edges()
		if zh.contains(" · "):
			zh = zh.split(" · ")[0].strip_edges()
	# Take first line only if multi-line dictionary note slips in
	if zh.contains("\\n"):
		zh = zh.split("\\n")[0].strip_edges()
	if zh.contains("\n"):
		zh = zh.split("\n")[0].strip_edges()
	# Strip leading embedded readings/pitch prefixes (e.g. "（した）② ", "(ぜんしん0) ", "⓪")
	var rx_read := RegEx.new()
	rx_read.compile("^\\s*(?:[\\(（][^\\)）]{1,24}[\\)）]\\s*|[◎⓪①②③④⑤⑥⑦⑧⑨⑩⑪⑫]+\\s*)+")
	zh = rx_read.sub(zh, "", false).strip_edges()
	# Strip bracketed POS tags (e.g. "【名·他动3】", "【イ形】", "[动]")
	var rx_brk := RegEx.new()
	rx_brk.compile("^(?:【[^】]{1,18}】|\\[[^\\]]{1,18}\\]|[◎⓪①②③④⑤⑥⑦⑧⑨⑩⑪⑫]+|\\s)+")
	zh = rx_brk.sub(zh, "", false).strip_edges()
	# Strip any remaining inline 【...】 or [...] tags
	var rx_any_brk := RegEx.new()
	rx_any_brk.compile("(?:【[^】]{1,16}】|\\[[^\\]]{1,16}\\]|[◎⓪①②③④⑤⑥⑦⑧⑨⑩⑪⑫]+)")
	zh = rx_any_brk.sub(zh, "", true).strip_edges()
	# Strip leading Chinese POS words (full words OR short tags like "动2 ", "他动1 ", "名 ")
	var rx_pos := RegEx.new()
	rx_pos.compile("^(?:(?:专有名词|专有词|形容动词|サ变动词|自他动词|自动词|他动词|自他动|形容词|感叹词|接续词|连体词|接尾词|接头词|惯用语|名词|动词|副词|连词|助词|代词|数词|量词|形动|名·自他动|名·自动|名·他动)[·/0-9\\s]*|(?:他动|自动|自他|动|形|名|副|接|叹|连|代|数|量)[123]?\\s+)")
	zh = rx_pos.sub(zh, "", false).strip_edges()
	# Strip parenthetical notes containing Latin letters, kana, POS tags or grammar hints
	var rx_paren := RegEx.new()
	rx_paren.compile("[\\(（](?:[^\\)）]*(?:[A-Za-z]|[\u3040-\u30ff]|自动|他动|假一段|一段|五段|感叹|礼貌|口语|书面|连体|敬称|复数|单位|语气|接头|接尾|形动|简称)[^\\)）]*)[\\)）]")
	zh = rx_paren.sub(zh, "", true).strip_edges()
	# Strip any dangling unclosed bracket tail
	if zh.count("（") > zh.count("）"):
		zh = zh.substr(0, zh.rfind("（")).strip_edges()
	if zh.count("(") > zh.count(")"):
		zh = zh.substr(0, zh.rfind("(")).strip_edges()
	if zh.count("【") > zh.count("】"):
		zh = zh.substr(0, zh.rfind("【")).strip_edges()
	if zh.count("[") > zh.count("]"):
		zh = zh.substr(0, zh.rfind("[")).strip_edges()
	# Clean leading & trailing punctuation artifacts
	var rx_lead := RegEx.new()
	rx_lead.compile("^[，。、；：,;:\\s·]+|[，、；：,;:\\s·]+$")
	zh = rx_lead.sub(zh, "", true).strip_edges()
	# Trim overly long comma/semicolon lists while preserving crisp Chinese punctuation
	if zh.length() > 14:
		var parts: PackedStringArray = zh.replace("；", ";").split(";")
		var first_part: String = parts[0].strip_edges()
		if first_part.length() > 14:
			var sub_parts: PackedStringArray = first_part.replace("，", ",").split(",")
			var kept: Array[String] = []
			var total_len: int = 0
			for sp in sub_parts:
				var s: String = sp.strip_edges()
				if s == "":
					continue
				if not kept.is_empty() and total_len + s.length() + 1 > 12:
					break
				kept.append(s)
				total_len += s.length() + 1
			if not kept.is_empty():
				zh = "，".join(PackedStringArray(kept))
		else:
			zh = first_part
			if parts.size() >= 2:
				var second_p: String = parts[1].strip_edges()
				if second_p != "" and zh.length() + second_p.length() + 1 <= 12:
					zh = zh + "；" + second_p
	return zh.strip_edges()


func _infer_pos_bucket(raw_item: Dictionary, surface: String = "", reading: String = "", meaning: String = "") -> String:
	var raw_zh: String = str(raw_item.get("meaning_zh", raw_item.get("meaning", "")))
	if raw_zh.contains("他动") or raw_zh.contains("自动") or raw_zh.contains("动词") or raw_zh.contains("【动") or raw_zh.contains("动1") or raw_zh.contains("动2") or raw_zh.contains("动3"):
		return "verb"
	if raw_zh.contains("イ形") or raw_zh.contains("ナ形") or raw_zh.contains("形容") or raw_zh.contains("形动") or raw_zh.contains("连体"):
		return "adj"
	if raw_zh.contains("副词") or raw_zh.contains("【副") or raw_zh.contains("副 "):
		return "adv"
	if raw_zh.contains("名词") or raw_zh.contains("【名"):
		return "noun"
	# Heuristic fallback from Japanese surface/reading & Chinese meaning
	var s: String = surface if surface != "" else str(raw_item.get("surface", ""))
	var r: String = reading if reading != "" else str(raw_item.get("reading", ""))
	var m: String = meaning if meaning != "" else _clean_meaning(raw_item)
	if m.ends_with("的") or r.ends_with("い") and s.ends_with("い") and s.length() >= 2:
		return "adj"
	if m.ends_with("地") or m.ends_with("非常"):
		return "adv"
	if r.length() >= 2 and s.length() >= 2:
		var last_ch: String = s.substr(s.length() - 1, 1)
		if last_ch in ["る", "く", "ぐ", "す", "つ", "ぬ", "ぶ", "む", "う"] and not s.ends_with("する"):
			return "verb"
		if s.ends_with("する"):
			return "verb"
	return "noun"


func _has_cjk(txt: String) -> bool:
	for i in range(txt.length()):
		var cp: int = txt.unicode_at(i)
		if cp >= 0x4E00 and cp <= 0x9FFF:
			return true
	return false


func _collect_vocab_entries(level: String) -> Array[Dictionary]:
	var src: Array = DataManager.vocab_by_level.get(level.to_upper(), [])
	var clean_short: Array[Dictionary] = []
	var backup: Array[Dictionary] = []
	for raw in src:
		if not (raw is Dictionary):
			continue
		var s: String = str(raw.get("surface", "")).strip_edges()
		if s.contains(";"):
			s = s.split(";")[0].strip_edges()
		if s.contains("；"):
			s = s.split("；")[0].strip_edges()
		var r: String = str(raw.get("reading", "")).strip_edges()
		if r.contains(";"):
			r = r.split(";")[0].strip_edges()
		if r.contains("；"):
			r = r.split("；")[0].strip_edges()
		var m: String = _clean_meaning(raw)
		if s == "" or m == "" or not _has_cjk(m):
			continue
		# Skip lecture-style grammar notes mistakenly embedded as vocab meanings
		if m.contains("／") or m.contains("：") or m.contains("指示连体词") or m.contains("礼貌说法"):
			continue
		var pos_b: String = _infer_pos_bucket(raw, s, r, m)
		var entry := _normalize_pool_entry({
			"id": str(raw.get("id", "")),
			"surface": s,
			"reading": r if r != "" else s,
			"meaning": m,
			"level": level.to_upper(),
			"source": "vocab",
			"pos_bucket": pos_b,
			"pitch_label": "",
		})
		if m.length() <= 14 and s.length() <= 8:
			clean_short.append(entry)
		elif m.length() <= 18:
			backup.append(entry)
	return clean_short if clean_short.size() >= 24 else clean_short + backup


func _collect_kana_entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for p in DataManager.get_pitch_pairs():
		var w: String = str(p.get("word", "")).strip_edges()
		var r: String = str(p.get("reading", "")).strip_edges()
		var m: String = str(p.get("meaning", "")).strip_edges()
		if m.contains("（"):
			m = m.split("（")[0].strip_edges()
		if w == "" or m == "" or not _has_cjk(m):
			continue
		out.append(_normalize_pool_entry({
			"id": str(p.get("id", w)),
			"surface": w,
			"reading": r,
			"meaning": m,
			"level": "KANA",
			"source": "pitch",
			"pos_bucket": "pitch",
			"pitch_label": "音调 %s" % _nucleus_badge(int(p.get("pitch_nucleus", 0))),
			"example_jp": str(p.get("example", "")),
			"example_zh": m,
		}))
	# Add clean basic kana entries with concise romanized reading (avoiding bloated mnemonic length mismatch!)
	for b in DataManager.get_basic_kana():
		var h: String = str(b.get("hira", "")).strip_edges()
		var rom: String = str(b.get("romaji", "")).strip_edges()
		if h == "" or rom == "":
			continue
		out.append(_normalize_pool_entry({
			"id": "kana-" + rom,
			"surface": h + " / " + str(b.get("kata", "")),
			"reading": rom,
			"meaning": rom,
			"level": "KANA",
			"source": "kana",
			"pos_bucket": "kana",
			"pitch_label": "五十音",
		}))
	return out


func _nucleus_badge(nuc: int) -> String:
	var nums: Array[String] = ["⓪", "①", "②", "③", "④"]
	return nums[clampi(nuc, 0, nums.size() - 1)]


func _normalize_pool_entry(raw: Dictionary) -> Dictionary:
	return {
		"id": str(raw.get("id", "")),
		"surface": str(raw.get("surface", "")).strip_edges(),
		"reading": str(raw.get("reading", raw.get("surface", ""))).strip_edges(),
		"meaning": str(raw.get("meaning", "")).strip_edges(),
		"level": str(raw.get("level", "N5")),
		"source": str(raw.get("source", "vocab")),
		"pos_bucket": str(raw.get("pos_bucket", _infer_pos_bucket(raw, str(raw.get("surface", "")), str(raw.get("reading", "")), str(raw.get("meaning", ""))))),
		"pitch_label": str(raw.get("pitch_label", "")),
		"example_jp": str(raw.get("example_jp", "")),
		"example_zh": str(raw.get("example_zh", "")),
		"seen_count": int(raw.get("seen_count", 0)),
		"correct_count": int(raw.get("correct_count", 0)),
		"wrong_count": int(raw.get("wrong_count", 0)),
		"is_nemesis": bool(raw.get("is_nemesis", false)),
		"is_review": bool(raw.get("is_review", false)),
		"run_mastered": bool(raw.get("run_mastered", false)),
	}


func find_entry_by_id(item_id: String) -> Dictionary:
	var id_s: String = item_id.strip_edges()
	if id_s == "":
		return {}
	if id_s.begins_with("reader:"):
		var word := DataManager.reader_word(id_s.trim_prefix("reader:"))
		return _normalize_pool_entry(word) if word.get("id") == id_s else {}
	# Check current run_pool first
	for e in run_pool:
		if str(e.get("id", "")) == id_s:
			return e
	# Check vocab
	for v in DataManager.all_vocab:
		if str(v.get("id", "")) == id_s:
			return _normalize_pool_entry({
				"id": id_s,
				"surface": str(v.get("surface", "")),
				"reading": str(v.get("reading", "")),
				"meaning": _clean_meaning(v),
				"level": str(v.get("level", "N5")),
				"source": "vocab",
			})
	# Check grammar
	for g in DataManager.all_grammar:
		if str(g.get("id", "")) == id_s:
			return _normalize_pool_entry({
				"id": id_s,
				"surface": str(g.get("pattern", "")),
				"reading": str(g.get("connection", "")),
				"meaning": str(g.get("meaning", "")),
				"level": str(g.get("level", "N5")),
				"source": "grammar",
				"example_jp": str(g.get("example_jp", "")),
				"example_zh": str(g.get("example_zh", "")),
			})
	# Check pitch pairs
	for p in DataManager.get_pitch_pairs():
		if str(p.get("id", "")) == id_s:
			var m: String = str(p.get("meaning", ""))
			if m.contains("（"):
				m = m.split("（")[0].strip_edges()
			return _normalize_pool_entry({
				"id": id_s,
				"surface": str(p.get("word", "")),
				"reading": str(p.get("reading", "")),
				"meaning": m,
				"level": "KANA",
				"source": "pitch",
				"pitch_label": "音调 %s" % _nucleus_badge(int(p.get("pitch_nucleus", 0))),
				"example_jp": str(p.get("example", "")),
				"example_zh": m,
			})
	# Check basic kana
	if id_s.begins_with("kana-"):
		var rom: String = id_s.substr(5)
		for b in DataManager.get_basic_kana() + DataManager.get_dakuten_kana() + DataManager.get_yoon_kana():
			if str(b.get("romaji", "")) == rom:
				return _normalize_pool_entry({
					"id": id_s,
					"surface": str(b.get("hira", "")) + " / " + str(b.get("kata", "")),
					"reading": rom,
					"meaning": rom,
					"pos_bucket": "kana",
					"level": "KANA",
					"source": "kana",
					"pitch_label": "五十音",
				})
	# Check keigo
	for k in DataManager.keigo_drills:
		if str(k.get("id", "")) == id_s:
			return _normalize_pool_entry({
				"id": id_s,
				"surface": str(k.get("correct", "")),
				"reading": str(k.get("kind", "")),
				"meaning": str(k.get("scene", "")),
				"level": str(k.get("level", "N4")),
				"source": "keigo",
				"example_jp": str(k.get("prompt", "")),
				"example_zh": str(k.get("note", "")),
			})
	# Check chunk sentences (legacy + V3.5 roguelike_drills.json)
	for dc in DataManager.roguelike_cloze:
		if str(dc.get("id", "")) == id_s:
			return _normalize_pool_entry({
				"id": id_s,
				"surface": str(dc.get("answer", "")),
				"reading": str(dc.get("prompt", "")),
				"meaning": str(dc.get("zh", "")),
				"level": str(dc.get("level", "N5")),
				"source": "cloze",
				"pos_bucket": "cloze",
				"example_jp": str(dc.get("prompt", "")).replace("【　　】", str(dc.get("answer", ""))),
				"example_zh": str(dc.get("tip", "")),
			})
	for dck in DataManager.roguelike_chunks:
		if str(dck.get("id", "")) == id_s:
			var joined_d: String = "".join(PackedStringArray(dck["chunks"]))
			return _normalize_pool_entry({
				"id": id_s,
				"surface": joined_d,
				"reading": str(dck.get("reading", "")),
				"meaning": str(dck.get("zh", "")),
				"level": str(dck.get("level", "N5")),
				"source": "chunk",
				"pos_bucket": "chunk",
			})
	for cs in CHUNK_SENTENCES:
		if str(cs.get("id", "")) == id_s:
			var joined: String = "".join(PackedStringArray(cs["chunks"]))
			return _normalize_pool_entry({
				"id": id_s,
				"surface": joined,
				"reading": str(cs.get("reading", "")),
				"meaning": str(cs.get("zh", "")),
				"level": str(cs.get("level", "N5")),
				"source": "chunk",
			})
	return {}


# --- 8-Floor Branching Map Generator (zero dead ends / zero islands) ---

func generate_branch_map(seed_val: int) -> Array:
	var lrng := RandomNumberGenerator.new()
	lrng.seed = seed_val
	var floors: Array = []
	var route_strategy: int = absi(seed_val) % 3
	var route_label: String = ["双精英高收益遗物", "事件商店稳健构筑", "宿敌复仇词魂"][route_strategy]

	# Floor 0: single warm-up battle
	floors.append([{"id": "f0_n0", "floor": 0, "col": 0, "x_norm": 0.50, "type": "normal", "next": []}])

	# Floors 1..6: 2-3 nodes per floor with guaranteed campfire & shop variety
	for f in range(1, TOTAL_FLOORS - 1):
		var count: int = 2 if (f == 1 or f == 6) else (3 if lrng.randf() < 0.72 else 2)
		var types: Array[String] = _pick_floor_node_types(f, count, lrng, route_strategy)
		var row: Array = []
		for c in range(count):
			var xn: float = 0.50
			if count == 2:
				xn = 0.28 if c == 0 else 0.72
			elif count == 3:
				xn = [0.20, 0.50, 0.80][c]
			row.append({
				"id": "f%d_n%d" % [f, c],
				"floor": f,
				"col": c,
				"x_norm": xn,
				"type": types[c],
				"next": [],
				"route_strategy": route_label,
				"reward_bias": ["relic", "economy", "nemesis"][route_strategy],
			})
		floors.append(row)

	# Floor 7: single Boss room
	floors.append([{"id": "f7_n0", "floor": 7, "col": 0, "x_norm": 0.50, "type": "boss", "next": [], "route_strategy": route_label, "reward_bias": ["relic", "economy", "nemesis"][route_strategy]}])

	# Connect floors monotonically so paths never wildly cross, with zero dead ends & zero orphans
	for f in range(TOTAL_FLOORS - 1):
		var cur_row: Array = floors[f]
		var nxt_row: Array = floors[f + 1]
		var n_cur: int = cur_row.size()
		var n_nxt: int = nxt_row.size()
		var covered: Dictionary = {}

		for i in range(n_cur):
			var cur_n: Dictionary = cur_row[i]
			var next_list: Array[String] = []
			if n_nxt == 1:
				next_list.append(str(nxt_row[0]["id"]))
				covered[0] = true
			elif n_cur == 1:
				for j in range(n_nxt):
					next_list.append(str(nxt_row[j]["id"]))
					covered[j] = true
			else:
				# Nearest primary column + optional neighbor
				var target: int = clampi(int(round(float(i) * float(n_nxt - 1) / float(maxi(1, n_cur - 1)))), 0, n_nxt - 1)
				next_list.append(str(nxt_row[target]["id"]))
				covered[target] = true
				var alt: int = target + (1 if (target + 1 < n_nxt and (i == 0 or lrng.randf() < 0.6)) else (-1 if target - 1 >= 0 else 0))
				if alt != target:
					var alt_id: String = str(nxt_row[alt]["id"])
					if not next_list.has(alt_id):
						next_list.append(alt_id)
						covered[alt] = true
			cur_n["next"] = next_list
			cur_row[i] = cur_n

		# Guarantee every node in next floor has at least 1 incoming edge
		for j in range(n_nxt):
			if not covered.has(j):
				var closest: int = clampi(int(round(float(j) * float(n_cur - 1) / float(maxi(1, n_nxt - 1)))), 0, n_cur - 1)
				var cn: Dictionary = cur_row[closest]
				var nl: Array = cn["next"]
				var tid: String = str(nxt_row[j]["id"])
				if not nl.has(tid):
					nl.append(tid)
					cn["next"] = nl
					cur_row[closest] = cn
		floors[f] = cur_row

	return floors


func _pick_floor_node_types(floor_idx: int, count: int, lrng: RandomNumberGenerator, route_strategy: int = 0) -> Array[String]:
	var raw_types: Array = []
	if route_strategy == 0 and floor_idx in [2, 4, 6]:
		raw_types = ["elite", "elite"] if count == 2 else ["elite", "elite", "shop"]
	elif route_strategy == 1 and floor_idx in [3, 5, 6]:
		raw_types = ["event", "shop"] if count == 2 else ["event", "shop", "campfire"]
	elif route_strategy == 2 and floor_idx in [2, 5, 6]:
		raw_types = ["event", "elite"] if count == 2 else ["event", "elite", "normal"]
	if not raw_types.is_empty():
		for _pad in range(raw_types.size(), count):
			raw_types.append("normal")
		var route_types: Array[String] = []
		for rt in raw_types:
			route_types.append(str(rt))
		for i in range(route_types.size() - 1, 0, -1):
			var j: int = lrng.randi_range(0, i)
			var sw: String = route_types[i]
			route_types[i] = route_types[j]
			route_types[j] = sw
		return route_types.slice(0, count)
	if floor_idx == 1:
		raw_types = ["normal", "normal"] if count == 2 else ["normal", "event", "normal"]
	elif floor_idx == 2:
		raw_types = ["elite", "event"] if count == 2 else ["normal", "elite", "event"]
	elif floor_idx == 3:
		raw_types = ["campfire", "normal"] if count == 2 else ["normal", "campfire", "shop"]
	elif floor_idx == 4:
		raw_types = ["elite", "shop"] if count == 2 else ["elite", "event", "shop"]
	elif floor_idx == 5:
		raw_types = ["campfire", "elite"] if count == 2 else ["normal", "campfire", "elite"]
	elif floor_idx == 6:
		raw_types = ["campfire", "shop"] if count == 2 else ["campfire", "event", "shop"]
	else:
		for _i in range(count):
			raw_types.append("normal")
	var types: Array[String] = []
	for rt in raw_types:
		types.append(str(rt))
	# Light shuffle so left/right positions vary per seed
	for i in range(types.size() - 1, 0, -1):
		var j: int = lrng.randi_range(0, i)
		var tmp: String = types[i]
		types[i] = types[j]
		types[j] = tmp
	return types


func get_node_by_id(node_id: String) -> Dictionary:
	for row in map_floors:
		for n in row:
			if str(n.get("id", "")) == node_id:
				return n
	return {}


func get_available_node_ids() -> Array[String]:
	var out: Array[String] = []
	if map_floors.is_empty() or run_finished:
		return out
	if visited_nodes.is_empty():
		for n in map_floors[0]:
			out.append(str(n["id"]))
		return out
	var last_id: String = visited_nodes[visited_nodes.size() - 1]
	var last_node: Dictionary = get_node_by_id(last_id)
	for nxt in last_node.get("next", []):
		out.append(str(nxt))
	return out


func can_enter_node(node_id: String) -> bool:
	return get_available_node_ids().has(node_id)


func enter_node(node_id: String) -> Dictionary:
	var node: Dictionary = get_node_by_id(node_id)
	if node.is_empty():
		return {}
	current_node_id = node_id
	current_floor = int(node.get("floor", 0))
	current_node_type = str(node.get("type", "normal"))
	if not visited_nodes.has(node_id):
		visited_nodes.append(node_id)
	last_dropped_relic.clear()

	if current_node_type == "shop":
		shop_stock = generate_shop_items()
	elif current_node_type == "event":
		var ev: Dictionary = EventCatalog.pick_random_event(_rng, used_event_ids)
		current_event_id = str(ev["id"])
		if not used_event_ids.has(current_event_id):
			used_event_ids.append(current_event_id)
	elif current_node_type in ["normal", "elite", "boss"]:
		var base_sh: int = get_floor_start_shield() + carry_shield
		if current_floor == 0:
			var hs: Dictionary = SaveManager.get_roguelike_base_stats()
			base_sh += int(hs.get("start_shield", 0))
		hero_shield = mini(MAX_HERO_SHIELD, maxi(hero_shield, base_sh))
		carry_shield = 0
		combo = 0
		flash_streak = 0
		wrath_stacks = 0
		revenge_t2_buff_active = false
		ult_frost_freeze_remaining = 0
		ult_revenge_next_mult = 1.0
		ult_revenge_nemesis_execute = false
		frost_shield_used_this_combat = 0
		sakura_shield_used_this_combat = false
	return node


func add_hero_shield(amount: int) -> void:
	if amount <= 0:
		return
	hero_shield = mini(MAX_HERO_SHIELD, hero_shield + amount)


func heal_hero(raw_amount: float) -> int:
	if raw_amount <= 0.0:
		return 0
	var mult: float = 0.70 if has_relic("cursed_greed") else 1.0
	var amt: int = maxi(1, int(round(raw_amount * mult)))
	var before: int = hero_hp
	hero_hp = mini(hero_max_hp, hero_hp + amt)
	return hero_hp - before


func complete_current_node() -> void:
	combo = 0
	flash_streak = 0
	var clear_heal: float = get_blessing_sum("clear_heal")
	if clear_heal > 0.0:
		heal_hero(clear_heal)
	var clear_shield: int = int(get_blessing_sum("clear_shield"))
	if clear_shield > 0:
		carry_shield = mini(MAX_CARRY_SHIELD, carry_shield + clear_shield)
		add_hero_shield(clear_shield)


# --- Blessing & Relic Helpers ---

func get_blessing_stacks(bid: String) -> int:
	return int(blessings.get(bid, 0))


func has_blessing(bid: String) -> bool:
	return get_blessing_stacks(bid) > 0


func has_relic(rid: String) -> bool:
	return relics.has(rid)


func get_blessing_sum(effect_key: String) -> float:
	BlessingCatalog.mark_effect_consumed(effect_key)
	var total: float = 0.0
	for bid in blessings.keys():
		var st: int = int(blessings[bid])
		if st <= 0:
			continue
		var meta: Dictionary = BlessingCatalog.get_blessing(str(bid))
		var eff: Dictionary = meta.get("effect", {})
		if eff.has(effect_key):
			var v = eff[effect_key]
			if typeof(v) in [TYPE_INT, TYPE_FLOAT]:
				total += float(v) * float(st)
	return total


func get_blessing_effect_value(bid: String, effect_key: String, fallback: float = 0.0) -> float:
	BlessingCatalog.mark_effect_consumed(effect_key)
	return BlessingCatalog.get_effect_value(bid, effect_key, fallback)


func get_relic_sum(effect_key: String) -> float:
	var total: float = 0.0
	for rid in relics:
		var meta: Dictionary = BlessingCatalog.get_relic(rid)
		var eff: Dictionary = meta.get("effect", {})
		if eff.has(effect_key):
			var v = eff[effect_key]
			if typeof(v) in [TYPE_INT, TYPE_FLOAT]:
				total += float(v)
	return total


func apply_blessing(bid: String) -> void:
	var meta: Dictionary = BlessingCatalog.get_blessing(bid)
	if meta.is_empty():
		return
	var cur: int = get_blessing_stacks(bid)
	var mx: int = int(meta.get("max_stacks", 1))
	if cur >= mx:
		return
	blessings[bid] = cur + 1


func apply_relic(rid: String) -> Dictionary:
	var meta: Dictionary = BlessingCatalog.get_relic(rid)
	if meta.is_empty():
		return {}
	if not relics.has(rid):
		relics.append(rid)
		SaveManager.unlock_relic_codex(rid)
	var eff: Dictionary = meta.get("effect", {})
	if eff.has("max_hp"):
		var bonus: int = int(eff["max_hp"])
		hero_max_hp += bonus
		hero_hp = mini(hero_max_hp, hero_hp + bonus)
	if eff.has("free_rerolls"):
		free_rerolls += int(eff["free_rerolls"])
	return meta


func roll_blessings(count: int = 3) -> Array[Dictionary]:
	return BlessingCatalog.roll_blessing_choices(blessings, count, _rng)


func try_reroll_blessings(count: int = 3) -> Dictionary:
	if free_rerolls > 0:
		free_rerolls -= 1
		return {"ok": true, "free": true, "choices": roll_blessings(count)}
	var cost: int = get_discounted_price(reroll_cost)
	if hero_gold < cost:
		return {"ok": false, "msg": "金币不足（需要 %dG）" % cost, "choices": []}
	hero_gold -= cost
	return {"ok": true, "free": false, "cost": cost, "choices": roll_blessings(count)}


func grant_elite_or_boss_relic() -> Dictionary:
	var r: Dictionary = BlessingCatalog.roll_relic(relics, _rng)
	if not r.is_empty():
		apply_relic(str(r["id"]))
		last_dropped_relic = r
	return r


func grant_cursed_relic() -> Dictionary:
	var cr: Dictionary = BlessingCatalog.roll_cursed_relic(relics, _rng)
	if not cr.is_empty():
		apply_relic(str(cr["id"]))
		last_dropped_relic = cr
	return cr


# --- V4.5 Hades Archetype Synergies (2/4pc) & Active Ultimates ---

func get_archetype_counts() -> Dictionary:
	var counts: Dictionary = {"flash": 0, "frost": 0, "revenge": 0, "sakura": 0}
	for bid in blessings.keys():
		var st: int = int(blessings[bid])
		if st <= 0:
			continue
		var bm: Dictionary = BlessingCatalog.get_blessing(str(bid))
		if bm.is_empty():
			continue
		var arch: String = str(bm.get("archetype", ""))
		if counts.has(arch):
			counts[arch] = int(counts[arch]) + st
	return counts


func get_synergy_tier(archetype: String) -> int:
	var c: int = int(get_archetype_counts().get(archetype, 0))
	if c >= 4:
		return 4
	if c >= 2:
		return 2
	return 0


func get_active_synergies() -> Array[Dictionary]:
	var counts: Dictionary = get_archetype_counts()
	var out: Array[Dictionary] = []
	for arch in ["flash", "frost", "revenge", "sakura"]:
		var cnt: int = int(counts.get(arch, 0))
		if cnt >= 2:
			var sm: Dictionary = BlessingCatalog.get_synergy_meta(arch)
			var tier: int = 4 if cnt >= 4 else 2
			out.append({
				"archetype": arch,
				"count": cnt,
				"tier": tier,
				"symbol": str(sm["symbol"]),
				"label": str(sm["label"]),
				"color": sm["color"],
				"tier_name": str(sm["tier4_name"] if tier >= 4 else sm["tier2_name"]),
				"tier_desc": str(sm["tier4_desc"] if tier >= 4 else sm["tier2_desc"]),
			})
	return out


func get_dominant_archetype() -> String:
	var counts: Dictionary = get_archetype_counts()
	var best_arch: String = selected_class_id if counts.has(selected_class_id) else "flash"
	var best_cnt: int = int(counts.get(best_arch, 0))
	for arch in ["flash", "frost", "revenge", "sakura"]:
		var c: int = int(counts.get(arch, 0))
		if c > best_cnt:
			best_cnt = c
			best_arch = arch
	return best_arch


func get_active_ultimate() -> Dictionary:
	return BlessingCatalog.get_ultimate_meta(get_dominant_archetype())


func can_cast_ultimate() -> bool:
	return ultimate_charge >= 100.0


func add_ultimate_charge(is_flash: bool) -> float:
	var gain: float = 24.0 if is_flash else 14.0
	var hs: Dictionary = SaveManager.get_roguelike_base_stats()
	var g_affixes: Dictionary = hs.get("affixes", {})
	var pf_extra: float = maxf(0.0, float(g_affixes.get("pitch_fever", 0.0)) - 0.10)
	if pf_extra > 0.001:
		gain += minf(10.0, pf_extra * 38.0)
	if is_flash and has_relic("cursed_hourglass"):
		gain *= 0.5
	if is_flash and get_synergy_tier("flash") >= 2:
		gain += 15.0
	if get_synergy_tier("flash") >= 4:
		gain *= 1.6
	var before: float = ultimate_charge
	ultimate_charge = minf(100.0, ultimate_charge + gain)
	return ultimate_charge - before


func cast_ultimate(enemy_hp: int, enemy_max_hp: int, enemy_shield: int) -> Dictionary:
	if not can_cast_ultimate():
		return {"ok": false}
	var arch: String = get_dominant_archetype()
	var ult: Dictionary = BlessingCatalog.get_ultimate_meta(arch)
	ultimate_charge = 0.0
	var res: Dictionary = {
		"ok": true,
		"archetype": arch,
		"ult_id": str(ult["id"]),
		"name": str(ult["name"]),
		"damage": 0,
		"hits": [],
		"shield_break": 0,
		"healed": 0,
		"shield_gained": 0,
		"freeze_questions": 0,
		"combo_gained": 0,
		"summary": "",
	}
	match arch:
		"flash":
			var base_hit: float = maxf(18.0, get_effective_atk() * 0.38)
			var hits: Array[int] = []
			var total_d: int = 0
			for k in range(5):
				var h_dmg: int = maxi(12, int(round(base_hit * (0.92 + float(k) * 0.08))))
				hits.append(h_dmg)
				total_d += h_dmg
			res["hits"] = hits
			res["damage"] = total_d
			res["shield_break"] = mini(enemy_shield, 2)
			res["summary"] = "5 连落雷真伤 -%d · 强破 %d 层护盾！" % [total_d, int(res["shield_break"])]
			max_single_hit = maxi(max_single_hit, total_d)
			endless_max_hit = maxi(endless_max_hit, total_d)
		"frost":
			ult_frost_freeze_remaining = 2
			res["freeze_questions"] = 2
			res["summary"] = "冻结未来 2 题计时（FROZEN · 必触发一闪！）"
		"revenge":
			var healed_v: int = heal_hero(maxf(16.0, float(hero_max_hp) * 0.20))
			add_hero_shield(1)
			ult_revenge_next_mult = 2.0
			ult_revenge_nemesis_execute = true
			res["healed"] = healed_v
			res["shield_gained"] = 1
			res["summary"] = "回复 +%d HP · +1 护盾 · 下一击 ×2.0！" % healed_v
		"sakura":
			var cut_dmg: int = maxi(35, int(round(float(maxi(enemy_hp, enemy_max_hp)) * 0.28)))
			if enemy_hp > 0:
				cut_dmg = mini(enemy_hp, cut_dmg)
			combo += 5
			max_combo = maxi(max_combo, combo)
			res["damage"] = cut_dmg
			res["combo_gained"] = 5
			res["summary"] = "樱花风暴削血 -%d · 直接 +5 连击！" % cut_dmg
			max_single_hit = maxi(max_single_hit, cut_dmg)
			endless_max_hit = maxi(endless_max_hit, cut_dmg)
	return res


func is_frost_frozen() -> bool:
	return ult_frost_freeze_remaining > 0


func consume_frost_freeze_question() -> void:
	if ult_frost_freeze_remaining > 0:
		ult_frost_freeze_remaining -= 1


func can_trigger_flash() -> bool:
	# V5.1: cursed_hourglass retains weak flash (x1.25) instead of disabling flash outright
	return true


func get_eliminate_wrong_count() -> int:
	var n: int = 0
	if has_blessing("true_eye"):
		n += 1
	if run_mode == "daily" and bool(daily_affix.get("force_eliminate", false)):
		n += 1
	if has_relic("cursed_mirror"):
		n += 2
	return mini(2, n)


func apply_combat_start_relics() -> Dictionary:
	var lost: int = 0
	if has_relic("cursed_blood_scroll"):
		var before: int = hero_hp
		hero_hp = maxi(1, hero_hp - 8)
		lost = before - hero_hp
	return {"hp_lost": lost}


func get_cursed_relic_count() -> int:
	var n: int = 0
	for rid in relics:
		if BlessingCatalog.is_cursed_relic(rid):
			n += 1
	return n


func get_build_summary() -> Dictionary:
	var cdef: Dictionary = ClassCatalog.get_class_def(selected_class_id)
	return {
		"class_id": selected_class_id,
		"class_name": str(cdef.get("name", "雷切居合师")),
		"class_badge": str(cdef.get("badge", "◆ 居合")),
		"synergies": get_active_synergies(),
		"cursed_count": get_cursed_relic_count(),
		"max_hit": max_single_hit,
		"mastered_count": get_mastered_in_run_count(),
		"pool_size": run_pool.size(),
		"dominant_ult": get_active_ultimate(),
	}


# --- Derived Combat Stats ---

func get_floor_start_shield() -> int:
	# Per-floor refilled shield comes strictly from in-run build (+Flash 2pc stance shield)
	var s: int = bonus_floor_shield + int(get_blessing_sum("floor_shield")) + int(get_relic_sum("floor_shield"))
	if get_synergy_tier("flash") >= 2:
		s += 1
	return mini(MAX_HERO_SHIELD, s)


func get_answer_time_limit(q_type: String = "vocab_jp2zh", is_first_q: bool = false, clip_dur: float = -1.0) -> float:
	var hs: Dictionary = SaveManager.get_roguelike_base_stats()
	var base_t: float = 4.5 if run_mode == "daily" else SaveManager.get_pace_base_time()
	var t: float = base_t + float(hs.get("base_time_bonus", 0.0)) + class_time_bonus + get_blessing_sum("time_bonus")
	if has_blessing("last_stand_fury") and float(hero_hp) <= float(hero_max_hp) * 0.45:
		t += get_blessing_sum("low_hp_time")
	if is_first_q:
		t += get_relic_sum("first_q_time")
	if revenge_t2_buff_active and get_synergy_tier("revenge") >= 2:
		t += 0.3
	t += get_relic_sum("cursed_time_delta")
	if run_mode == "daily":
		t += float(daily_affix.get("time_delta", 0.0))
	# Mastery-aware learning grace.  The first encounter gets a generous window,
	# recent nemesis cards get a smaller recovery window, and mastered cards stay
	# on the standard fast parry rhythm.
	var item_seen: int = 0
	var item_is_nemesis: bool = false
	for pool_entry in run_pool:
		if str(pool_entry.get("id", "")) == last_item_id:
			item_seen = int(pool_entry.get("seen_count", 0))
			item_is_nemesis = bool(pool_entry.get("is_nemesis", false))
			break
	var mastery_tier: int = SaveManager.get_entry_fsrs_tier(last_item_id) if last_item_id != "" else 0
	if last_item_id != "" and item_seen <= 1 and mastery_tier <= 0:
		t += 1.8
	elif item_is_nemesis and mastery_tier < 2:
		t += 1.0
	# Boss domain pressure is authoritative even when a card also qualifies for
	# learning grace.  Reapply it after the adaptive bonus to keep encounter caps.
	if phase2_active:
		if phase2_domain_id == "domain_tengu_gale":
			t -= 0.5
		elif phase2_domain_id == "domain_take_thunder":
			t = minf(t, 3.6)
	if phase2_active:
		if phase2_domain_id == "domain_tengu_gale":
			t -= 0.5
		elif phase2_domain_id == "domain_take_thunder":
			t = minf(t, 3.6)
	if q_type == "audio_blind":
		t += (clip_dur if clip_dur > 0.0 else current_audio_clip_dur)
	elif q_type in ["context_cloze", "grammar_drill"]:
		t += 1.6
	elif q_type == "chunk_builder":
		t += 2.0
	return maxf(2.2, t)


func get_flash_window_sec(q_type: String = "vocab_jp2zh", clip_dur: float = -1.0) -> float:
	# V5.1 P0-4 & P0-5: Absolute wall-clock seconds, decoupled from charge_rate & steady pace!
	var base_sec: float = 1.80
	if q_type == "audio_blind":
		base_sec = (clip_dur if clip_dur > 0.0 else current_audio_clip_dur) + 1.40
	elif q_type in ["context_cloze", "grammar_drill"]:
		base_sec = 2.60
	elif q_type == "chunk_builder":
		base_sec = 3.20
	var bonus: float = get_blessing_sum("flash_window_sec")
	if get_synergy_tier("sakura") >= 2 and combo > 6:
		bonus += 0.25
	return base_sec + bonus


func get_flash_window_ratio(q_type: String = "vocab_jp2zh", time_max: float = -1.0) -> float:
	# Visual ratio helper for ATB gauge bar drawing (uses absolute seconds / time_max)
	var tm: float = time_max if time_max > 0.1 else get_answer_time_limit(q_type, false)
	return clampf(get_flash_window_sec(q_type) / maxf(0.1, tm), 0.0, 0.78)


func get_enemy_charge_rate() -> float:
	var rate: float = 1.0
	if combo >= 3 and has_blessing("ice_gaze"):
		var slow: float = clampf(get_blessing_sum("combo_slow_rate"), 0.0, 0.35)
		rate *= (1.0 - slow)
	if get_synergy_tier("frost") >= 4:
		rate *= 0.90
	return maxf(0.60, rate)


func get_discounted_price(base_price: int) -> int:
	var disc: float = clampf(get_blessing_sum("shop_discount"), 0.0, 0.35)
	return maxi(10, int(round(float(base_price) * (1.0 - disc))))


func get_effective_atk() -> float:
	var hs: Dictionary = SaveManager.get_roguelike_base_stats()
	var base: float = float(hs.get("atk", 32)) + get_relic_sum("atk")
	var hoard_bonus: float = minf(0.20, float(int(hero_gold / 40)) * 0.04) if has_relic("rel_maneki_cat") else 0.0
	return base * (1.0 + atk_bonus_pct + upgraded_blessing_bonus + hoard_bonus)


func compute_attack_damage(is_flash: bool, is_nemesis: bool, q_type: String, enemy_hp: int, enemy_max_hp: int, enemy_broken: bool, is_boss_or_elite: bool, is_boss: bool = false) -> Dictionary:
	var hs: Dictionary = SaveManager.get_roguelike_base_stats()
	# P2-4 Fix: cache low-HP check BEFORE flash_heal/nemesis_heal runs!
	var was_low_hp: bool = float(hero_hp) <= float(hero_max_hp) * 0.45
	var dmg: float = get_effective_atk()
	dmg *= (1.0 + get_blessing_sum("dmg_mult") + get_relic_sum("dmg_mult"))

	var crit_chance: float = float(hs.get("crit", 0.12)) + class_crit_bonus + crit_bonus_pct + get_blessing_sum("crit_bonus") + get_relic_sum("crit")
	var is_crit: bool = is_flash or (_rng.randf() < crit_chance)
	var extra_tags: Array[String] = []
	var thunder_dmg: int = 0
	var flash_heal: int = 0
	var nemesis_heal: int = 0
	var sakura_triggered: bool = false
	var revenge_triggered: bool = false
	var extra_shield_break: int = 0
	var flash_tier: int = get_synergy_tier("flash")
	var revenge_tier: int = get_synergy_tier("revenge")
	var sakura_tier: int = get_synergy_tier("sakura")
	var weak_flash: bool = has_relic("cursed_hourglass")

	if is_flash and can_trigger_flash():
		if weak_flash:
			dmg *= 1.25
			extra_tags.append("时砂弱闪")
		else:
			var flash_mult: float = 1.65 + class_flash_mult_bonus + get_relic_sum("flash_mult_bonus")
			if run_mode == "daily":
				flash_mult += float(daily_affix.get("flash_mult_bonus", 0.0))
			if phase2_active and phase2_domain_id == "domain_take_thunder":
				flash_mult = maxf(flash_mult, 1.95)
				extra_tags.append("天雷对刀")
			if has_blessing("iai_crit") and flash_streak >= 3:
				var iai_base: float = get_blessing_effect_value("iai_crit", "iai_streak_mult", 2.35)
				flash_mult = maxf(flash_mult, iai_base + (get_blessing_stacks("iai_crit") - 1) * 0.25)
				extra_tags.append("居合极意")
			if flash_tier >= 4 and flash_streak > 0:
				var t4_bonus: float = minf(0.42, float(flash_streak) * 0.09)
				flash_mult *= (1.0 + t4_bonus)
				extra_tags.append("天照雷域+%d%%" % int(round(t4_bonus * 100.0)))
			dmg *= flash_mult
			var thunder_bonus: float = get_blessing_sum("flash_bonus_dmg")
			if flash_tier >= 2:
				thunder_bonus += 0.20
				extra_tags.append("疾雷溅射")
			if thunder_bonus > 0.0:
				thunder_dmg = maxi(1, int(round(get_effective_atk() * thunder_bonus)))
				dmg += float(thunder_dmg)
				if not extra_tags.has("雷鸣"):
					extra_tags.append("雷鸣")
			var f_heal: float = get_blessing_sum("flash_heal")
			if f_heal > 0.0:
				flash_heal += heal_hero(f_heal)
			var execute_ratio: float = get_blessing_effect_value("execute_blade", "execute_hp_ratio", 0.35)
			if has_blessing("execute_blade") and enemy_max_hp > 0 and float(enemy_hp) / float(enemy_max_hp) <= execute_ratio:
				dmg = maxf(dmg, float(enemy_hp))
				ultimate_charge = minf(100.0, ultimate_charge + get_blessing_effect_value("execute_blade", "execute_ult_charge", 25.0))
				extra_tags.append("断钢斩杀")
	elif is_crit:
		dmg *= 1.30

	# Daily affix: heal on every right answer
	if run_mode == "daily" and int(daily_affix.get("correct_heal", 0)) > 0:
		flash_heal += heal_hero(float(daily_affix["correct_heal"]))

	if is_nemesis:
		revenge_triggered = true
		if has_blessing("nemesis_hunter"):
			var st_n: int = get_blessing_stacks("nemesis_hunter")
			dmg *= (1.7 if st_n == 1 else 2.0)
			var nh_pct: float = 0.06 if st_n == 1 else 0.11
			nemesis_heal = heal_hero(float(hero_max_hp) * nh_pct)
			extra_tags.append("宿敌猎杀")

	if was_low_hp:
		var low_mult: float = 0.0
		if has_blessing("last_stand_fury"):
			low_mult += get_blessing_sum("low_hp_dmg")
			extra_tags.append("背水狂刃")
		if run_mode == "daily":
			low_mult += float(daily_affix.get("low_hp_dmg_bonus", 0.0))
		if low_mult > 0.0:
			dmg *= (1.0 + low_mult)

	if wrath_stacks > 0 and has_blessing("wrath_charge"):
		var eff_wrath: int = mini(wrath_stacks, 2)
		dmg *= (1.0 + float(eff_wrath) * get_blessing_sum("wrath_dmg_per_stack"))
		extra_tags.append("怒火×%d" % eff_wrath)
	wrath_stacks = 0

	if has_blessing("combo_engine") and combo > 0:
		var ce_bonus: float = minf(0.80, float(combo) * get_blessing_sum("combo_dmg_pct"))
		dmg *= (1.0 + ce_bonus)

	if q_type in ["context_cloze", "chunk_builder"]:
		var sd: float = get_relic_sum("sentence_dmg") + get_blessing_sum("sentence_dmg_bonus")
		if sd > 0.0:
			dmg *= (1.0 + sd)

	if is_boss_or_elite:
		var bd: float = get_relic_sum("boss_dmg")
		if bd > 0.0:
			dmg *= (1.0 + bd)

	# V9.1: Equipped gear affixes above starter +0 baseline provide tangible combat impact & subtle feedback tags
	var g_affixes: Dictionary = hs.get("affixes", {})
	var gear_affix_bonus: float = 0.0
	var all_d_aff: float = float(g_affixes.get("all_dmg", 0.0))
	if all_d_aff > 0.0:
		gear_affix_bonus += all_d_aff * 0.18
	var morph_aff: float = maxf(0.0, float(g_affixes.get("morph_dmg", 0.0)) - 0.10)
	if morph_aff > 0.001 and q_type in ["verb_morph", "grammar_drill", "context_cloze", "chunk_builder"]:
		gear_affix_bonus += morph_aff * 0.24
	var keigo_aff: float = float(g_affixes.get("keigo_dmg", 0.0))
	if keigo_aff > 0.0 and q_type in ["keigo", "kanji", "grammar_drill"]:
		gear_affix_bonus += keigo_aff * 0.24
	var rev_aff: float = float(g_affixes.get("revenge_mult", 0.0))
	if rev_aff > 0.0 and is_nemesis:
		gear_affix_bonus += rev_aff * 0.24
	var fcrit_aff: float = float(g_affixes.get("fast_crit", 0.0))
	if fcrit_aff > 0.0 and is_flash and q_type in ["context_cloze", "chunk_builder", "grammar_drill"]:
		gear_affix_bonus += fcrit_aff * 0.20
	gear_affix_bonus = minf(gear_affix_bonus, 0.18)
	if gear_affix_bonus > 0.005:
		dmg *= (1.0 + gear_affix_bonus)
		if not extra_tags.has("装备增幅"):
			extra_tags.append("装备增幅")
	elif int(hs.get("gear_atk_bonus", 0)) > 0 and is_flash and not extra_tags.has("装备增幅"):
		extra_tags.append("装备增幅")

	# V5.1 P0-1: Unbroken enemies absorb 28% damage; broken bonus starts on NEXT hit!
	if enemy_broken:
		var brk_m: float = float(hs.get("break_mult", 1.35))
		dmg *= brk_m
		if brk_m > 1.37 and not extra_tags.has("破盾"):
			extra_tags.append("破盾")
	else:
		dmg *= UNBROKEN_DMG_MULT

	# Tsukuyomi phase 2 barrier shatter vulnerable x1.6
	if phase2_active and phase2_domain_id == "domain_tsukuyomi_eclipse" and phase2_barrier_broken:
		dmg *= 1.6
		phase2_barrier_broken = false
		extra_tags.append("结界崩裂×1.6")

	# V5.1 Revenge 2pc【修罗执念】: Next hit x1.35 after real HP loss
	if revenge_t2_buff_active and revenge_tier >= 2:
		dmg *= 1.35
		revenge_t2_buff_active = false
		revenge_triggered = true
		extra_tags.append("修罗执念×1.35")

	# V5.1 Revenge Ultimate【修罗・血怒斩】: Next hit x2.0 (execute ONLY on non-Boss nemesis!)
	if ult_revenge_next_mult > 1.0:
		dmg *= ult_revenge_next_mult
		if is_nemesis and ult_revenge_nemesis_execute and not is_boss:
			dmg = maxf(dmg, float(enemy_hp))
			extra_tags.append("血怒斩杀")
		else:
			extra_tags.append("血怒斩×2")
		ult_revenge_next_mult = 1.0
		ult_revenge_nemesis_execute = false
		revenge_triggered = true

	# V5.1 Cursed Relics Offensive Multipliers
	if has_relic("cursed_muramasa"):
		dmg *= 1.35
		extra_tags.append("妖刀村正")
	if has_relic("cursed_blood_scroll") and blood_scroll_kills > 0:
		var bs_bonus: float = minf(0.48, float(blood_scroll_kills) * 0.04)
		dmg *= (1.0 + bs_bonus)
		extra_tags.append("血契+%d%%" % int(round(bs_bonus * 100.0)))
	if has_relic("cursed_blindfold"):
		dmg *= 1.28
		extra_tags.append("修罗盲带")

	# V5.1 Sakura 2pc【落樱连舞】: Extra petal chase every 2 combo
	if sakura_tier >= 2 and combo > 0 and (combo % 2 == 0):
		var chase_d: float = maxf(12.0, get_effective_atk() * 0.25)
		dmg += chase_d
		sakura_triggered = true
		extra_tags.append("落樱连舞")

	# Sakura wave bonus every 3 combo (ATK-scaled!) + Sakura 4pc【千本樱风暴】
	if combo > 0 and (combo % 3 == 0) and (has_blessing("sakura_wave") or sakura_tier >= 4):
		var wd: float = (get_blessing_sum("wave_dmg") + get_effective_atk() * get_blessing_sum("wave_atk_ratio")) if has_blessing("sakura_wave") else (get_blessing_effect_value("sakura_wave", "wave_dmg", 25.0) + get_effective_atk() * get_blessing_effect_value("sakura_wave", "wave_atk_ratio", 0.35))
		if run_mode == "daily":
			wd += float(daily_affix.get("wave_bonus_dmg", 0.0))
		if sakura_tier >= 4:
			wd *= 1.65
			extra_shield_break += 1
			extra_tags.append("千本樱风暴")
		else:
			extra_tags.append("樱吹雪")
		dmg += wd
		sakura_triggered = true

	if dawn_hits > 0 and run_mode == "unit":
		dawn_hits -= 1
		dmg *= 1.08
		extra_tags.append("预习破晓 +8%")
	var final_dmg: int = maxi(10, int(round(dmg)))
	max_single_hit = maxi(max_single_hit, final_dmg)
	endless_max_hit = maxi(endless_max_hit, final_dmg)

	return {
		"damage": final_dmg,
		"is_crit": is_crit,
		"is_flash": is_flash and can_trigger_flash(),
		"tags": extra_tags,
		"thunder_dmg": thunder_dmg,
		"flash_heal": flash_heal,
		"nemesis_heal": nemesis_heal,
		"sakura_triggered": sakura_triggered,
		"revenge_triggered": revenge_triggered,
		"extra_shield_break": extra_shield_break,
	}


func get_shield_break_amount(q_type: String, is_flash: bool) -> int:
	var amt: int = 2 if is_flash else 1
	if q_type in ["context_cloze", "chunk_builder"]:
		amt += int(get_blessing_sum("sentence_shield_break"))
	return amt


# --- Weighted Pool Picker & Nemesis Tracking ---

func _pick_weighted_entry(candidates: Array[Dictionary]) -> Dictionary:
	if candidates.is_empty():
		return {}
	if candidates.size() == 1:
		var only: Dictionary = candidates[0]
		only["seen_count"] = int(only.get("seen_count", 0)) + 1
		last_item_id = str(only.get("id", ""))
		return only

	# V5.1 P0-7: Strict full-coverage guarantee — exhaust all unseen words first!
	var unseen: Array[Dictionary] = []
	for e in candidates:
		if int(e.get("seen_count", 0)) == 0:
			unseen.append(e)
	var pool_to_use: Array[Dictionary] = unseen if not unseen.is_empty() else candidates

	var weights: Array[float] = []
	var total_w: float = 0.0
	for e in pool_to_use:
		var w: float = 2.0
		if int(e.get("seen_count", 0)) == 0:
			w = 6.5 if bool(e.get("is_nemesis", false)) else 6.0
		else:
			if bool(e.get("is_nemesis", false)):
				w = 3.8
			elif bool(e.get("run_mastered", false)):
				w = 0.5
			else:
				w = 2.0
			if int(e.get("seen_count", 0)) >= 5:
				w *= 0.15
		if str(e.get("id", "")) == last_item_id and pool_to_use.size() > 1:
			w *= 0.12
		weights.append(w)
		total_w += w

	var roll: float = _rng.randf() * total_w
	var acc: float = 0.0
	var picked_idx: int = 0
	for i in range(weights.size()):
		acc += weights[i]
		if roll <= acc:
			picked_idx = i
			break
	var picked: Dictionary = pool_to_use[picked_idx]
	picked["seen_count"] = int(picked.get("seen_count", 0)) + 1
	last_item_id = str(picked.get("id", ""))
	return picked


func pick_next_entry() -> Dictionary:
	return _pick_weighted_entry(run_pool)


func record_question_outcome(item_id: String, correct: bool, is_flash: bool, error_reason: String = "") -> Dictionary:
	total_answered += 1
	var entry_ref: Dictionary = {}
	for i in range(run_pool.size()):
		if str(run_pool[i].get("id", "")) == item_id:
			entry_ref = run_pool[i]
			break

	if entry_ref.is_empty() and DataManager.grammar_by_id.has(item_id):
		var grammar := DataManager.get_grammar_by_id(item_id)
		entry_ref = {"surface": grammar.pattern, "level": grammar.level, "source": "grammar"}
	var label_txt: String = str(entry_ref.get("surface", item_id))
	var lv_txt: String = str(entry_ref.get("level", "N5"))
	var rule_tag: String = "rl_" + str(entry_ref.get("source", "vocab"))

	var shielded: bool = false
	var took_dmg: int = 0
	var frost_shield_gained: bool = false
	var undying_triggered: bool = false
	var eff_flash: bool = is_flash and can_trigger_flash()

	if correct:
		total_correct += 1
		combo += 1
		max_combo = maxi(max_combo, combo)
		if eff_flash:
			total_flashes += 1
			flash_streak += 1
		else:
			flash_streak = 0
			# Flash minor sustain on regular hits so newbies aren't locked out of zanshin
			if has_blessing("zanshin_heal"):
				zanshin_regular_tick += 1
				if zanshin_regular_tick % 3 == 0:
					heal_hero(6.0)
		# Sakura 2pc: first 2-combo per combat grants +1 petal shield; every 3-combo heals 7 HP
		if get_synergy_tier("sakura") >= 2:
			if combo == 2 and not sakura_shield_used_this_combat:
				sakura_shield_used_this_combat = true
				add_hero_shield(1)
			if combo % 3 == 0:
				heal_hero(7.0)
		if has_blessing("combo_shield"):
			var cs_step: int = maxi(1, int(round(get_blessing_effect_value("combo_shield", "combo_shield_step", 4.0))))
			if combo > 0 and (combo % cs_step == 0):
				add_hero_shield(get_blessing_stacks("combo_shield"))
		add_ultimate_charge(eff_flash)
		# Frost 2pc【玄冰结界】: +1 frost shield every 5 correct (4 with 4pc), max 2/combat, cap 4
		if get_synergy_tier("frost") >= 2:
			frost_t2_correct_counter += 1
			var every_n: int = 4 if get_synergy_tier("frost") >= 4 else 5
			if frost_t2_correct_counter % every_n == 0 and frost_shield_used_this_combat < 2 and hero_shield < 4:
				frost_shield_used_this_combat += 1
				add_hero_shield(1)
				frost_shield_gained = true

		if not entry_ref.is_empty():
			entry_ref["correct_count"] = int(entry_ref.get("correct_count", 0)) + 1
			if int(entry_ref.get("wrong_count", 0)) == 0 and int(entry_ref.get("correct_count", 0)) >= 2:
				entry_ref["run_mastered"] = true
			if bool(entry_ref.get("is_nemesis", false)) and int(entry_ref.get("correct_count", 0)) >= 2:
				entry_ref["is_nemesis"] = false
		if run_mode == "nemesis_boss" and item_id != "" and not nemesis_failed_ids.has(item_id):
			if not nemesis_cleared_ids.has(item_id):
				nemesis_cleared_ids.append(item_id)
	else:
		total_wrong += 1
		flash_streak = 0
		combo = 0 # V5.1 P0-3: revenge_shield no longer keeps combo on shield break!
		if has_blessing("wrath_charge"):
			wrath_stacks = mini(2, wrath_stacks + 1)
		if not entry_ref.is_empty():
			entry_ref["wrong_count"] = int(entry_ref.get("wrong_count", 0)) + 1
			entry_ref["is_nemesis"] = true
			entry_ref["run_mastered"] = false
		if run_mode == "nemesis_boss" and item_id != "":
			nemesis_cleared_ids.erase(item_id)
			if not nemesis_failed_ids.has(item_id):
				nemesis_failed_ids.append(item_id)
		SaveManager.add_nemesis_history(item_id)

		var muramasa_pierce: int = 8 if has_relic("cursed_muramasa") else 0
		if hero_shield > 0:
			var sh_loss: int = 2 if (run_mode == "endless" and current_floor >= 18) else 1
			hero_shield = maxi(0, hero_shield - sh_loss)
			shielded = true
			if muramasa_pierce > 0:
				hero_hp = maxi(0, hero_hp - muramasa_pierce)
				took_dmg = muramasa_pierce
				if get_synergy_tier("revenge") >= 2:
					revenge_t2_buff_active = true
		else:
			var tower: Dictionary = get_current_tower()
			var dmg_base: int = (ENDLESS_BASE_ATK + int(floor(float(current_floor) * 3.4))) if run_mode == "endless" else int(tower.get("atk_dmg", 16))
			# N5 lesson runs need a gentle on-ramp for first-time players.  The
			# 9-question normal wave is intentionally long, so early mistakes use
			# a 0.50 / 0.70 curve before reaching the regular tower damage.
			if run_mode == "unit" and str(tower.get("level", "")) == "N5" and current_node_type == "normal":
				var novice_scale: float = 0.50 if current_floor <= 2 else (0.70 if current_floor <= 4 else 1.0)
				dmg_base = maxi(6, int(round(float(dmg_base) * novice_scale)))
			if current_node_type == "boss":
				dmg_base += 16
			elif current_node_type == "elite":
				dmg_base += 8
			if run_mode == "daily":
				dmg_base += int(daily_affix.get("enemy_atk_delta", 0))
			dmg_base += muramasa_pierce
			took_dmg = dmg_base
			hero_hp = maxi(0, hero_hp - took_dmg)
			if get_synergy_tier("revenge") >= 2:
				revenge_t2_buff_active = true

		# V5.1 Revenge 4pc【不灭修罗身】: ONCE PER RUN lethal lock -> 1 HP + 2 shields + 100% ultimate!
		if hero_hp <= 0 and get_synergy_tier("revenge") >= 4 and not revenge_t4_used_this_run:
			revenge_t4_used_this_run = true
			hero_hp = 1
			hero_shield = mini(MAX_HERO_SHIELD, maxi(hero_shield, 2))
			ultimate_charge = 100.0
			undying_triggered = true

	SaveManager.record_answer(item_id, rule_tag, lv_txt, label_txt, correct, eff_flash, error_reason)
	return {
		"shielded": shielded,
		"took_dmg": took_dmg,
		"dead": hero_hp <= 0,
		"frost_shield_gained": frost_shield_gained,
		"undying_triggered": undying_triggered,
	}


func on_enemy_killed(is_flash_kill: bool, is_ambush: bool = false) -> int:
	kills += 1
	if has_relic("cursed_blood_scroll"):
		blood_scroll_kills += 1
	var kill_heal: float = get_blessing_sum("kill_heal")
	if kill_heal > 0.0:
		heal_hero(kill_heal)
	if is_flash_kill and has_blessing("bounty_flash"):
		bounty_flash_kills += 1
		if bounty_flash_kills % 2 == 0:
			add_hero_shield(int(round(get_blessing_effect_value("bounty_flash", "bounty_flash_shield", 1.0))))
	var eff_type: String = "elite" if is_ambush else current_node_type
	var base_g: int = 7 if eff_type == "normal" else (14 if eff_type == "elite" else 22)
	var mult: float = 1.0 + get_relic_sum("gold_mult")
	if run_mode == "daily":
		mult += float(daily_affix.get("gold_mult", 0.0))
	if is_flash_kill and has_blessing("bounty_flash"):
		mult += get_blessing_sum("flash_gold_bonus")
	if has_relic("cursed_greed"):
		mult *= 1.8
	var gained: int = int(round(float(base_g) * mult))
	hero_gold += gained
	return gained


func get_mastered_in_run_count() -> int:
	var n: int = 0
	for e in run_pool:
		if bool(e.get("run_mastered", false)):
			n += 1
	return n


func get_nemesis_entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in run_pool:
		if bool(e.get("is_nemesis", false)) or int(e.get("wrong_count", 0)) > 0:
			out.append(e)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("wrong_count", 0)) > int(b.get("wrong_count", 0))
	)
	return out


func build_revenge_pool() -> Array[Dictionary]:
	# Prioritize wrong/nemesis words first, then remaining run pool words up to POOL_SIZE
	var out: Array[Dictionary] = []
	var seen: Dictionary = {}
	for e in get_nemesis_entries():
		var copy := e.duplicate(true)
		copy["is_nemesis"] = true
		out.append(copy)
		seen[str(copy["id"])] = true
	for e in run_pool:
		if out.size() >= POOL_SIZE:
			break
		if not seen.has(str(e["id"])):
			out.append(e.duplicate(true))
			seen[str(e["id"])] = true
	return out


# --- Fast Question Generator (4 Clean High-Frequency Modes, ZERO empty/duplicate options) ---

func generate_question(node_type: String = "normal", floor_idx: int = -1, force_type: String = "") -> Dictionary:
	if floor_idx < 0:
		floor_idx = current_floor
	if run_pool.is_empty():
		start_new_run(tower_id)

	var listening := SaveManager.listening_questions_enabled()
	var q_type: String = "vocab_jp2zh" if force_type == "audio_blind" and not listening else force_type
	if q_type == "":
		var r: float = _rng.randf()
		var has_voiced: bool = listening and _has_any_voiced_in_pool()
		var has_grammar: bool = not active_unit_grammar_ids.is_empty()
		if has_grammar and (run_mode in ["unit", "promotion", "skip", "nemesis_boss"]) and r < 0.24:
			q_type = "grammar_drill"
		elif phase2_active and phase2_domain_id == "domain_orochi_tide":
			if has_voiced and r < 0.45: q_type = "audio_blind"
			elif r < 0.85: q_type = "context_cloze"
			else: q_type = "chunk_builder"
		elif run_mode == "daily" and bool(daily_affix.get("audio_blind_boost", false)) and has_voiced and r < 0.44:
			q_type = "audio_blind"
		elif node_type == "boss":
			if r < 0.30: q_type = "vocab_jp2zh"
			elif r < 0.50: q_type = "vocab_zh2jp"
			elif has_voiced and r < 0.66: q_type = "audio_blind"
			elif r < 0.84: q_type = "context_cloze"
			else: q_type = "chunk_builder"
		elif floor_idx >= 3:
			if r < 0.34: q_type = "vocab_jp2zh"
			elif r < 0.56: q_type = "vocab_zh2jp"
			elif has_voiced and r < 0.72: q_type = "audio_blind"
			elif r < 0.88: q_type = "context_cloze"
			else: q_type = "chunk_builder"
		else:
			if r < 0.38: q_type = "vocab_jp2zh"
			elif r < 0.62: q_type = "vocab_zh2jp"
			elif has_voiced and r < 0.78: q_type = "audio_blind"
			elif r < 0.90: q_type = "context_cloze"
			else: q_type = "chunk_builder"

	var furi_policy: String = SaveManager.get_furi_mode()
	var hide_furi: bool = false
	if has_relic("cursed_blindfold"):
		hide_furi = true
	elif furi_policy == "always":
		hide_furi = false
	elif furi_policy == "never":
		hide_furi = not has_blessing("furigana_lens")
	else:
		hide_furi = (floor_idx >= 4 and not has_blessing("furigana_lens") and not SaveManager.is_furigana_on())
		if phase2_active and phase2_domain_id == "domain_tamamo_fox_mist" and not has_blessing("furigana_lens"):
			hide_furi = true
		if run_mode == "daily" and bool(daily_affix.get("hide_furi", false)) and not has_blessing("furigana_lens"):
			hide_furi = true

	match q_type:
		"grammar_drill":
			return _build_grammar_drill()
		"audio_blind":
			return _build_audio_blind()
		"vocab_zh2jp":
			var ez: Dictionary = pick_next_entry()
			return _build_vocab_zh2jp(ez, floor_idx)
		"context_cloze":
			var ec: Dictionary = run_pool[0] if not run_pool.is_empty() else {}
			return _build_context_cloze(ec, floor_idx)
		"chunk_builder":
			var eck: Dictionary = run_pool[0] if not run_pool.is_empty() else {}
			return _build_chunk_builder(eck)
		_:
			var ej: Dictionary = pick_next_entry()
			return _build_vocab_jp2zh(ej, floor_idx, hide_furi)


func _build_grammar_drill(forced_gid: String = "") -> Dictionary:
	# V6.0: Real 511 grammar points directly injected into live combat!
	var g_item: Dictionary = {}
	if forced_gid != "":
		g_item = DataManager.get_grammar_by_id(forced_gid)
	elif not active_unit_grammar_ids.is_empty():
		var fresh: Array[String] = []
		for gid in active_unit_grammar_ids:
			if not _used_grammar_ids.has(gid) and not DataManager.get_grammar_by_id(gid).is_empty():
				fresh.append(gid)
		if fresh.is_empty():
			_used_grammar_ids.clear()
			for gid2 in active_unit_grammar_ids:
				if not DataManager.get_grammar_by_id(gid2).is_empty():
					fresh.append(gid2)
		if not fresh.is_empty():
			var chosen_id: String = fresh[_rng.randi_range(0, fresh.size() - 1)]
			_used_grammar_ids.append(chosen_id)
			g_item = DataManager.get_grammar_by_id(chosen_id)
	if g_item.is_empty():
		var fb_lv: String = active_unit_tier.to_upper() if active_unit_tier in ["n5", "n4", "n3", "n2", "n1"] else str(get_current_tower().get("level", "N5"))
		if fb_lv in ["KANA", "REVENGE", ""]:
			fb_lv = "N5"
		var fb_list: Array[Dictionary] = DataManager.get_grammar_for_level(fb_lv)
		if not fb_list.is_empty():
			g_item = fb_list[_rng.randi_range(0, fb_list.size() - 1)]
	if g_item.is_empty():
		return _build_vocab_jp2zh(pick_next_entry(), current_floor, false)

	var gid_s: String = str(g_item.get("id", ""))
	var pat: String = str(g_item.get("pattern", "")).strip_edges()
	var meaning: String = str(g_item.get("meaning", "")).strip_edges()
	var conn: String = str(g_item.get("connection", "")).strip_edges()
	var ex_jp: String = str(g_item.get("example_jp", "")).strip_edges()
	var ex_zh: String = str(g_item.get("example_zh", "")).strip_edges()
	var lv_s: String = str(g_item.get("level", "N5")).to_upper()

	# Clean concise option label (no trailing period clutter, <=24 chars)
	var clean_meaning := func(raw_m: String) -> String:
		var s: String = raw_m.strip_edges()
		if s.ends_with("。") or s.ends_with("."):
			s = s.substr(0, s.length() - 1).strip_edges()
		if s.length() > 22:
			var parts: PackedStringArray = s.split("，")
			if parts.size() >= 2 and parts[0].length() >= 4:
				s = parts[0].strip_edges()
		return s

	var correct_txt: String = clean_meaning.call(meaning)
	var opts: Array[String] = [correct_txt]
	var same_lv: Array[Dictionary] = DataManager.get_grammar_for_level(lv_s).duplicate()
	_shuffle_with_rng(same_lv)
	for dg in same_lv:
		if opts.size() >= 4:
			break
		if str(dg.get("id", "")) == gid_s:
			continue
		var dm_s: String = clean_meaning.call(str(dg.get("meaning", "")))
		if dm_s != "" and not opts.has(dm_s) and not _is_meaning_too_similar(dm_s, correct_txt):
			opts.append(dm_s)
	# Safety fill from all grammar if needed
	if opts.size() < 4:
		var all_g: Array[Dictionary] = DataManager.all_grammar.duplicate()
		_shuffle_with_rng(all_g)
		for dg2 in all_g:
			if opts.size() >= 4:
				break
			var dm2: String = clean_meaning.call(str(dg2.get("meaning", "")))
			if dm2 != "" and not opts.has(dm2) and not _is_meaning_too_similar(dm2, correct_txt):
				opts.append(dm2)
	_shuffle_with_rng(opts)

	return {
		"type": "grammar_drill",
		"badge": "语法 · 句型斩破",
		"prompt_main": pat,
		"prompt_reading": "",
		"prompt_sub": ex_jp if ex_jp != "" else conn,
		"connection_hint": conn,
		"pitch_label": "%s 语法" % lv_s,
		"options": opts,
		"answer_idx": opts.find(correct_txt),
		"chunks": [],
		"chunk_answer": [],
		"audio_key": gid_s,
		"audio_text": ex_jp if ex_jp != "" else pat,
		"explain_short": "%s（%s）· %s%s" % [pat, conn, meaning, (" 例：" + ex_zh) if ex_zh != "" else ""],
		"item_id": gid_s,
		"is_nemesis": SaveManager.get_nemesis_history().has(gid_s),
		"is_review": false,
		"base_time": get_answer_time_limit("grammar_drill"),
		"flash_sec": get_flash_window_sec("grammar_drill"),
	}


func _has_any_voiced_in_pool() -> bool:
	for e in run_pool:
		if VoicePlayer.has_clip(str(e.get("id", ""))):
			return true
	return false


func get_audio_coverage() -> Dictionary:
	var total: int = run_pool.size()
	var voiced: int = 0
	for e in run_pool:
		if VoicePlayer.has_clip(str(e.get("id", ""))):
			voiced += 1
	return {"voiced": voiced, "total": total, "ratio": (float(voiced) / float(maxi(1, total)))}


static func _format_explain_short(surface: String, reading: String, pitch_label: String, meaning: String) -> String:
	var s: String = surface.strip_edges()
	var r: String = reading.strip_edges()
	var p: String = pitch_label.strip_edges()
	var m: String = meaning.strip_edges()
	var head: String = s
	if r != "" and r != s and r != m:
		head += "（%s）" % r
	if p != "" and p != s and p != m:
		head += " " + p
	if m != "" and m != s and m != r:
		return "%s · %s" % [head, m]
	return head


func _build_audio_blind() -> Dictionary:
	# HARD RULE: ONLY pick entries guaranteed to have an offline MP3 clip in audio_manifest.json!
	var voiced_pool: Array[Dictionary] = []
	for e in run_pool:
		if VoicePlayer.has_clip(str(e.get("id", ""))):
			voiced_pool.append(e)
	if voiced_pool.size() < 4:
		# High-tier lessons with sparse offline audio stay teachable.  Switch to a
		# text-based drill instead of repeatedly recycling the same few clips.
		return _build_context_cloze(pick_next_entry(), current_floor)

	# V5.1 P0-7: Reuse weighted full-coverage scheduler (prioritize unseen & nemesis voiced words!)
	var target: Dictionary = _pick_weighted_entry(voiced_pool)
	var clip_dur: float = VoicePlayer.get_clip_duration(str(target["id"]), 1.50)
	current_audio_clip_dur = clip_dur

	var correct_zh: String = str(target.get("meaning", "")).strip_edges()
	var distractors: Array[String] = _gather_meaning_distractors(target, 3)
	var opts: Array[String] = [correct_zh]
	for d in distractors:
		opts.append(d)
	_shuffle_with_rng(opts)

	var pos_map: Dictionary = {"verb": "动词", "adj": "形容词", "adv": "副词", "noun": "名词", "kana": "五十音", "pitch": "音调词"}
	var pos_lbl: String = str(pos_map.get(str(target.get("pos_bucket", "noun")), "词条"))
	var lv_lbl: String = "入门" if str(target.get("level", "")) == "KANA" else str(target.get("level", "N5"))
	var is_kana: bool = str(target.get("pos_bucket", "")) == "kana"
	var v_lbl: String = VoicePlayer.get_voice_label(str(target["id"]))
	var v_hint: String = ("东京" + v_lbl) if v_lbl != "" else "标准日语"

	return {
		"type": "audio_blind",
		"badge": "盲听 · 听音辨斩",
		"prompt_main": "听音辨假名" if is_kana else "听音辨词义",
		"prompt_reading": "",
		"prompt_sub": "听清%s后，在倒计时内选出正确答案" % v_hint,
		"pitch_label": "%s · %s" % [lv_lbl, pos_lbl],
		"options": opts,
		"answer_idx": opts.find(correct_zh),
		"chunks": [],
		"chunk_answer": [],
		"audio_key": str(target["id"]),
		"audio_text": str(target.get("reading", target.get("surface", ""))),
		"reveal_surface": str(target.get("surface", "")),
		"reveal_reading": str(target.get("reading", "")),
		"explain_short": _format_explain_short(str(target["surface"]), str(target["reading"]), str(target.get("pitch_label", "")), correct_zh),
		"item_id": str(target["id"]),
		"is_nemesis": bool(target.get("is_nemesis", false)),
		"is_review": bool(target.get("is_review", false)),
		"clip_dur": clip_dur,
		"base_time": get_answer_time_limit("audio_blind", false, clip_dur),
		"flash_sec": get_flash_window_sec("audio_blind", clip_dur),
	}


func _build_vocab_jp2zh(entry: Dictionary, floor_idx: int, hide_furi: bool) -> Dictionary:
	var correct_zh: String = str(entry.get("meaning", "")).strip_edges()
	var distractors: Array[String] = _gather_meaning_distractors(entry, 3)
	var opts: Array[String] = [correct_zh]
	for d in distractors:
		opts.append(d)
	_shuffle_with_rng(opts)
	var ans_idx: int = opts.find(correct_zh)

	var reading_txt: String = str(entry.get("reading", "")).strip_edges()
	var show_reading: String = "" if (hide_furi and reading_txt != str(entry.get("surface", ""))) else reading_txt
	if has_blessing("furigana_lens") and not has_relic("cursed_blindfold"):
		show_reading = reading_txt
	if has_relic("cursed_blindfold"):
		show_reading = ""
	if SaveManager.get_furi_mode() == "auto" and floor_idx >= 4 and not has_blessing("furigana_lens") and _has_kanji(str(entry.get("surface", ""))):
		show_reading = ""
	# Never leak romaji reading directly when the answer itself is the romaji (basic kana cards)!
	if str(entry.get("pos_bucket", "")) == "kana" or show_reading == correct_zh:
		show_reading = ""

	return {
		"type": "vocab_jp2zh",
		"badge": "一闪 · 极速识词",
		"prompt_main": str(entry.get("surface", "")),
		"prompt_reading": show_reading,
		"prompt_sub": "选择最准确的中文释义",
		"pitch_label": str(entry.get("pitch_label", "")),
		"options": opts,
		"answer_idx": ans_idx,
		"chunks": [],
		"chunk_answer": [],
		"audio_key": str(entry["id"]),
		"audio_text": str(entry.get("reading", entry.get("surface", ""))),
		"explain_short": _format_explain_short(str(entry["surface"]), str(entry["reading"]), str(entry.get("pitch_label", "")), correct_zh),
		"item_id": str(entry["id"]),
		"is_nemesis": bool(entry.get("is_nemesis", false)),
		"is_review": bool(entry.get("is_review", false)),
		"base_time": get_answer_time_limit("vocab_jp2zh"),
	}


func _build_vocab_zh2jp(entry: Dictionary, floor_idx: int) -> Dictionary:
	var show_furi: bool = (floor_idx < 4 or has_blessing("furigana_lens")) and not has_relic("cursed_blindfold")
	var correct_jp: String = _format_jp_option(entry, show_furi)
	var distractor_entries: Array[Dictionary] = _gather_entry_distractors(entry, 3)
	var opts: Array[String] = [correct_jp]
	for de in distractor_entries:
		var lbl: String = _format_jp_option(de, show_furi)
		if lbl != "" and not opts.has(lbl):
			opts.append(lbl)
	# Ensure strictly 4 unique options
	if opts.size() < 4:
		for v in DataManager.vocab_by_level.get("N5", []):
			if opts.size() >= 4:
				break
			var lbl2: String = str(v.get("surface", "")).strip_edges()
			if lbl2 != "" and not opts.has(lbl2):
				opts.append(lbl2)
	_shuffle_with_rng(opts)
	var ans_idx: int = opts.find(correct_jp)

	return {
		"type": "vocab_zh2jp",
		"badge": "回响 · 反向秒斩",
		"prompt_main": str(entry.get("meaning", "")),
		"prompt_reading": "",
		"prompt_sub": "快速选出对应的日语表达",
		"pitch_label": str(entry.get("level", "")),
		"options": opts,
		"answer_idx": ans_idx,
		"chunks": [],
		"chunk_answer": [],
		"audio_key": str(entry["id"]),
		"audio_text": str(entry.get("reading", entry.get("surface", ""))),
		"explain_short": _format_explain_short(str(entry["surface"]), str(entry["reading"]), str(entry.get("pitch_label", "")), str(entry["meaning"])),
		"item_id": str(entry["id"]),
		"is_nemesis": bool(entry.get("is_nemesis", false)),
		"is_review": bool(entry.get("is_review", false)),
		"base_time": get_answer_time_limit("vocab_zh2jp"),
	}


func _build_context_cloze(entry: Dictionary, _floor_idx: int) -> Dictionary:
	var lv: String = str(get_current_tower().get("level", entry.get("level", "N5")))
	if lv == "REVENGE":
		lv = str(entry.get("level", "N5"))
		if lv in ["KANA", "REVENGE"]:
			lv = "N5"

	# Primary source (V3.5): curated, validated data/roguelike_drills.json (zero overlap, 184 drills)
	var d_pool: Array[Dictionary] = _unit_drill_pool("cloze", lv)
	if d_pool.is_empty():
		d_pool = DataManager.get_roguelike_cloze_for_level(lv)
	if not d_pool.is_empty():
		var fresh: Array[Dictionary] = []
		for d in d_pool:
			if not _used_cloze_ids.has(str(d.get("id", ""))):
				fresh.append(d)
		if fresh.is_empty():
			# Reset used IDs for this level when exhausted
			_used_cloze_ids.clear()
			fresh = d_pool.duplicate()
		var pick: Dictionary = fresh[_rng.randi_range(0, fresh.size() - 1)]
		var pick_id: String = str(pick.get("id", ""))
		_used_cloze_ids.append(pick_id)
		var ans_str: String = str(pick.get("answer", "")).strip_edges()
		var opts_d: Array[String] = []
		for od in pick.get("options", []):
			var s: String = str(od).strip_edges()
			if s != "" and not opts_d.has(s):
				opts_d.append(s)
		if not opts_d.has(ans_str):
			opts_d.push_front(ans_str)
		_shuffle_with_rng(opts_d)
		return {
			"type": "context_cloze",
			"badge": "语境 · 助词填空" if lv == "KANA" else "语境 · 语法秒填",
			"prompt_main": str(pick.get("prompt", "")),
			"prompt_reading": "",
			"prompt_sub": str(pick.get("zh", "")),
			"pitch_label": ("入门" if lv == "KANA" else lv) + " 语境",
			"options": opts_d,
			"answer_idx": opts_d.find(ans_str),
			"chunks": [],
			"chunk_answer": [],
			"audio_key": pick_id,
			"audio_text": str(pick.get("prompt", "")).replace("【　　】", ans_str),
			"explain_short": "%s · %s" % [ans_str, str(pick.get("tip", pick.get("zh", "")))],
			"item_id": pick_id,
			"is_nemesis": SaveManager.get_nemesis_history().has(pick_id),
			"base_time": get_answer_time_limit("context_cloze"),
		}

	# Fallback: Grammar example cloze using single safe replacement (never replace inside です!)
	var g_lv: String = "N5" if lv == "KANA" else lv
	var g_pool: Array[Dictionary] = DataManager.get_grammar_for_level(g_lv)
	if not g_pool.is_empty():
		var gd: Dictionary = g_pool[_rng.randi_range(0, g_pool.size() - 1)]
		var ex_jp: String = str(gd.get("example_jp", "")).strip_edges()
		var pat: String = str(gd.get("pattern", "")).strip_edges()
		var core: String = pat.replace("～", "").replace("〜", "").replace("・", "").strip_edges()
		if core.contains("（"):
			core = core.split("（")[0].strip_edges()
		var pos_idx: int = ex_jp.find(core) if core.length() >= 2 else -1
		if pos_idx >= 0:
			var cloze_jp: String = ex_jp.substr(0, pos_idx) + "【　　】" + ex_jp.substr(pos_idx + core.length())
			var opts_g: Array[String] = [core]
			for fb_p in ["ので", "のに", "ながら", "ように", "ために", "ばかり", "ところ", "とおりに"]:
				if opts_g.size() >= 4:
					break
				if fb_p != core and not _is_text_overlapping(fb_p, opts_g):
					opts_g.append(fb_p)
			_shuffle_with_rng(opts_g)
			return {
				"type": "context_cloze",
				"badge": "语境 · 语法秒填",
				"prompt_main": cloze_jp,
				"prompt_reading": "",
				"prompt_sub": str(gd.get("example_zh", "")),
				"pitch_label": g_lv + " 语法",
				"options": opts_g,
				"answer_idx": opts_g.find(core),
				"chunks": [],
				"chunk_answer": [],
				"explain_short": "%s · %s" % [pat, str(gd.get("meaning", ""))],
				"connection_hint": str(gd.get("connection", "")),
				"audio_key": str(gd["id"]),
				"audio_text": str(gd.get("example_jp", "")),
				"item_id": str(gd["id"]),
				"is_nemesis": SaveManager.get_nemesis_history().has(str(gd.id)),
				"base_time": get_answer_time_limit("context_cloze"),
			}

	return _build_vocab_jp2zh(entry, _floor_idx, false)


func _build_chunk_builder(entry: Dictionary) -> Dictionary:
	var lv: String = str(get_current_tower().get("level", entry.get("level", "N5")))
	if lv == "REVENGE":
		lv = str(entry.get("level", "N5"))
		if lv == "REVENGE":
			lv = "N5"

	# Primary source (V3.5): curated data/roguelike_drills.json chunks (112 authentic sentences)
	var cands: Array[Dictionary] = _unit_drill_pool("chunk", lv)
	if cands.is_empty():
		cands = DataManager.get_roguelike_chunks_for_level(lv)
	if cands.is_empty():
		for cs in CHUNK_SENTENCES:
			if str(cs["level"]) == lv:
				cands.append(cs)
	if cands.is_empty():
		cands = CHUNK_SENTENCES.duplicate()

	var fresh: Array[Dictionary] = []
	for c in cands:
		if not _used_chunk_ids.has(str(c.get("id", ""))):
			fresh.append(c)
	if fresh.is_empty():
		_used_chunk_ids.clear()
		fresh = cands.duplicate()

	var pick: Dictionary = fresh[_rng.randi_range(0, fresh.size() - 1)]
	var pick_id: String = str(pick.get("id", entry.get("id", "")))
	_used_chunk_ids.append(pick_id)

	var answer_chunks: Array[String] = []
	for ch in pick["chunks"]:
		answer_chunks.append(str(ch))
	var shuffled: Array[String] = answer_chunks.duplicate()
	# Ensure shuffled differs from answer order when size >= 2
	for _try in range(6):
		_shuffle_with_rng(shuffled)
		if shuffled != answer_chunks:
			break
	var full_jp: String = "".join(PackedStringArray(answer_chunks))
	var tip_txt: String = str(pick.get("tip", ""))

	return {
		"type": "chunk_builder",
		"badge": "连斩 · 语序拼句",
		"prompt_main": str(pick["zh"]),
		"prompt_reading": "",
		"prompt_sub": "按语序连续点按下方词块拼出句子",
		"pitch_label": "入门" if str(pick["level"]) == "KANA" else str(pick["level"]),
		"options": [],
		"answer_idx": -1,
		"chunks": shuffled,
		"chunk_answer": answer_chunks,
		"audio_key": pick_id,
		"audio_text": full_jp,
		"explain_short": ("%s · %s" % [full_jp, tip_txt if tip_txt != "" else str(pick["zh"])]),
		"item_id": pick_id,
		"is_nemesis": SaveManager.get_nemesis_history().has(pick_id),
		"base_time": get_answer_time_limit("chunk_builder"),
	}


func _is_text_overlapping(cand: String, existing: Array) -> bool:
	var c: String = cand.strip_edges()
	for ex_var in existing:
		var e: String = str(ex_var).strip_edges()
		if e == c:
			return true
		if c.length() >= 2 and e.length() >= 2 and (c.contains(e) or e.contains(c)):
			return true
	return false


func _is_meaning_too_similar(a: String, b: String) -> bool:
	var ca: String = a.strip_edges().to_lower()
	var cb: String = b.strip_edges().to_lower()
	if ca == "" or cb == "" or ca == cb:
		return true
	# Only check substring containment on meanings >= 2 chars (or exact match for romaji)
	if ca.length() >= 2 and cb.length() >= 2 and (ca.contains(cb) or cb.contains(ca)):
		return true
	return false


func _gather_meaning_distractors(target: Dictionary, needed: int) -> Array[String]:
	var target_m: String = str(target.get("meaning", "")).strip_edges()
	var target_pos: String = str(target.get("pos_bucket", "noun"))
	var target_len: int = target_m.length()
	var target_lv: String = str(target.get("level", "N5"))
	var out: Array[String] = []

	# Special clean handling for KANA tower: NEVER mix romaji ("ka") with Chinese words ("樱花")!
	if target_pos == "kana" or target_lv == "KANA" and target_pos == "kana":
		var kana_cands: Array[String] = []
		for b in DataManager.get_basic_kana():
			var rom: String = str(b.get("romaji", "")).strip_edges()
			if rom != "" and rom != target_m and not kana_cands.has(rom):
				kana_cands.append(rom)
		_shuffle_with_rng(kana_cands)
		for rc in kana_cands:
			if out.size() >= needed:
				break
			out.append(rc)
		return out
	if target_pos == "pitch":
		var pitch_cands: Array[String] = []
		for p in DataManager.get_pitch_pairs():
			var pm: String = str(p.get("meaning", "")).strip_edges()
			if pm.contains("（"):
				pm = pm.split("（")[0].strip_edges()
			if pm != "" and _has_cjk(pm) and not _is_meaning_too_similar(pm, target_m) and not pitch_cands.has(pm):
				pitch_cands.append(pm)
		_shuffle_with_rng(pitch_cands)
		for pmc in pitch_cands:
			if out.size() >= needed:
				break
			if not _is_text_overlapping(pmc, out):
				out.append(pmc)
		return out

	# Pass 1: run_pool with SAME pos_bucket AND similar length (<= 3 chars diff)
	var pool_copy: Array[Dictionary] = run_pool.duplicate()
	_shuffle_with_rng(pool_copy)
	for e in pool_copy:
		if out.size() >= needed:
			break
		if str(e.get("pos_bucket", "")) != target_pos:
			continue
		var m: String = str(e.get("meaning", "")).strip_edges()
		if absi(m.length() - target_len) <= 3 and not _is_meaning_too_similar(m, target_m) and not _is_text_overlapping(m, out):
			out.append(m)

	# Pass 2: same JLPT level vocab DB with SAME pos_bucket AND similar length (<= 3 chars diff)
	var db_lv: String = "N5" if target_lv in ["KANA", "REVENGE"] else target_lv
	var src: Array = DataManager.vocab_by_level.get(db_lv, DataManager.all_vocab)
	if out.size() < needed and not src.is_empty():
		var guard: int = 0
		while out.size() < needed and guard < 180:
			guard += 1
			var v: Dictionary = src[_rng.randi_range(0, src.size() - 1)]
			var m2: String = _clean_meaning(v)
			if m2 == "" or not _has_cjk(m2) or m2.length() > 14:
				continue
			if _infer_pos_bucket(v, str(v.get("surface", "")), str(v.get("reading", "")), m2) != target_pos:
				continue
			if absi(m2.length() - target_len) <= 3 and not _is_meaning_too_similar(m2, target_m) and not _is_text_overlapping(m2, out):
				out.append(m2)

	# Pass 3: relaxed length (<= 5 chars diff) same level any POS
	if out.size() < needed and not src.is_empty():
		var guard2: int = 0
		while out.size() < needed and guard2 < 120:
			guard2 += 1
			var v2: Dictionary = src[_rng.randi_range(0, src.size() - 1)]
			var m3: String = _clean_meaning(v2)
			if m3 == "" or not _has_cjk(m3) or m3.length() > 14:
				continue
			if absi(m3.length() - target_len) <= 5 and not _is_meaning_too_similar(m3, target_m) and not _is_text_overlapping(m3, out):
				out.append(m3)

	# Final safety net (still avoids substring overlap & empty/dirty values)
	if out.size() < needed and not src.is_empty():
		var guard3: int = 0
		while out.size() < needed and guard3 < 140:
			guard3 += 1
			var v3: Dictionary = src[_rng.randi_range(0, src.size() - 1)]
			var m4: String = _clean_meaning(v3)
			if m4 != "" and _has_cjk(m4) and not _is_meaning_too_similar(m4, target_m) and not _is_text_overlapping(m4, out) and m4.length() <= 16:
				out.append(m4)
	return out


func _gather_entry_distractors(target: Dictionary, needed: int) -> Array[Dictionary]:
	var target_s: String = str(target.get("surface", "")).strip_edges()
	var target_pos: String = str(target.get("pos_bucket", "noun"))
	var target_lv: String = str(target.get("level", "N5"))
	var target_len: int = target_s.length()
	var out: Array[Dictionary] = []
	var used_s: Dictionary = {target_s: true}
	var used_list: Array[String] = [target_s]

	# Keep KANA tower homogeneous (kana with kana, pitch with pitch)
	if target_pos in ["kana", "pitch"]:
		var pool_k: Array[Dictionary] = _collect_kana_entries()
		_shuffle_with_rng(pool_k)
		for ke in pool_k:
			if out.size() >= needed:
				break
			var ks: String = str(ke.get("surface", "")).strip_edges()
			if str(ke.get("pos_bucket", "")) == target_pos and ks != "" and not used_s.has(ks) and not _is_text_overlapping(ks, used_list):
				out.append(ke)
				used_s[ks] = true
				used_list.append(ks)
		return out

	# Pass 1: run_pool with same POS
	var pool_copy: Array[Dictionary] = run_pool.duplicate()
	_shuffle_with_rng(pool_copy)
	for e in pool_copy:
		if out.size() >= needed:
			break
		var s: String = str(e.get("surface", "")).strip_edges()
		if str(e.get("pos_bucket", "")) == target_pos and absi(s.length() - target_len) <= 3 and s != "" and not used_s.has(s) and not _is_text_overlapping(s, used_list):
			out.append(e)
			used_s[s] = true
			used_list.append(s)

	# Pass 2: same level vocab DB with same POS & close length
	var db_lv: String = "N5" if target_lv in ["KANA", "REVENGE"] else target_lv
	var src: Array = DataManager.vocab_by_level.get(db_lv, DataManager.all_vocab)
	if out.size() < needed and not src.is_empty():
		var guard: int = 0
		while out.size() < needed and guard < 160:
			guard += 1
			var v: Dictionary = src[_rng.randi_range(0, src.size() - 1)]
			var s2: String = str(v.get("surface", "")).strip_edges()
			var m2: String = _clean_meaning(v)
			if s2 == "" or m2 == "" or not _has_cjk(m2) or used_s.has(s2) or _is_text_overlapping(s2, used_list):
				continue
			if _infer_pos_bucket(v, s2, str(v.get("reading", s2)), m2) == target_pos and absi(s2.length() - target_len) <= 3:
				out.append(_normalize_pool_entry({"id": str(v.get("id", "")), "surface": s2, "reading": str(v.get("reading", s2)), "meaning": m2, "level": db_lv, "pos_bucket": target_pos}))
				used_s[s2] = true
				used_list.append(s2)

	# Final fallback
	if out.size() < needed and not src.is_empty():
		var guard2: int = 0
		while out.size() < needed and guard2 < 100:
			guard2 += 1
			var v2: Dictionary = src[_rng.randi_range(0, src.size() - 1)]
			var s3: String = str(v2.get("surface", "")).strip_edges()
			if s3 != "" and not used_s.has(s3) and not _is_text_overlapping(s3, used_list):
				out.append(_normalize_pool_entry({"id": str(v2.get("id", "")), "surface": s3, "reading": str(v2.get("reading", s3)), "meaning": _clean_meaning(v2), "level": db_lv}))
				used_s[s3] = true
				used_list.append(s3)
	return out


func _format_jp_option(e: Dictionary, show_furi: bool) -> String:
	var s: String = str(e.get("surface", "")).strip_edges()
	var r: String = str(e.get("reading", "")).strip_edges()
	if show_furi and r != "" and r != s and _has_kanji(s):
		return "%s\n（%s）" % [s, r]
	return s


func _has_kanji(txt: String) -> bool:
	for i in range(txt.length()):
		var cp: int = txt.unicode_at(i)
		if cp >= 0x4E00 and cp <= 0x9FFF:
			return true
	return false


# --- Campfire & Shop Mechanics ---

func campfire_rest() -> int:
	if has_relic("cursed_greed"):
		return 0
	var pct: float = 0.40 + get_relic_sum("campfire_heal_bonus")
	var healed: int = heal_hero(maxf(15.0, float(hero_max_hp) * pct))
	# V5.1: Campfire rest also purifies 1 nemesis word for meaningful rest-vs-forge choice
	for e in run_pool:
		if bool(e.get("is_nemesis", false)):
			e["is_nemesis"] = false
			e["correct_count"] = maxi(int(e.get("correct_count", 0)), 1)
			break
	return healed


# --- V3.5 Mystery Event Room Mechanics ---

func roll_blessing_by_rarity(target_rarities: Array) -> Dictionary:
	var pool: Array[Dictionary] = []
	for b in BlessingCatalog.BLESSINGS:
		var bid: String = str(b["id"])
		if int(blessings.get(bid, 0)) < int(b.get("max_stacks", 1)) and target_rarities.has(str(b["rarity"])):
			pool.append(b)
	if pool.is_empty():
		var fallback: Array[Dictionary] = BlessingCatalog.roll_blessing_choices(blessings, 1, _rng)
		return fallback[0] if not fallback.is_empty() else {}
	return pool[_rng.randi_range(0, pool.size() - 1)].duplicate(true)


func roll_relic_by_rarity(target_rarities: Array) -> Dictionary:
	var pool: Array[Dictionary] = []
	for r in BlessingCatalog.RELICS:
		if not relics.has(str(r["id"])) and target_rarities.has(str(r["rarity"])):
			pool.append(r)
	if pool.is_empty():
		return BlessingCatalog.roll_relic(relics, _rng)
	return pool[_rng.randi_range(0, pool.size() - 1)].duplicate(true)


func get_upgradeable_blessings() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for bid in blessings.keys():
		var meta: Dictionary = BlessingCatalog.get_blessing(str(bid))
		if meta.is_empty():
			continue
		var cur: int = int(blessings[bid])
		if cur > 0 and cur < int(meta.get("max_stacks", 1)):
			var copy := meta.duplicate(true)
			copy["cur_stacks"] = cur
			out.append(copy)
	return out


func upgrade_blessing_by_id(bid: String) -> Dictionary:
	var meta: Dictionary = BlessingCatalog.get_blessing(bid)
	if meta.is_empty():
		return {"ok": false, "msg": "祝福不存在"}
	var cur: int = get_blessing_stacks(bid)
	var mx: int = int(meta.get("max_stacks", 1))
	if cur >= mx:
		return {"ok": false, "msg": "已达最大叠加层数"}
	apply_blessing(bid)
	return {"ok": true, "msg": "「%s」强化至 ×%d！" % [str(meta["name"]), get_blessing_stacks(bid)]}


func resolve_event_choice(event_id: String, choice_id: String) -> Dictionary:
	var res: Dictionary = {"ok": true, "action": "done", "title": "奇遇收获", "msg": "", "extra": {}}
	match event_id:
		"ev_inari_lottery":
			if choice_id == "shake_lot":
				if _rng.randf() < 0.70:
					var b: Dictionary = roll_blessing_by_rarity(["rare", "epic"])
					if not b.is_empty():
						apply_blessing(str(b["id"]))
						res["title"] = "大吉 · 狐神赐福"
						res["msg"] = "获得祝福「%s」：%s" % [str(b["name"]), str(b["short_desc"])]
					else:
						hero_gold += 55
						res["msg"] = "祝福已满，狐神改赐 55G 金币！"
				else:
					var dmg: int = mini(maxi(0, hero_hp - 1), 22)
					hero_hp = maxi(1, hero_hp - dmg)
					hero_gold += 55
					res["title"] = "凶吉相依 · 破财得财"
					res["msg"] = "遭狐火灼伤 -%d HP，但获赠 55G 压惊金！" % dmg
			else:
				if hero_gold >= 20:
					hero_gold -= 20
					add_hero_shield(2)
					var healed_in: int = heal_hero(20.0)
					res["title"] = "诚心祈福"
					res["msg"] = "献上 20G，获 +2 层护盾并回复 %d HP！" % healed_in
				else:
					hero_gold += 15
					res["title"] = "结缘回礼"
					res["msg"] = "身上不足 20G，巫女反而赠你 15G 路费。"
		"ev_kyoto_teahouse":
			if choice_id == "matcha_rest":
				if hero_hp >= hero_max_hp:
					add_hero_shield(1)
					res["title"] = "茶香凝神"
					res["msg"] = "气血充盈！改获 +1 层护盾迎战强敌。"
				else:
					var healed_t: int = heal_hero(float(hero_max_hp) * 0.40)
					res["title"] = "宇治抹茶"
					res["msg"] = "暖茶入喉，回复 %d HP！" % healed_t
			else:
				if hero_gold < 28:
					return {"ok": false, "action": "stay", "title": "金币不足", "msg": "研习错题录需要 28G（当前 %dG）。" % hero_gold}
				hero_gold -= 28
				crit_bonus_pct += 0.12
				var cured: int = 0
				for e in run_pool:
					if cured >= 2:
						break
					if bool(e.get("is_nemesis", false)):
						e["is_nemesis"] = false
						e["correct_count"] = maxi(int(e.get("correct_count", 0)), 1)
						cured += 1
				res["title"] = "洞悉宿敌"
				res["msg"] = "化解 %d 个宿敌词，本局暴击率永久 +12%%！" % cured
		"ev_kengo_duel":
			if choice_id == "accept_duel":
				res["action"] = "duel"
				res["extra"] = {"question": generate_duel_question()}
				res["title"] = "剑豪踢馆"
				res["msg"] = "超纲 4.5s 接招！"
			else:
				hero_gold += 45
				res["title"] = "拱手避战"
				res["msg"] = "稳妥离开，获 45G 路费。"
		"ev_old_bookstall":
			if choice_id == "mend_scroll":
				var aided: int = 0
				for e in run_pool:
					if aided >= 2:
						break
					if not bool(e.get("run_mastered", false)):
						e["correct_count"] = int(e.get("correct_count", 0)) + 1
						e["is_nemesis"] = false
						aided += 1
				var healed_bk: int = heal_hero(15.0)
				res["title"] = "残卷修补"
				res["msg"] = "加护 %d 个词条并回复 %d HP！" % [aided, healed_bk]
			else:
				if hero_gold < 30:
					return {"ok": false, "action": "stay", "title": "金币不足", "msg": "淬炼残卷需要 30G（当前 %dG）。" % hero_gold}
				hero_gold -= 30
				var up_list: Array[Dictionary] = get_upgradeable_blessings()
				if not up_list.is_empty():
					var pick_b: Dictionary = up_list[_rng.randi_range(0, up_list.size() - 1)]
					apply_blessing(str(pick_b["id"]))
					res["title"] = "残卷淬炼"
					res["msg"] = "「%s」叠加强化至 ×%d！" % [str(pick_b["name"]), get_blessing_stacks(str(pick_b["id"]))]
				else:
					var new_b: Dictionary = roll_blessing_by_rarity(["common", "rare"])
					if not new_b.is_empty():
						apply_blessing(str(new_b["id"]))
						res["title"] = "古卷新悟"
						res["msg"] = "获赠祝福「%s」：%s" % [str(new_b["name"]), str(new_b["short_desc"])]
					else:
						hero_gold += 30
						res["msg"] = "已无可强化祝福，退回 30G。"
		"ev_jizo_shrine":
			if choice_id == "blood_offering":
				# P1-4 Bug Fix: Check epic blessing pool BEFORE deducting HP! And cost 25% MAX HP (no 1HP freebie!)
				var eb: Dictionary = roll_blessing_by_rarity(["epic"])
				if eb.is_empty():
					res["title"] = "地藏庇佑"
					res["msg"] = "祝福已满，地藏庇佑免去献血。"
				else:
					var cost_hp: int = maxi(1, int(round(float(hero_max_hp) * 0.25)))
					cost_hp = mini(maxi(0, hero_hp - 1), cost_hp)
					hero_hp = maxi(1, hero_hp - cost_hp)
					apply_blessing(str(eb["id"]))
					res["title"] = "史诗赐福"
					res["msg"] = "献出 %d HP，获史诗祝福「%s」！" % [cost_hp, str(eb["name"])]
			else:
				add_hero_shield(1)
				var healed_jz: int = heal_hero(12.0)
				res["title"] = "合十默祷"
				res["msg"] = "获 +1 层护盾并回复 %d HP。" % healed_jz
		"ev_maneki_chest":
			if choice_id == "safe_gold":
				hero_gold += 75
				res["title"] = "稳妥收获"
				res["msg"] = "从宝匣中取走 75G 金币！"
			else:
				if _rng.randf() < 0.50:
					var r: Dictionary = BlessingCatalog.roll_relic(relics, _rng)
					if not r.is_empty():
						apply_relic(str(r["id"]))
						res["title"] = "好运爆棚！"
						res["msg"] = "获得遗物【%s】：%s" % [str(r["name"]), str(r["desc"])]
					else:
						hero_gold += 90
						res["msg"] = "遗物已集齐，改得 90G！"
				else:
					event_ambush_pending = true
					event_ambush_active = true
					res["action"] = "ambush"
					res["title"] = "伏兵突袭！"
					res["msg"] = "箱中跳出伏击精英！击败它获精英赏金＋遗物！"
		"ev_sakura_haiku":
			if choice_id == "recite_idiom":
				var idiom: Dictionary = EventCatalog.pick_random_idiom(_rng)
				bonus_floor_shield += 1
				add_hero_shield(1)
				SaveManager.add_shards(35)
				res["title"] = "四字熟语 · %s" % str(idiom["word"])
				res["msg"] = "【%s】%s\n获得：常驻护盾 +1 ＆ 言灵碎片 +35！" % [str(idiom["reading"]), str(idiom["meaning"])]
			else:
				var healed_sk: int = heal_hero(20.0)
				hero_gold += 35
				res["title"] = "题诗留念"
				res["msg"] = "回复 %d HP 并获赠 35G！" % healed_sk
		"ev_word_smith":
			if choice_id == "upgrade_blessing":
				var up_b: Array[Dictionary] = get_upgradeable_blessings()
				if up_b.is_empty():
					var nb: Dictionary = roll_blessing_by_rarity(["common", "rare"])
					if not nb.is_empty():
						apply_blessing(str(nb["id"]))
						res["title"] = "铁匠新铸"
						res["msg"] = "暂无可强化祝福，免费锻造「%s」！" % str(nb["name"])
					else:
						hero_max_hp += 28
						heal_hero(20.0)
						res["msg"] = "祝福已满，改为最大 HP +28 并回 20 HP！"
				else:
					res["action"] = "pick_upgrade"
					res["extra"] = {"candidates": up_b}
					res["title"] = "选择要强化（Stack +1）的祝福"
			else:
				hero_max_hp += 28
				heal_hero(20.0)
				res["title"] = "护甲重铸"
				res["msg"] = "本局最大 HP +28 并回复 20 HP！"
		"ev_cursed_altar":
			if choice_id == "accept_curse":
				var cr: Dictionary = grant_cursed_relic()
				hero_gold += 40
				res["title"] = "血契缔结 · 诅咒降临"
				res["msg"] = "获得【诅咒】%s（%s）＋ 40G！" % [str(cr.get("name", "")), str(cr.get("desc", ""))]
			else:
				var healed_ca: int = heal_hero(16.0)
				add_hero_shield(1)
				res["title"] = "净化祭坛"
				res["msg"] = "拂去妖气，回复 %d HP 并获得 +1 层护盾。" % healed_ca
	return res


func generate_duel_question() -> Dictionary:
	var lv_order: Array[String] = ["KANA", "N5", "N4", "N3", "N2", "N1"]
	var cur_lv: String = str(get_current_tower().get("level", "N5"))
	if cur_lv == "REVENGE":
		cur_lv = "N3"
	var idx: int = lv_order.find(cur_lv)
	var higher_lv: String = lv_order[mini(lv_order.size() - 1, maxi(1, idx + 1))]
	var cands: Array[Dictionary] = _collect_vocab_entries(higher_lv)
	var pick: Dictionary = cands[_rng.randi_range(0, cands.size() - 1)]
	var q: Dictionary = _build_vocab_jp2zh(pick, 2, false)
	q["badge"] = "剑豪踢馆 · 超纲 %s" % higher_lv
	q["base_time"] = 4.5
	q["prompt_reading"] = str(pick.get("reading", ""))
	return q


func resolve_duel_outcome(correct: bool) -> Dictionary:
	if correct:
		var rel: Dictionary = roll_relic_by_rarity(["legendary", "epic"])
		hero_gold += 30
		if not rel.is_empty():
			apply_relic(str(rel["id"]))
			return {"ok": true, "title": "一闪折服剑豪！", "msg": "白拿遗物【%s】（%s）＋30G！" % [str(rel["name"]), str(rel["desc"])]}
		return {"ok": true, "title": "一闪折服剑豪！", "msg": "赢得赏金 80G！（遗物已齐）"}
	else:
		if hero_shield > 0:
			hero_shield -= 1
			return {"ok": false, "title": "护盾碎裂！", "msg": "招式落空，护盾替你挡下了剑豪一击！"}
		var dmg: int = mini(maxi(0, hero_hp - 1), 28)
		hero_hp = maxi(1, hero_hp - dmg)
		return {"ok": false, "title": "切磋落败", "msg": "剑豪手下留情，损失 %d HP。" % dmg}


func campfire_forge() -> Dictionary:
	var forge_gain: float = 0.16 + get_relic_sum("forge_bonus")
	atk_bonus_pct += forge_gain
	var extra_msg: String = "全场攻击力 +%d%%" % int(round(forge_gain * 100.0))
	if not blessings.is_empty():
		upgraded_blessing_bonus += 0.08
		extra_msg += " · 祝福共鸣伤害 +8%"
	return {"msg": extra_msg, "atk_bonus_pct": atk_bonus_pct}


func generate_shop_items() -> Array[Dictionary]:
	var items: Array[Dictionary] = []
	# 1. Healing haori (V5.1 prices x1.35+)
	items.append({
		"uid": "shop_tea",
		"kind": "heal",
		"name": "回春青绀羽织",
		"desc": "立即回复 40% 最大 HP",
		"icon_path": "res://assets/icons/gear_linen_haori.png",
		"price": get_discounted_price(52),
		"sold": false,
	})
	# 2. Permanent Max HP Jade (this run)
	items.append({
		"uid": "shop_hp_jade",
		"kind": "max_hp",
		"name": "苍玉护心佩",
		"desc": "本局最大 HP +25 并回满对应血量",
		"icon_path": "res://assets/icons/gear_jade_magatama.png",
		"price": get_discounted_price(85),
		"sold": false,
	})
	# 3. Two random blessings
	var b_rolls: Array[Dictionary] = roll_blessings(2)
	for br in b_rolls:
		var rar: String = str(br.get("rarity", "common"))
		var base_p: int = 82 if rar == "common" else (118 if rar == "rare" else (160 if rar == "epic" else 210))
		items.append({
			"uid": "shop_bl_" + str(br["id"]),
			"kind": "blessing",
			"ref_id": str(br["id"]),
			"name": str(br["name"]),
			"desc": str(br["short_desc"]),
			"icon_path": str(br["icon_path"]),
			"rarity": rar,
			"price": get_discounted_price(base_p),
			"sold": false,
		})
	# 4. One random relic
	var rr: Dictionary = BlessingCatalog.roll_relic(relics, _rng)
	if not rr.is_empty():
		items.append({
			"uid": "shop_rel_" + str(rr["id"]),
			"kind": "relic",
			"ref_id": str(rr["id"]),
			"name": str(rr["name"]),
			"desc": str(rr["desc"]),
			"icon_path": str(rr["icon_path"]),
			"rarity": str(rr.get("rarity", "rare")),
			"price": get_discounted_price(int(rr.get("cost", 115))),
			"sold": false,
		})
	# 5. V5.1 Forbidden Shelf: 1 High-Risk High-Reward Cursed Relic!
	var cr: Dictionary = BlessingCatalog.roll_cursed_relic(relics, _rng)
	if not cr.is_empty():
		items.append({
			"uid": "shop_cursed_" + str(cr["id"]),
			"kind": "relic",
			"ref_id": str(cr["id"]),
			"name": str(cr["name"]),
			"desc": str(cr["desc"]),
			"pros": str(cr.get("pros", "")),
			"cons": str(cr.get("cons", "")),
			"icon_path": str(cr["icon_path"]),
			"rarity": "cursed",
			"cursed": true,
			"price": get_discounted_price(int(cr.get("cost", 65))),
			"sold": false,
		})
	return items


func buy_shop_item(index: int) -> Dictionary:
	if index < 0 or index >= shop_stock.size():
		return {"ok": false, "msg": "商品不存在"}
	var it: Dictionary = shop_stock[index]
	if bool(it.get("sold", false)):
		return {"ok": false, "msg": "已售罄"}
	var price: int = int(it["price"])
	if hero_gold < price:
		return {"ok": false, "msg": "金币不足（需要 %dG）" % price}
	hero_gold -= price
	it["sold"] = true
	shop_stock[index] = it

	match str(it["kind"]):
		"heal":
			heal_hero(float(hero_max_hp) * 0.40)
		"max_hp":
			hero_max_hp += 25
			hero_hp = mini(hero_max_hp, hero_hp + 25)
		"blessing":
			apply_blessing(str(it["ref_id"]))
		"relic":
			apply_relic(str(it["ref_id"]))
	return {"ok": true, "msg": "已购买「%s」！" % str(it["name"])}


# --- Run Finish & Shard Rewards ---

func finish_run(cleared: bool) -> Dictionary:
	if run_finished:
		return {"shards": last_earned_shards, "xp": last_earned_xp, "cleared": run_cleared}
	run_finished = true
	run_cleared = cleared
	active = false

	var tower: Dictionary = get_current_tower()
	var reached: int = current_floor + 1
	var hs: Dictionary = SaveManager.get_roguelike_base_stats()
	var base_sh: int = int(tower.get("shard_base", 45))
	var progress_ratio: float = 1.0 if cleared else float(reached) / float(TOTAL_FLOORS)
	if run_mode == "endless":
		progress_ratio = float(reached) / 6.0
	if run_mode == "nemesis_boss":
		progress_ratio = 0.72 if cleared else 0.30
	var raw_sh: float = float(base_sh) * progress_ratio + float(total_flashes) * 2.5 + float(kills) * 3.0 + (35.0 if cleared else 0.0)
	var shard_mult: float = float(hs.get("shard_mult", 1.0)) * (1.0 if run_mode == "daily" else SaveManager.get_pace_reward_mult())
	var daily_first_clear: bool = false
	if has_relic("cursed_blindfold"):
		shard_mult += 0.20
	if run_mode == "daily":
		shard_mult += float(daily_affix.get("shard_mult", 0.0))
		if cleared:
			daily_first_clear = SaveManager.mark_daily_cleared(daily_date_str)
			SaveManager.record_daily_best_score(total_correct, daily_date_str)
			raw_sh += 90.0 if daily_first_clear else 0.0
		else:
			SaveManager.record_daily_best_score(total_correct, daily_date_str)
	elif run_mode == "endless":
		SaveManager.record_endless_result(reached, endless_max_hit, max_combo)
	var final_sh: int = maxi(12, int(round(raw_sh * shard_mult)))
	var final_xp: int = 30 + reached * 18 + total_flashes * 4 + (80 if cleared else 0)
	if run_mode == "daily" and not daily_first_clear:
		# Repeat daily runs remain valid practice and leaderboard attempts, but cannot mint resources.
		final_sh = 0
		final_xp = 0

	last_earned_shards = final_sh
	last_earned_xp = final_xp

	var nem_ids: Array[String] = []
	for ne in get_nemesis_entries():
		var nid_str: String = str(ne["id"])
		if run_mode == "nemesis_boss" and cleared and nemesis_cleared_ids.has(nid_str):
			continue
		nem_ids.append(nid_str)

	var acc: float = float(total_correct) / float(maxi(1, total_answered))
	var hide_furi_clear: bool = cleared and (SaveManager.get_furi_mode() == "never" or has_relic("cursed_blindfold"))
	last_unit_clear_result.clear()
	last_exam_result.clear()
	last_nemesis_result.clear()
	if run_mode == "unit" and active_unit_id != "" and cleared:
		last_unit_clear_result = SaveManager.record_unit_clear(active_unit_id, acc, hide_furi_clear)
	elif run_mode == "promotion" and exam_target_tier != "":
		var promotion_passed: bool = cleared and acc >= 0.75 and total_answered >= 12
		if promotion_passed:
			SaveManager.mark_tier_promoted(exam_target_tier)
		last_exam_result = {"type": "promotion", "tier": exam_target_tier, "passed": promotion_passed, "acc": acc, "total_answered": total_answered, "message": "" if promotion_passed else "未达晋级达标线（需 ≥75% 正确率且 ≥12 题）"}
	elif run_mode == "skip" and exam_target_tier != "":
		var passed_skip: bool = cleared and acc >= 0.80
		if passed_skip:
			SaveManager.grant_skip_unlock(exam_target_tier)
		last_exam_result = {"type": "skip", "tier": exam_target_tier, "passed": passed_skip, "acc": acc}
	elif run_mode == "nemesis_boss":
		var purged_cnt: int = 0
		var bonus_coins: int = 0
		var reward_status: String = "defeated"
		var granted_relic: Dictionary = {}
		if cleared:
			if not nemesis_boss_used_fallback:
				purged_cnt = SaveManager.clear_nemesis_items(nemesis_cleared_ids)
			if nemesis_boss_used_fallback:
				final_sh = 0
				final_xp = 0
				last_earned_shards = 0
				last_earned_xp = 0
				last_dropped_relic.clear()
				reward_status = "practice_fallback"
			elif purged_cnt <= 0:
				final_sh = 0
				final_xp = 0
				last_earned_shards = 0
				last_earned_xp = 0
				last_dropped_relic.clear()
				reward_status = "no_nemesis_purged"
			elif SaveManager.consume_nemesis_reward_claim():
				bonus_coins = mini(120, 30 + purged_cnt * 6)
				SaveManager.data["coins"] = SaveManager.get_coins() + bonus_coins
				granted_relic = grant_elite_or_boss_relic()
				reward_status = "claimed"
			else:
				final_sh = 0
				final_xp = 0
				last_earned_shards = 0
				last_earned_xp = 0
				last_dropped_relic.clear()
				reward_status = "daily_capped"
		else:
			final_sh = 0
			final_xp = 0
			last_earned_shards = 0
			last_earned_xp = 0
			last_dropped_relic.clear()
		last_nemesis_result = {
			"cleared": cleared,
			"purged_count": purged_cnt,
			"answered_cleared": nemesis_cleared_ids.size() if cleared else 0,
			"failed_count": nemesis_failed_ids.size(),
			"coins": bonus_coins,
			"relic": granted_relic.duplicate(true) if cleared else {},
			"fallback_used": nemesis_boss_used_fallback,
			"reward_status": reward_status,
		}

	var save_tower_id: String = "tower_endless" if run_mode == "endless" else ("tower_daily" if run_mode == "daily" else ("tower_nemesis_boss" if run_mode == "nemesis_boss" else tower_id))
	SaveManager.record_run_result(save_tower_id, reached, cleared, final_sh, final_xp, total_flashes, max_combo, nem_ids)
	return {
		"cleared": cleared,
		"reached_floor": reached,
		"shards": final_sh,
		"xp": final_xp,
		"flashes": total_flashes,
		"max_combo": max_combo,
		"nemesis_count": nem_ids.size(),
		"run_mode": run_mode,
		"acc": acc,
		"daily_first_clear": daily_first_clear,
		"unit_result": last_unit_clear_result,
		"exam_result": last_exam_result,
		"nemesis_result": last_nemesis_result,
	}


func get_flash_rate_pct() -> int:
	if total_correct <= 0:
		return 0
	return int(round(float(total_flashes) * 100.0 / float(total_correct)))


func _shuffle_with_rng(arr: Array) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var tmp = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp
