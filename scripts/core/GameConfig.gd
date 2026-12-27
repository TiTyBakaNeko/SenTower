class_name GameConfig
extends RefCounted

## Stage 2 Dungeon RPG Config: monsters, chapter themes, gear affixes tied to learning mechanics,
## 3 active skills, daily quests, 6 rank seals & friendly Chinese level labels (ZERO internal PRE leakage).

const RARITY_META: Dictionary = {
	"common": {"label": "凡品", "color": Color("#7A8491"), "bg": Color("#F2F4F7"), "pillar": Color("#B8C2CC")},
	"uncommon": {"label": "良品", "color": Color("#2E8B57"), "bg": Color("#E8F5EE"), "pillar": Color("#42C478")},
	"rare": {"label": "精良", "color": Color("#2B74B8"), "bg": Color("#E8F2FC"), "pillar": Color("#4EA3F0")},
	"epic": {"label": "史诗", "color": Color("#7B4FB3"), "bg": Color("#F2EBFA"), "pillar": Color("#A975F5")},
	"legend": {"label": "传说", "color": Color("#C98316"), "bg": Color("#FFF5E0"), "pillar": Color("#FFB833")},
}

const RANK_SEALS: Array[Dictionary] = [
	{"ch": 0, "seal": "假名新星", "desc": "斩破五十音与东京音调入门试炼"},
	{"ch": 1, "seal": "N5 朝露见习", "desc": "通晓五段/一段基础变形与日常语法"},
	{"ch": 2, "seal": "N4 樱风剑士", "desc": "掌握可能/被动/使役与假一段陷阱"},
	{"ch": 3, "seal": "N3 银座旅人", "desc": "突破中级复合句型与商务敬语交涉"},
	{"ch": 4, "seal": "N2 墨林学者", "desc": "精通书面接续、音训切换与报刊剖析"},
	{"ch": 5, "seal": "N1 紫宸宗师", "desc": "登峰造极，破尽古语残留与哲学长句"},
]

const ACTIVE_SKILLS: Array[Dictionary] = [
	{"id": "mind_eye", "name": "心眼透视", "mp": 15, "cd": 2, "short": "排错/提示", "desc": "点亮本题核心口诀提示，或直接排除1个迷惑选项"},
	{"id": "iai_break", "name": "居合破盾", "mp": 20, "cd": 3, "short": "双倍破盾", "desc": "本回合答对直接击碎 2 格护盾并造成 1.4 倍伤害"},
	{"id": "last_stand", "name": "背水速斩", "mp": 10, "cd": 2, "short": "7s必暴", "desc": "开启 7 秒高燃倒计时，倒计时内答对打出 2.2 倍必暴绝杀"},
]

