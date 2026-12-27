class_name ClassCatalog
extends RefCounted

## V4.0 Wave 4B Catalog: 4 Playable Starter Classes (with Wave 4A portraits/sprites & starter blessings)
## + 7 Deterministic Daily Double-Edged Challenge Affixes.

const CLASSES: Array[Dictionary] = [
	{
		"id": "flash",
		"name": "雷切居合师",
		"archetype": "flash",
		"badge": "◆ 居合",
		"color": "#5A749A",
		"bg": "#E4EBF2",
		"hero_tex": "res://assets/v9/characters/hero_flash_paper.png",
		"avatar_tex": "res://assets/v9/characters/hero_flash_paper.png",
		"start_blessings": ["flash_thunder", "zanshin_heal"],
		"crit_bonus": 0.10,
		"flash_mult_bonus": 0.15,
		"hp_bonus": 12,
		"time_bonus": 0.25,
		"atk_bonus_pct": 0.0,
		"passive_desc": "暴击 +10% · 一闪 +15% · HP +12 · 限时 +0.25s",
		"blessing_desc": "起手：拔刀雷鸣 + 残心勾玉",
	},
	{
		"id": "frost",
		"name": "银霜阴阳师",
		"archetype": "frost",
		"badge": "◇ 控场",
		"color": "#5D8B86",
		"bg": "#E1ECEA",
		"hero_tex": "res://assets/v9/characters/hero_frost_paper.png",
		"avatar_tex": "res://assets/v9/characters/hero_frost_paper.png",
		"start_blessings": ["frost_hourglass", "furigana_lens"],
		"crit_bonus": 0.0,
		"flash_mult_bonus": 0.0,
		"hp_bonus": 16,
		"time_bonus": 0.20,
		"atk_bonus_pct": 0.0,
		"passive_desc": "最大 HP +16 · 限时 +0.20s",
		"blessing_desc": "起手：银霜灵盾 + 振假名羽织",
	},
	{
		"id": "revenge",
		"name": "绯红复仇鬼",
		"archetype": "revenge",
		"badge": "▲ 狂战",
		"color": "#D9625B",
		"bg": "#F6E3E1",
		"hero_tex": "res://assets/v9/characters/hero_revenge_paper.png",
		"avatar_tex": "res://assets/v9/characters/hero_revenge_paper.png",
		"start_blessings": ["revenge_shield", "wrath_charge"],
		"crit_bonus": 0.05,
		"flash_mult_bonus": 0.0,
		"hp_bonus": 0,
		"time_bonus": 0.0,
		"atk_bonus_pct": 0.0,
		"passive_desc": "暴击 +5% · 真掉血触发复仇增伤",
		"blessing_desc": "起手：不屈战铠 + 怒火蓄势",
	},
	{
		"id": "sakura",
		"name": "樱雪剑舞者",
		"archetype": "sakura",
		"badge": "● 连斩",
		"color": "#C98288",
		"bg": "#F7EAEB",
		"hero_tex": "res://assets/v9/characters/hero_sakura_paper.png",
		"avatar_tex": "res://assets/v9/characters/hero_sakura_paper.png",
		"start_blessings": ["sakura_wave", "combo_engine"],
		"crit_bonus": 0.05,
		"flash_mult_bonus": 0.0,
		"hp_bonus": 18,
		"time_bonus": 0.15,
		"atk_bonus_pct": 0.08,
		"passive_desc": "攻击 +8% · 暴击 +5% · HP +18 · 限时 +0.15s",
		"blessing_desc": "起手：樱吹雪剑气 + 层塔连势",
	},
]

const DAILY_AFFIXES: Array[Dictionary] = [
	{
		"id": "affix_iai_day",
		"name": "神速居合日",
		"desc": "限时 -0.7s，但一闪伤害飙至 ×2.8、金币掉落 ×2！",
		"accent": "#C98316",
		"time_delta": -0.7,
		"flash_mult_bonus": 1.05,
		"gold_mult": 1.0,
	},
	{
		"id": "affix_wind_listen",
		"name": "静心听风日",
		"desc": "听音盲斩出现概率翻倍，且每次答对回复 +5 HP！",
		"accent": "#1393A8",
		"audio_blind_boost": true,
		"correct_heal": 5,
	},
	{
		"id": "affix_nemesis_fury",
		"name": "宿敌狂潮日",
		"desc": "开局自带 2 层护盾，半血以下背水增伤额外 +100%！",
		"accent": "#C93B37",
		"start_shield": 2,
		"low_hp_dmg_bonus": 1.0,
	},
	{
		"id": "affix_sakura_storm",
		"name": "樱雪连斩日",
		"desc": "敌人血量 +15%，但全伤害 +15% 且樱花斩波 +35 真伤！",
		"accent": "#BE4278",
		"enemy_hp_mult": 1.15,
		"atk_bonus_pct": 0.15,
		"wave_bonus_dmg": 35.0,
	},
	{
		"id": "affix_ice_mirror",
		"name": "寒镜真眼日",
		"desc": "敌人血量 +20%，但答题限时 +0.6s 且全题自动真眼划除！",
		"accent": "#2474B5",
		"enemy_hp_mult": 1.20,
		"time_delta": 0.6,
		"force_eliminate": true,
	},
	{
		"id": "affix_gold_festival",
		"name": "京都祭典日",
		"desc": "怪物攻击 +3，但金币掉落 +80% 且额外赠送 2 次免费重抽！",
		"accent": "#D9901E",
		"enemy_atk_delta": 3,
		"gold_mult": 0.80,
		"bonus_rerolls": 2,
	},
	{
		"id": "affix_tsukuyomi_eclipse",
		"name": "月食试炼日",
		"desc": "默认隐藏汉字振假名，但暴击率 +25% 且结算碎片 +40%！",
		"accent": "#7A49B8",
		"hide_furi": true,
		"crit_bonus": 0.25,
		"shard_mult": 0.40,
	},
]


static func get_class_def(class_id: String) -> Dictionary:
	for c in CLASSES:
		if str(c["id"]) == class_id:
			return c
	return CLASSES[0]


static func get_all_classes() -> Array[Dictionary]:
	return CLASSES


static func compute_daily_seed(date_str: String) -> int:
	# Deterministic cross-run hash from YYYY-MM-DD (zero reliance on randomized engine hash seed)
	var clean: String = date_str.strip_edges()
	var h: int = 216613626
	for i in range(clean.length()):
		var cp: int = clean.unicode_at(i)
		h = ((h * 33) + cp + i * 17) % 2147483000
	return maxi(10001, absi(h))


static func get_daily_affix(date_str: String) -> Dictionary:
	var s: int = compute_daily_seed(date_str)
	var idx: int = s % DAILY_AFFIXES.size()
	return DAILY_AFFIXES[idx].duplicate(true)


static func get_daily_tower_id(date_str: String) -> String:
	var pool: Array[String] = ["tower_n5", "tower_n4", "tower_n3", "tower_n2"]
	var s: int = compute_daily_seed(date_str)
	return pool[(s / 7) % pool.size()]