const ENEMY_TEMPLATES: Dictionary = {
	"fox": {
		"name": "折纸灵狐守塔者",
		"tex": "res://assets/v9/enemies/enemy_fox_paper.png",
		"scale_h": 345.0,
		"hp_mult": 1.0,
		"shield": 2,
		"weakness": "音调破盾",
	},
	"lantern": {
		"name": "提灯纸笠灵",
		"tex": "res://assets/v9/enemies/enemy_wisp_paper.png",
		"scale_h": 330.0,
		"hp_mult": 0.95,
		"shield": 2,
		"weakness": "假名/音调",
	},
	"samurai": {
		"name": "狐面守塔人",
		"tex": "res://assets/v9/enemies/enemy_samurai_paper.png",
		"scale_h": 355.0,
		"hp_mult": 1.32,
		"shield": 3,
		"weakness": "活用连招",
	},
	"tengu": {
		"name": "樱岚天狗剑士",
		"tex": "res://assets/art/enemy_tengu_blade.png",
		"scale_h": 405.0,
		"hp_mult": 1.42,
		"shield": 3,
		"weakness": "活用/速斩",
	},
	"spirit": {
		"name": "提灯纸人偶",
		"tex": "res://assets/v9/enemies/enemy_syntax_paper.png",
		"scale_h": 360.0,
		"hp_mult": 1.52,
		"shield": 3,
		"weakness": "语境/语法",
	},
	"fan_maiden": {
		"name": "金扇咒术纸偶",
		"tex": "res://assets/art/enemy_fan_maiden.png",
		"scale_h": 395.0,
		"hp_mult": 1.48,
		"shield": 3,
		"weakness": "敬语/辨析",
	},
	"raijin": {
		"name": "雷鼓风神武士鬼",
		"tex": "res://assets/v35/enemy_raijin.png",
		"scale_h": 430.0,
		"hp_mult": 1.65,
		"shield": 3,
		"weakness": "一闪/听音",
	},
	"yukionna": {
		"name": "冰华雪女剑灵",
		"tex": "res://assets/v35/enemy_yukionna.png",
		"scale_h": 420.0,
		"hp_mult": 1.60,
		"shield": 3,
		"weakness": "时停/语境",
	},
	"ink_drake": {
		"name": "墨绘金鳞小龙灵",
		"tex": "res://assets/v35/enemy_ink_dragon.png",
		"scale_h": 425.0,
		"hp_mult": 1.72,
		"shield": 3,
		"weakness": "拼句/听音",
	},
	"kendo_boss": {
		"name": "樱花剑道大宗师",
		"tex": "res://assets/art/boss_kendo_master.png",
		"scale_h": 475.0,
		"hp_mult": 2.25,
		"shield": 4,
		"weakness": "活用/语境",
		"is_boss": true,
	},
	"ink_dragon": {
		"name": "墨韵金卷古龙",
		"tex": "res://assets/art/boss_ink_dragon.png",
		"scale_h": 485.0,
		"hp_mult": 2.40,
		"shield": 4,
		"weakness": "长难句斩切",
		"is_boss": true,
	},
	"shogun": {
		"name": "银樱言灵大将军",
		"tex": "res://assets/art/boss_shogun.png",
		"scale_h": 495.0,
		"hp_mult": 2.55,
		"shield": 4,
		"weakness": "长难句斩切",
		"is_boss": true,
	},
	"boss_tengu": {
		"name": "朱墨达摩大天狗",
		"tex": "res://assets/v4/boss_tengu.png",
		"scale_h": 485.0,
		"hp_mult": 2.10,
		"shield": 4,
		"weakness": "假名/音调破盾",
		"is_boss": true,
		"phase2_domain": {
			"id": "domain_tengu_gale",
			"name": "疾风天狗阵",
			"short": "限时 -0.5s · 疾风压迫",
			"desc": "疾风席卷！答题限时缩短 0.5s，冷静判断一闪破局！",
			"color": "#C93B37",
		},
	},
	"boss_shuten": {
		"name": "翠竹酒吞鬼将",
		"tex": "res://assets/v4/boss_shuten.png",
		"scale_h": 495.0,
		"hp_mult": 2.25,
		"shield": 4,
		"weakness": "基础词/活用连斩",
		"is_boss": true,
		"phase2_domain": {
			"id": "domain_shuten_feast",
			"name": "醉樱狂宴",
			"short": "+2 盾 · 每 2 题回 1 盾",
			"desc": "立刻升起 2 层晶盾，每 2 题再回 1 盾，需持续破盾！",
			"color": "#2E8B57",
		},
	},
	"boss_orochi": {
		"name": "苍海八岐水蛇式神",
		"tex": "res://assets/v4/boss_orochi.png",
		"scale_h": 495.0,
		"hp_mult": 2.35,
		"shield": 4,
		"weakness": "动词变形/语境",
		"is_boss": true,
		"phase2_domain": {
			"id": "domain_orochi_tide",
			"name": "潮汐盲听域",
			"short": "盲听/填空优先 · 每 2 题+1 盾",
			"desc": "潮汐压迫！盲听与语境填空优先出现，每 2 题再叠 1 盾！",
			"color": "#1393A8",
		},
	},
	"boss_tamamo": {
		"name": "绯焰九尾玉藻前",
		"tex": "res://assets/v4/boss_tamamo.png",
		"scale_h": 505.0,
		"hp_mult": 2.45,
		"shield": 4,
		"weakness": "语境/一闪破盾",
		"is_boss": true,
		"phase2_domain": {
			"id": "domain_tamamo_fox_mist",
			"name": "狐火幻雾",
			"short": "强制隐假名（振假名祝福可破）",
			"desc": "狐火遮眼！强制隐藏识词假名注音，唯有振假名祝福可破雾！",
			"color": "#D64541",
		},
	},
	"boss_takemikazuchi": {
		"name": "紫雷建御雷武神",
		"tex": "res://assets/v4/boss_takemikazuchi.png",
		"scale_h": 510.0,
		"hp_mult": 2.60,
		"shield": 4,
		"weakness": "敬语/长句斩切",
		"is_boss": true,
		"phase2_domain": {
			"id": "domain_take_thunder",
			"name": "天雷迅斩域",
			"short": "限时收紧 3.6s · 一闪对刀×1.95",
			"desc": "雷光瞬闪！限时压至 3.6s，以一闪对刀方能抗衡（×1.95）！",
			"color": "#7A49B8",
		},
	},
	"boss_tsukuyomi": {
		"name": "虚空月读大阴阳师",
		"tex": "res://assets/v4/boss_tsukuyomi.png",
		"scale_h": 515.0,
		"hp_mult": 2.75,
		"shield": 4,
		"weakness": "极限一闪/全能",
		"is_boss": true,
		"phase2_domain": {
			"id": "domain_tsukuyomi_eclipse",
			"name": "月读星轮结界",
			"short": "3 层结界 · 破盾易伤×1.6",
			"desc": "升起 3 层星轮结界，用填空/拼句/盲听击破触发结界崩裂 ×1.6！",
			"color": "#384E91",
		},
	},
}

const CHAPTER_BG: Array[String] = [
	"res://assets/art/bg_kana_valley.png",
	"res://assets/art/bg_sakura_road.png",
	"res://assets/art/bg_academy_tower.png",
	"res://assets/art/bg_tokyo_dusk.png",
	"res://assets/art/bg_ink_library.png",
	"res://assets/art/bg_kyoto_sanctum.png",
]

# 16 Equipment items mapped cleanly to 8 distinct hand-drawn icons + authentic learning affixes
const GEAR_POOL: Array[Dictionary] = [
	{"id": "wp_wood", "slot": "weapon", "icon": "res://assets/icons/gear_wood_blade.png", "name": "樱木言灵刀", "rarity": "common", "atk": 12, "hp": 0, "crit": 0.05, "break_mult": 0.10, "affix": "morph_dmg", "affix_val": 0.10, "affix_name": "音便初悟", "desc": "活用连招伤害 +10%"},
	{"id": "wp_dawn", "slot": "weapon", "icon": "res://assets/icons/gear_wood_blade.png", "name": "朝露太刀·澄", "rarity": "uncommon", "atk": 24, "hp": 0, "crit": 0.08, "break_mult": 0.18, "affix": "morph_dmg", "affix_val": 0.20, "affix_name": "音便精通", "desc": "活用连招伤害 +20%"},
	{"id": "wp_sakura", "slot": "weapon", "icon": "res://assets/icons/gear_sakura_katana.png", "name": "樱风连音刃", "rarity": "rare", "atk": 38, "hp": 20, "crit": 0.12, "break_mult": 0.25, "affix": "pitch_fever", "affix_val": 0.15, "affix_name": "听风共鸣", "desc": "盲听音调连击额外 +15% FEVER"},
	{"id": "wp_ginza", "slot": "weapon", "icon": "res://assets/icons/gear_sakura_katana.png", "name": "银座疾电刀", "rarity": "epic", "atk": 56, "hp": 35, "crit": 0.16, "break_mult": 0.35, "affix": "fast_crit", "affix_val": 0.25, "affix_name": "速读之刃", "desc": "6秒内答对长难句/辨析暴击率 +25%"},
	{"id": "wp_kyoto", "slot": "weapon", "icon": "res://assets/icons/gear_imperial_odachi.png", "name": "紫宸天丛云", "rarity": "legend", "atk": 84, "hp": 60, "crit": 0.22, "break_mult": 0.50, "affix": "all_dmg", "affix_val": 0.28, "affix_name": "宗师斩破", "desc": "全规则出招伤害 +28%"},

	{"id": "ar_linen", "slot": "armor", "icon": "res://assets/icons/gear_linen_haori.png", "name": "青绀旅装羽织", "rarity": "common", "atk": 0, "hp": 45, "crit": 0.0, "break_mult": 0.0, "affix": "grammar_shield", "affix_val": 0.15, "affix_name": "初学护衣", "desc": "语境/语法答错减伤 15%"},
	{"id": "ar_mist", "slot": "armor", "icon": "res://assets/icons/gear_linen_haori.png", "name": "雾蓝巫女披肩", "rarity": "uncommon", "atk": 6, "hp": 95, "crit": 0.02, "break_mult": 0.0, "affix": "pitch_mp", "affix_val": 4.0, "affix_name": "灵泉回蓝", "desc": "每次答对额外回复 4 MP"},
	{"id": "ar_forge", "slot": "armor", "icon": "res://assets/icons/gear_indigo_armor.png", "name": "赤漆机关轻铠", "rarity": "rare", "atk": 12, "hp": 165, "crit": 0.04, "break_mult": 0.10, "affix": "grammar_shield", "affix_val": 0.40, "affix_name": "语法护铠", "desc": "接续/敬语答错减伤 40%"},
	{"id": "ar_ink", "slot": "armor", "icon": "res://assets/icons/gear_indigo_armor.png", "name": "墨林织锦大袖", "rarity": "epic", "atk": 20, "hp": 250, "crit": 0.06, "break_mult": 0.15, "affix": "revenge_heal", "affix_val": 24.0, "affix_name": "知耻后勇", "desc": "击破复仇破绽额外回复 24 HP"},
	{"id": "ar_sakura", "slot": "armor", "icon": "res://assets/icons/gear_shogun_mantle.png", "name": "银樱将军羽衣", "rarity": "legend", "atk": 32, "hp": 390, "crit": 0.10, "break_mult": 0.22, "affix": "combo_guard", "affix_val": 0.35, "affix_name": "不屈樱铠", "desc": "5连击以上受击减伤 35%"},

	{"id": "ch_bell", "slot": "charm", "icon": "res://assets/icons/gear_fox_bell.png", "name": "清音纸铃护符", "rarity": "common", "atk": 5, "hp": 20, "crit": 0.03, "break_mult": 0.15, "affix": "pitch_fever", "affix_val": 0.10, "affix_name": "听风耳坠", "desc": "盲听音调额外 +10% FEVER"},
	{"id": "ch_seal", "slot": "charm", "icon": "res://assets/icons/gear_fox_bell.png", "name": "五段朱印御守", "rarity": "uncommon", "atk": 11, "hp": 45, "crit": 0.05, "break_mult": 0.22, "affix": "morph_dmg", "affix_val": 0.18, "affix_name": "锻刃朱印", "desc": "活用连招伤害 +18%"},
	{"id": "ch_talisman", "slot": "charm", "icon": "res://assets/icons/gear_fox_bell.png", "name": "青岚狐灵玉佩", "rarity": "rare", "atk": 18, "hp": 70, "crit": 0.09, "break_mult": 0.30, "affix": "revenge_mult", "affix_val": 0.35, "affix_name": "狐瞳复仇", "desc": "复仇破绽斩击伤害额外 +35%"},
	{"id": "ch_keigo", "slot": "charm", "icon": "res://assets/icons/gear_jade_magatama.png", "name": "京都礼法折扇", "rarity": "epic", "atk": 24, "hp": 90, "crit": 0.11, "break_mult": 0.36, "affix": "keigo_dmg", "affix_val": 0.30, "affix_name": "雅言礼扇", "desc": "敬语交涉与汉字辨析伤害 +30%"},
	{"id": "ch_scroll", "slot": "charm", "icon": "res://assets/icons/gear_jade_magatama.png", "name": "古文金箔书签", "rarity": "epic", "atk": 28, "hp": 100, "crit": 0.12, "break_mult": 0.42, "affix": "fast_crit", "affix_val": 0.30, "affix_name": "破卷金签", "desc": "斩切长难句暴击率 +30%"},
	{"id": "ch_crown", "slot": "charm", "icon": "res://assets/icons/gear_jade_magatama.png", "name": "言叶神乐勾玉", "rarity": "legend", "atk": 44, "hp": 160, "crit": 0.16, "break_mult": 0.55, "affix": "all_dmg", "affix_val": 0.30, "affix_name": "言灵至境", "desc": "全模式出招伤害 +30%"},
]

const DAILY_QUEST_TEMPLATES: Array[Dictionary] = [
	{"id": "dq_flawless", "title": "无伤斩妖", "desc": "单次副本无失误通关（3★评价）", "target": 1, "reward_coins": 120, "reward_xp": 90, "metric": "flawless_clears"},
	{"id": "dq_bounty", "title": "悬赏猎手", "desc": "今日累计答对 5 题巩固 FSRS 记忆", "target": 5, "reward_coins": 100, "reward_xp": 75, "metric": "correct_today"},
	{"id": "dq_combo", "title": "锋芒连击", "desc": "在战斗中达成 6 连击（COMBO ×6）", "target": 6, "reward_coins": 150, "reward_xp": 110, "metric": "max_combo_today"},
]


static func format_level_label(lv: String) -> String:
	var u: String = lv.strip_edges().to_upper()
	if u == "PRE" or u == "INTRO" or u == "KANA" or u == "":
		return "假名入门"
	return u


static func get_bg_for_chapter(ch_idx: int) -> String:
	return CHAPTER_BG[clampi(ch_idx, 0, CHAPTER_BG.size() - 1)]


static func get_chapter_display_name(ch_idx: int) -> String:
	var names: Array[String] = [
		"00 假名试炼谷",
		"01 N5 朝露林道",
		"02 N4 樱风学园塔",
		"03 N3 银座霓虹线",
		"04 N2 墨林古书阁",
		"05 N1 紫宸天守阁",
	]
	return names[clampi(ch_idx, 0, names.size() - 1)]


static func get_rank_seal_name(highest_boss_ch: int) -> String:
	if highest_boss_ch < 0:
		return "初踏旅人"
	return str(RANK_SEALS[clampi(highest_boss_ch, 0, RANK_SEALS.size() - 1)]["seal"])


static func get_gear_icon_path(gear: Dictionary) -> String:
	var direct: String = str(gear.get("icon", ""))
	if direct != "":
		return direct
	var gid: String = str(gear.get("id", ""))
	for g in GEAR_POOL:
		if str(g.get("id", "")) == gid:
			return str(g.get("icon", ""))
	var slot: String = str(gear.get("slot", "weapon"))
	var rar: String = str(gear.get("rarity", "common"))
	if slot == "armor":
		if rar == "legend": return "res://assets/icons/gear_shogun_mantle.png"
		if rar in ["rare", "epic"]: return "res://assets/icons/gear_indigo_armor.png"
		return "res://assets/icons/gear_linen_haori.png"
	if slot == "charm":
		if rar in ["epic", "legend"]: return "res://assets/icons/gear_jade_magatama.png"
		return "res://assets/icons/gear_fox_bell.png"
	if rar == "legend": return "res://assets/icons/gear_imperial_odachi.png"
	if rar in ["rare", "epic"]: return "res://assets/icons/gear_sakura_katana.png"
	return "res://assets/icons/gear_wood_blade.png"


static func get_boss_key_for_chapter(ch_idx: int) -> String:
	match ch_idx:
		2: return "kendo_boss"
		4: return "ink_dragon"
		_: return "shogun"


static func _parse_stage_ch_num(stage: Dictionary) -> Array[int]:
	var sid: String = str(stage.get("id", "st-0-1"))
	var parts: PackedStringArray = sid.split("-")
	var ch_i: int = int(parts[1]) if parts.size() >= 3 and parts[1].is_valid_int() else 0
	var st_i: int = int(parts[2]) if parts.size() >= 3 and parts[2].is_valid_int() else 1
	return [ch_i, st_i]


static func get_enemy_key_for_stage(stage: Dictionary) -> String:
	var cn: Array[int] = _parse_stage_ch_num(stage)
	var ch_i: int = cn[0]
	var st_i: int = cn[1]
	if bool(stage.get("is_boss", false)):
		return get_boss_key_for_chapter(ch_i)
	var kind: String = str(stage.get("kind", "kana"))
	if kind == "kana":
		return "lantern" if (st_i % 2 == 0) else "fox"
	if kind == "morph":
		return "tengu" if (bool(stage.get("is_elite", false)) or st_i % 2 == 0) else "samurai"
	if kind == "keigo":
		return "fan_maiden"
	if kind == "kanji":
		return "tengu" if (st_i % 2 == 0) else "spirit"
	return "fan_maiden" if (st_i % 2 == 0) else "spirit"


static func get_mode_badge_text(stage: Dictionary) -> String:
	if bool(stage.get("is_boss", false)):
		return "综合 Boss"
	var kind: String = str(stage.get("kind", "kana"))
	match kind:
		"kana":
			var sub: String = str(stage.get("mode", "pitch"))
			return "假名拼合" if sub in ["kana_build", "dakuten", "yoon"] else "音调破盾"
		"morph":
			return "活用连招"
		"keigo":
			return "敬语交涉"
		"kanji":
			return "音训辨析"
		"syntax":
			return "语境斩句" if str(stage.get("mode", "")) == "surgery" else "接续装配"
		_:
			return "综合试炼"


static func build_stage_waves(stage: Dictionary, ch_idx_override: int = -1) -> Array[Dictionary]:
	var is_boss: bool = bool(stage.get("is_boss", false))
	var ch_idx: int = ch_idx_override
	if ch_idx < 0:
		ch_idx = _parse_stage_ch_num(stage)[0]
	var base_hp: int = 85 + ch_idx * 42
	var waves: Array[Dictionary] = []

	if is_boss:
		var w1_key: String = "lantern" if ch_idx == 0 else ("tengu" if ch_idx >= 3 else "fox")
		var m1: Dictionary = ENEMY_TEMPLATES[w1_key].duplicate()
		m1["max_hp"] = int(base_hp * 0.9)
		m1["mode"] = "kana" if ch_idx == 0 else "kanji" if ch_idx >= 3 else "kana"
		waves.append(m1)

		var w2_key: String = "fan_maiden" if ch_idx >= 2 else "samurai"
		var m2: Dictionary = ENEMY_TEMPLATES[w2_key].duplicate()
		m2["max_hp"] = int(base_hp * 1.25)
		m2["mode"] = "keigo" if ch_idx >= 2 else "morph"
		waves.append(m2)

		var b_key: String = get_boss_key_for_chapter(ch_idx)
		var boss: Dictionary = ENEMY_TEMPLATES[b_key].duplicate()
		boss["max_hp"] = int(base_hp * 2.5)
		boss["mode"] = "surgery" if ch_idx >= 3 else ("grammar" if ch_idx >= 1 else "kana")
		boss["is_boss"] = true
		waves.append(boss)
	else:
		var kind: String = str(stage.get("kind", "kana"))
		var primary_key: String = get_enemy_key_for_stage(stage)
		var alt_key: String = "fox" if primary_key == "lantern" else ("lantern" if primary_key == "fox" else ("samurai" if primary_key == "tengu" else ("tengu" if primary_key == "samurai" else ("spirit" if primary_key == "fan_maiden" else "fan_maiden"))))
		var sub_mode: String = str(stage.get("mode", "pitch"))
		var is_elite: bool = bool(stage.get("is_elite", false))
		var count: int = 2
		for w in range(count):
			var ek: String = primary_key if w == 0 else alt_key
			var e: Dictionary = ENEMY_TEMPLATES[ek].duplicate()
			var elite_mult: float = 1.35 if is_elite else 1.0
			e["max_hp"] = int(base_hp * float(e.get("hp_mult", 1.0)) * elite_mult * (1.0 + w * 0.28))
			if is_elite:
				e["shield"] = int(e.get("shield", 2)) + 1
			e["mode"] = "surgery" if (kind == "syntax" and sub_mode == "surgery") else ("grammar" if kind == "syntax" else kind)
			e["sub_mode"] = sub_mode
			waves.append(e)
	return waves


static func pick_loot_drop(ch_idx: int, is_boss: bool, force_rare: bool = false) -> Dictionary:
	var allowed: Array[Dictionary] = []
	for g in GEAR_POOL:
		var r: String = str(g["rarity"])
		if is_boss or force_rare:
			if r in ["rare", "epic", "legend"] or (ch_idx <= 1 and r == "uncommon"):
				allowed.append(g)
		else:
			if ch_idx == 0 and r in ["common", "uncommon"]:
				allowed.append(g)
			elif ch_idx <= 2 and r in ["uncommon", "rare"]:
				allowed.append(g)
			else:
				allowed.append(g)
	if allowed.is_empty():
		allowed.append(GEAR_POOL[0])
	var pick: Dictionary = allowed[randi() % allowed.size()].duplicate(true)
	pick["uid"] = "%s_%d" % [str(pick["id"]), randi() % 999999]
	pick["plus"] = 0
	return pick


static func calc_gear_stats(gear: Dictionary) -> Dictionary:
	var plus: int = int(gear.get("plus", 0))
	var mult: float = 1.0 + plus * 0.14
	var affix_val: float = float(gear.get("affix_val", 0.0)) * (1.0 + plus * 0.06)
	return {
		"atk": int(round(float(gear.get("atk", 0)) * mult)),
		"hp": int(round(float(gear.get("hp", 0)) * mult)),
		"crit": float(gear.get("crit", 0.0)) + plus * 0.008,
		"break_mult": float(gear.get("break_mult", 0.0)) + plus * 0.04,
		"affix": str(gear.get("affix", "")),
		"affix_val": affix_val,
		"affix_name": str(gear.get("affix_name", "")),
	}


static func get_upgrade_cost(gear: Dictionary) -> int:
	var plus: int = int(gear.get("plus", 0))
	var r: String = str(gear.get("rarity", "common"))
	var base: int = 35
	match r:
		"uncommon": base = 55
		"rare": base = 85
		"epic": base = 130
		"legend": base = 190
	return base + plus * 30
