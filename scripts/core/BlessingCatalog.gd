class_name BlessingCatalog
extends RefCounted

## V3 Roguelike Catalog: 20 blessings (4 archetypes x 5), 10 relics & 6 permanent meta talents.
## 100% semantically aligned with existing hand-drawn assets/icons/ and crisp geometric prefixes (zero blurry emojis).

const ARCHETYPE_META: Dictionary = {
	"flash": {
		"label": "一闪雷切",
		"short": "◆ 一闪",
		"icon_path": "res://assets/v35/archetype_flash.png",
		"color": Color("#C98316"),
		"bg": Color("#FFF8E0"),
		"border": Color("#E6B33E"),
	},
	"frost": {
		"label": "时停控场",
		"short": "◇ 时停",
		"icon_path": "res://assets/v35/archetype_frost.png",
		"color": Color("#2474B5"),
		"bg": Color("#EAF5FC"),
		"border": Color("#5BA8DE"),
	},
	"revenge": {
		"label": "复仇狂战",
		"short": "▲ 复仇",
		"icon_path": "res://assets/v35/archetype_revenge.png",
		"color": Color("#C93B37"),
		"bg": Color("#FDECEA"),
		"border": Color("#E4726E"),
	},
	"sakura": {
		"label": "词链割草",
		"short": "● 词链",
		"icon_path": "res://assets/v35/archetype_sakura.png",
		"color": Color("#BE4278"),
		"bg": Color("#FDF0F6"),
		"border": Color("#E484AD"),
	},
}

const RARITY_META: Dictionary = {
	"common": {"label": "普通", "color": Color("#5A6878"), "bg": Color("#F4F6F9"), "border": Color("#9BA8B8"), "weight": 50},
	"rare": {"label": "稀有", "color": Color("#2474B5"), "bg": Color("#EBF4FC"), "border": Color("#4C9EE0"), "weight": 30},
	"epic": {"label": "史诗", "color": Color("#7A49B8"), "bg": Color("#F4EEFC"), "border": Color("#A072DB"), "weight": 15},
	"legendary": {"label": "传说", "color": Color("#C98316"), "bg": Color("#FFF7E0"), "border": Color("#F0B038"), "weight": 5},
	"cursed": {"label": "诅咒", "color": Color("#F2C14E"), "bg": Color("#241236"), "border": Color("#D49B38"), "weight": 0},
}

## V4.5 Hades-style 2/4-piece Archetype Synergy Resonances
const SYNERGY_META: Dictionary = {
	"flash": {
		"symbol": "⚡",
		"label": "雷切",
		"color": Color("#E6A22E"),
		"aura_color": Color("#4FE4FF"),
		"tier2_name": "疾雷之势",
		"tier2_desc": "开局 1 层居合架势盾；一闪额外 +15% 奥义充能并附加 20% 雷伤",
		"tier4_name": "天照雷神域",
		"tier4_desc": "连续一闪每刀叠加 +18% 雷电倍率(上限+90%)，奥义充能 ×1.6",
	},
	"frost": {
		"symbol": "❄",
		"label": "银霜",
		"color": Color("#38A3E8"),
		"aura_color": Color("#78E8FF"),
		"tier2_name": "玄冰结界",
		"tier2_desc": "每累计答对 5 题自动生成 1 层冰霜护盾（每战最多 2 次，上限 4 层）",
		"tier4_name": "永恒冰庭",
		"tier4_desc": "怪物蓄力永久 -10%，冰霜护盾触发加速至每 4 题（不叠排错溢出）",
	},
	"revenge": {
		"symbol": "🔥",
		"label": "复仇",
		"color": Color("#E04844"),
		"aura_color": Color("#FF5A4E"),
		"tier2_name": "修罗执念",
		"tier2_desc": "真正受击掉血后，下题限时 +0.3s 且下一击伤害 ×1.35",
		"tier4_name": "不灭修罗身",
		"tier4_desc": "每局 1 次濒死锁血 1 HP + 获 2 层护盾 + 放满 100% 奥义",
	},
	"sakura": {
		"symbol": "🌸",
		"label": "樱雪",
		"color": Color("#D9538F"),
		"aura_color": Color("#FF8AC0"),
		"tier2_name": "落樱连舞",
		"tier2_desc": "每战首达 2 连 +1 花瓣盾；每 2 连追击、每 3 连回 7 HP；>6 连闪窗 +0.25s",
		"tier4_name": "千本樱风暴",
		"tier4_desc": "每 3 连击释放 1.65 倍樱花剑波并直接剥离敌人 1 层护盾",
	},
}

## V5.1 4 Archetype Active Ultimates (0 -> 100% Charge, Hotkey Q or Tap)
const ULTIMATE_META: Dictionary = {
	"flash": {
		"id": "ult_amaterasu_thunder",
		"archetype": "flash",
		"name": "天照・雷切瞬狱",
		"short": "雷切瞬狱",
		"symbol": "⚡",
		"color": Color("#A86CFF"),
		"accent": Color("#5EEAFF"),
		"desc": "全屏闪雷 5 连落雷轰击 + 强破 2 层护盾 + 巨额雷暴真伤",
	},
	"frost": {
		"id": "ult_absolute_zero",
		"archetype": "frost",
		"name": "冰华・绝对零度",
		"short": "绝对零度",
		"symbol": "❄",
		"color": Color("#2E8CE6"),
		"accent": Color("#8CF2FF"),
		"desc": "冻结接下来 2 题 ATB 倒计时（FROZEN），慢想也算一闪暴击",
	},
	"revenge": {
		"id": "ult_shura_blood_slash",
		"archetype": "revenge",
		"name": "修罗・血怒斩",
		"short": "修罗血怒",
		"symbol": "🔥",
		"color": Color("#C92A2A"),
		"accent": Color("#FFAA44"),
		"desc": "回复 20% HP + 获 1 层护盾 + 下一击 ×2.0（非 Boss 宿敌直接斩杀）",
	},
	"sakura": {
		"id": "ult_sakura_blizzard",
		"archetype": "sakura",
		"name": "樱吹雪・万花缭乱",
		"short": "万花缭乱",
		"symbol": "🌸",
		"color": Color("#C23A78"),
		"accent": Color("#FFB6D9"),
		"desc": "漫天樱花风暴削减敌人 28% HP + 直接叠加 +5 连击火焰",
	},
}

const BLESSINGS: Array[Dictionary] = [
	# ◆ 一闪雷切流 (5)
	{
		"id": "flash_thunder",
		"name": "拔刀雷鸣",
		"archetype": "flash",
		"rarity": "common",
		"icon_path": "res://assets/icons/icon_sword_slash.png",
		"color": "#C98316",
		"short_desc": "一闪斩额外追加 35% 落雷真伤",
		"max_stacks": 3,
		"effect": {"flash_bonus_dmg": 0.35},
	},
	{
		"id": "flash_window",
		"name": "神速樱刃",
		"archetype": "flash",
		"rarity": "epic",
		"icon_path": "res://assets/icons/gear_sakura_katana.png",
		"color": "#C98316",
		"short_desc": "一闪绝对判定窗口 +0.55 秒（不随减速虚胖）",
		"max_stacks": 1,
		"effect": {"flash_window_sec": 0.55},
	},
	{
		"id": "iai_crit",
		"name": "居合御太刀",
		"archetype": "flash",
		"rarity": "epic",
		"icon_path": "res://assets/icons/gear_imperial_odachi.png",
		"color": "#C98316",
		"short_desc": "连续 2 次一闪后，下次一闪倍率提升至 ×2.35",
		"max_stacks": 2,
		"effect": {"iai_streak_mult": 2.35},
	},
	{
		"id": "zanshin_heal",
		"name": "残心勾玉",
		"archetype": "flash",
		"rarity": "common",
		"icon_path": "res://assets/icons/gear_jade_magatama.png",
		"color": "#C98316",
		"short_desc": "每次一闪回复 7 HP（非一闪每 3 次答对亦回 6 HP）",
		"max_stacks": 3,
		"effect": {"flash_heal": 7},
	},
	{
		"id": "execute_blade",
		"name": "断钢绝斩",
		"archetype": "flash",
		"rarity": "legendary",
		"icon_path": "res://assets/icons/gear_imperial_odachi.png",
		"color": "#C98316",
		"short_desc": "敌人血量 ≤35% 时一闪斩杀，并回充 +25% 奥义能量",
		"max_stacks": 1,
		"effect": {"execute_hp_ratio": 0.35, "execute_ult_charge": 25.0},
	},

	# ◇ 时停控场流 (5)
	{
		"id": "frost_hourglass",
		"name": "银霜灵盾",
		"archetype": "frost",
		"rarity": "rare",
		"icon_path": "res://assets/icons/icon_shield_crystal.png",
		"color": "#2474B5",
		"short_desc": "基础答题倒计时 +0.75 秒（满 2 层 +1.5s）",
		"max_stacks": 2,
		"effect": {"time_bonus": 0.75},
	},
	{
		"id": "ice_gaze",
		"name": "寒晶结界",
		"archetype": "frost",
		"rarity": "rare",
		"icon_path": "res://assets/icons/icon_shield_crystal.png",
		"color": "#2474B5",
		"short_desc": "连击 ≥3 时怪物蓄力减缓 12%（不影响一闪绝对秒数）",
		"max_stacks": 2,
		"effect": {"combo_slow_rate": 0.12},
	},
	{
		"id": "true_eye",
		"name": "真眼古卷",
		"archetype": "frost",
		"rarity": "epic",
		"icon_path": "res://assets/icons/nav_codex.png",
		"color": "#2474B5",
		"short_desc": "每道 4 选 1 题自动灰掉 1 个错误选项",
		"max_stacks": 1,
		"effect": {"eliminate_wrong": 1},
	},
	{
		"id": "furigana_lens",
		"name": "振假名羽织",
		"archetype": "frost",
		"rarity": "common",
		"icon_path": "res://assets/icons/gear_linen_haori.png",
		"color": "#2474B5",
		"short_desc": "强制开启假名注音且基础伤害 +15%",
		"max_stacks": 2,
		"effect": {"force_furigana": true, "dmg_mult": 0.15},
	},
	{
		"id": "calm_barrier",
		"name": "静水轻铠",
		"archetype": "frost",
		"rarity": "rare",
		"icon_path": "res://assets/icons/gear_indigo_armor.png",
		"color": "#2474B5",
		"short_desc": "过关获得 1 层护盾并回复 6 HP（战后保留盾上限 3 层）",
		"max_stacks": 3,
		"effect": {"clear_shield": 1, "clear_heal": 6},
	},

	# ▲ 复仇狂战流 (5)
	{
		"id": "revenge_shield",
		"name": "不屈战铠",
		"archetype": "revenge",
		"rarity": "rare",
		"icon_path": "res://assets/icons/gear_indigo_armor.png",
		"color": "#C93B37",
		"short_desc": "每层开局自带 1 层护盾（碎盾免伤，仍归零连击）",
		"max_stacks": 2,
		"effect": {"floor_shield": 1},
	},
	{
		"id": "nemesis_hunter",
		"name": "宿敌灵铃",
		"archetype": "revenge",
		"rarity": "epic",
		"icon_path": "res://assets/icons/gear_fox_bell.png",
		"color": "#C93B37",
		"short_desc": "命中【宿敌词】伤害 ×1.7/×2.0 且回复 6%/11% HP",
		"max_stacks": 2,
		"effect": {"nemesis_mult": 1.7, "nemesis_heal_pct": 0.06},
	},
	{
		"id": "last_stand_fury",
		"name": "背水木刀",
		"archetype": "revenge",
		"rarity": "rare",
		"icon_path": "res://assets/icons/gear_wood_blade.png",
		"color": "#C93B37",
		"short_desc": "HP ≤45% 时伤害 +45% 且倒计时 +0.5s",
		"max_stacks": 2,
		"effect": {"low_hp_dmg": 0.45, "low_hp_time": 0.50},
	},
	{
		"id": "wrath_charge",
		"name": "怒火蓄刃",
		"archetype": "revenge",
		"rarity": "common",
		"icon_path": "res://assets/icons/icon_sword_slash.png",
		"color": "#C93B37",
		"short_desc": "每次答错/超时给下一刀叠加 +25% 复仇增伤（最多 2 栈）",
		"max_stacks": 2,
		"effect": {"wrath_dmg_per_stack": 0.25},
	},
	{
		"id": "blood_pact",
		"name": "赤血羽衣",
		"archetype": "revenge",
		"rarity": "legendary",
		"icon_path": "res://assets/icons/gear_shogun_mantle.png",
		"color": "#C93B37",
		"short_desc": "每击杀 1 只怪回复 6 HP，暴击率 +12%",
		"max_stacks": 2,
		"effect": {"kill_heal": 6, "crit_bonus": 0.12},
	},

	# ● 词链割草流 (5)
	{
		"id": "sakura_wave",
		"name": "樱吹雪剑气",
		"archetype": "sakura",
		"rarity": "rare",
		"icon_path": "res://assets/icons/gear_sakura_katana.png",
		"color": "#BE4278",
		"short_desc": "每 3 连击释放樱花斩波（+20 固定 + 30% 攻击真伤）",
		"max_stacks": 3,
		"effect": {"wave_dmg": 20, "wave_atk_ratio": 0.30},
	},
	{
		"id": "combo_engine",
		"name": "层塔连势",
		"archetype": "sakura",
		"rarity": "epic",
		"icon_path": "res://assets/icons/nav_tower.png",
		"color": "#BE4278",
		"short_desc": "每 1 点连击 +5% 伤害（上限 +80%，每战结束清零连击）",
		"max_stacks": 2,
		"effect": {"combo_dmg_pct": 0.05},
	},
	{
		"id": "bounty_flash",
		"name": "赏金宝箱",
		"archetype": "sakura",
		"rarity": "common",
		"icon_path": "res://assets/icons/icon_treasure_chest.png",
		"color": "#BE4278",
		"short_desc": "一闪击杀金币 +50% · 商铺 9 折 · 每 2 次一闪击杀 +1 盾",
		"max_stacks": 2,
		"effect": {"flash_gold_bonus": 0.50, "shop_discount": 0.10, "bounty_flash_shield": 1},
	},
	{
		"id": "sentence_breaker",
		"name": "破甲战旗",
		"archetype": "sakura",
		"rarity": "rare",
		"icon_path": "res://assets/icons/nav_campaign.png",
		"color": "#BE4278",
		"short_desc": "答对语境/拼句额外削 3 层护盾并增伤 +15%",
		"max_stacks": 2,
		"effect": {"sentence_shield_break": 3, "sentence_dmg_bonus": 0.15},
	},
	{
		"id": "combo_shield",
		"name": "落樱羽衣",
		"archetype": "sakura",
		"rarity": "legendary",
		"icon_path": "res://assets/icons/gear_shogun_mantle.png",
		"color": "#BE4278",
		"short_desc": "每达到 4 连击自动生成 1 层护盾（总上限 10 层）",
		"max_stacks": 2,
		"effect": {"combo_shield_step": 4},
	},
]

const RELICS: Array[Dictionary] = [
	{"id": "rel_tamamo_bell", "name": "玉藻金铃", "rarity": "rare", "cost": 115, "icon_path": "res://assets/v4/relic_kitsune_bell.png", "desc": "最大 HP +30 并立即回复 30 HP", "effect": {"max_hp": 30}},
	{"id": "rel_red_daruma", "name": "赤红祈福达摩", "rarity": "common", "cost": 85, "icon_path": "res://assets/v4/relic_daruma.png", "desc": "本局免费重抽祝福次数 +2", "effect": {"free_rerolls": 2}},
	{"id": "rel_kyoto_watch", "name": "京都怀表", "rarity": "rare", "cost": 120, "icon_path": "res://assets/v4/relic_pocket_watch.png", "desc": "每场战斗首题额外 +2.5s 缓充", "effect": {"first_q_time": 2.5}},
	{"id": "rel_senbon_charm", "name": "千本樱御守", "rarity": "epic", "cost": 160, "icon_path": "res://assets/v4/relic_sakura_amulet.png", "desc": "一闪伤害 +45% 且全伤害 +8%", "effect": {"flash_mult_bonus": 0.45, "dmg_mult": 0.08}},
	{"id": "rel_maneki_cat", "name": "招财百宝箱", "rarity": "common", "cost": 95, "icon_path": "res://assets/v35/icon_relic_box.png", "desc": "金币掉落 +25%；每持有 40G 全伤 +4%（上限 +20%）", "effect": {"gold_mult": 0.25, "hoard_atk_per_40g": 0.04}},
	{"id": "rel_iron_tsuba", "name": "黑铁木太刀", "rarity": "rare", "cost": 115, "icon_path": "res://assets/icons/gear_wood_blade.png", "desc": "每层开局额外获得 1 层护盾", "effect": {"floor_shield": 1}},
	{"id": "rel_ink_brush", "name": "金豪墨卷", "rarity": "epic", "cost": 145, "icon_path": "res://assets/icons/nav_codex.png", "desc": "语境填空与语序拼句伤害 +35%", "effect": {"sentence_dmg": 0.35}},
	{"id": "rel_jade_magatama", "name": "翡翠勾玉", "rarity": "epic", "cost": 155, "icon_path": "res://assets/icons/gear_jade_magatama.png", "desc": "基础攻击力 +10 且暴击率 +8%", "effect": {"atk": 10, "crit": 0.08}},
	{"id": "rel_matcha_flask", "name": "行旅羽织", "rarity": "common", "cost": 80, "icon_path": "res://assets/icons/gear_linen_haori.png", "desc": "篝火回血 +30%，淬火额外 +4% 攻击", "effect": {"campfire_heal_bonus": 0.30, "forge_bonus": 0.04}},
	{"id": "rel_shogun_seal", "name": "银樱披风", "rarity": "legendary", "cost": 195, "icon_path": "res://assets/icons/gear_shogun_mantle.png", "desc": "对精英与 Boss 伤害 +35%", "effect": {"boss_dmg": 0.35}},
]

## V5.1 High-Risk High-Reward Cursed Relics (Balanced Double-Edged Tier)
const CURSED_RELICS: Array[Dictionary] = [
	{
		"id": "cursed_muramasa",
		"name": "妖刀・村正",
		"rarity": "cursed",
		"cursed": true,
		"cost": 70,
		"icon_path": "res://assets/icons/gear_imperial_odachi.png",
		"pros": "全部伤害 ×1.35",
		"cons": "答错/超时穿透护盾额外受 8 点伤害",
		"desc": "【利】全部伤害 ×1.35 ｜ 【弊】答错/超时穿透护盾额外受 8 伤害",
		"effect": {"cursed_dmg_mult": 1.35, "cursed_extra_taken": 8},
	},
	{
		"id": "cursed_mirror",
		"name": "明察魔镜",
		"rarity": "cursed",
		"cursed": true,
		"cost": 65,
		"icon_path": "res://assets/icons/nav_codex.png",
		"pros": "每题强制排除 2 个错项（2 选 1）",
		"cons": "基础倒计时 -0.5s",
		"desc": "【利】4 选 1 强制排除 2 错项 ｜ 【弊】基础倒计时 -0.5s",
		"effect": {"cursed_eliminate": 2, "cursed_time_delta": -0.5},
	},
	{
		"id": "cursed_greed",
		"name": "贪欲招财面",
		"rarity": "cursed",
		"cursed": true,
		"cost": 60,
		"icon_path": "res://assets/v4/relic_kitsune_bell.png",
		"pros": "战后金币 ×1.8",
		"cons": "全局治疗 -30% 且篝火禁回血",
		"desc": "【利】战后金币 ×1.8 ｜ 【弊】全局治疗 -30% 且篝火禁回血",
		"effect": {"cursed_gold_factor": 1.8, "cursed_no_campfire_heal": true, "cursed_heal_mult": 0.70},
	},
	{
		"id": "cursed_hourglass",
		"name": "逆流时砂",
		"rarity": "cursed",
		"cursed": true,
		"cost": 65,
		"icon_path": "res://assets/v4/relic_pocket_watch.png",
		"pros": "基础倒计时 +1.8s（保留弱化一闪 ×1.25）",
		"cons": "一闪充能减半，禁用居合/4件套连闪加成",
		"desc": "【利】限时 +1.8s（弱化一闪 ×1.25） ｜ 【弊】充能减半且禁连闪加成",
		"effect": {"cursed_time_delta": 1.8, "cursed_weak_flash": true},
	},
	{
		"id": "cursed_blood_scroll",
		"name": "血契古卷",
		"rarity": "cursed",
		"cursed": true,
		"cost": 65,
		"icon_path": "res://assets/icons/gear_shogun_mantle.png",
		"pros": "每击杀 1 怪 +4% 终伤（上限 +48%）",
		"cons": "每场战斗开局扣 8 HP",
		"desc": "【利】每杀 +4% 终伤(上限+48%) ｜ 【弊】每战开局扣 8 HP",
		"effect": {"cursed_start_hp_loss": 8, "cursed_kill_dmg_pct": 0.04},
	},
	{
		"id": "cursed_blindfold",
		"name": "修罗盲带",
		"rarity": "cursed",
		"cursed": true,
		"cost": 70,
		"icon_path": "res://assets/icons/gear_fox_bell.png",
		"pros": "全部伤害 +28% 且灵石收益 +20%",
		"cons": "从第 0 层起强制隐藏假名注音",
		"desc": "【利】全伤 +28% · 碎片 +20% ｜ 【弊】第 0 层起强制隐藏假名",
		"effect": {"cursed_hide_furi": true, "cursed_dmg_bonus": 0.28, "cursed_shard_bonus": 0.20},
	},
]

# Effect keys are deliberately enumerable so tests can prove every tunable
# blessing value has a runtime consumer.  Consumers call get_effect_value() or
# the run engine's get_blessing_sum(), which records the key as read.
static var _runtime_effect_keys: Dictionary = {}


static func get_effect_value(blessing_id: String, effect_key: String, fallback: float = 0.0) -> float:
	_runtime_effect_keys[effect_key] = true
	var b: Dictionary = get_blessing(blessing_id)
	var effect: Dictionary = b.get("effect", {})
	return float(effect.get(effect_key, fallback))


static func mark_effect_consumed(effect_key: String) -> void:
	_runtime_effect_keys[effect_key] = true


static func get_runtime_effect_keys() -> Array[String]:
	var out: Array[String] = []
	for key in _runtime_effect_keys.keys():
		out.append(str(key))
	return out


static func get_catalog_effect_keys() -> Array[String]:
	var out: Array[String] = []
	for b in BLESSINGS:
		for key in (b.get("effect", {}) as Dictionary).keys():
			if not out.has(str(key)):
				out.append(str(key))
	for r in RELICS + CURSED_RELICS:
		for key in (r.get("effect", {}) as Dictionary).keys():
			if not out.has(str(key)):
				out.append(str(key))
	return out

const TALENTS: Array[Dictionary] = [
	{"id": "vitality", "name": "苍岚体魄", "icon_path": "res://assets/icons/gear_indigo_armor.png", "max_lv": 5, "per_lv": 8.0, "base_cost": 55, "step_cost": 45, "unit": "HP", "desc": "每级肉鸽初始最大生命 +8"},
	{"id": "hourglass", "name": "晶盾凝时", "icon_path": "res://assets/icons/icon_shield_crystal.png", "max_lv": 5, "per_lv": 0.16, "base_cost": 65, "step_cost": 55, "unit": "s", "desc": "每级基础答题倒计时 +0.16 秒"},
	{"id": "sharpness", "name": "锻刃心法", "icon_path": "res://assets/icons/gear_sakura_katana.png", "max_lv": 5, "per_lv": 3.0, "base_cost": 60, "step_cost": 50, "unit": "ATK", "desc": "每级肉鸽初始攻击力 +3"},
	{"id": "reroll_luck", "name": "宝匣灵签", "icon_path": "res://assets/icons/icon_treasure_chest.png", "max_lv": 3, "per_lv": 1.0, "base_cost": 70, "step_cost": 65, "unit": "次", "desc": "每级开局免费刷新祝福 +1 次"},
	{"id": "start_shield", "name": "御守羽衣", "icon_path": "res://assets/icons/gear_shogun_mantle.png", "max_lv": 3, "per_lv": 1.0, "base_cost": 80, "step_cost": 75, "unit": "盾", "desc": "每级首战开局初始护盾 +1（零空级）"},
	{"id": "shard_boost", "name": "言灵勾玉", "icon_path": "res://assets/v35/icon_shard.png", "max_lv": 5, "per_lv": 0.15, "base_cost": 60, "step_cost": 55, "unit": "%", "desc": "每级结算言灵碎片获取 +15%"},
]


static func get_blessing(bid: String) -> Dictionary:
	for b in BLESSINGS:
		if str(b["id"]) == bid:
			return b
	return {}


static func get_relic(rid: String) -> Dictionary:
	for r in RELICS:
		if str(r["id"]) == rid:
			return r
	for cr in CURSED_RELICS:
		if str(cr["id"]) == rid:
			return cr
	return {}


static func is_cursed_relic(rid: String) -> bool:
	for cr in CURSED_RELICS:
		if str(cr["id"]) == rid:
			return true
	return false


static func roll_cursed_relic(owned_ids: Array, rng: RandomNumberGenerator = null) -> Dictionary:
	var pool: Array[Dictionary] = []
	for cr in CURSED_RELICS:
		if not owned_ids.has(str(cr["id"])):
			pool.append(cr)
	if pool.is_empty():
		return CURSED_RELICS[0].duplicate(true)
	var idx: int = (rng.randi_range(0, pool.size() - 1) if rng != null else randi() % pool.size())
	return pool[idx].duplicate(true)


static func get_synergy_meta(archetype: String) -> Dictionary:
	return SYNERGY_META.get(archetype, SYNERGY_META["flash"])


static func get_ultimate_meta(archetype: String) -> Dictionary:
	return ULTIMATE_META.get(archetype, ULTIMATE_META["flash"])


static func get_talent(tid: String) -> Dictionary:
	for t in TALENTS:
		if str(t["id"]) == tid:
			return t
	return {}


static func get_talent_cost(tid: String, cur_lv: int) -> int:
	var t: Dictionary = get_talent(tid)
	if t.is_empty():
		return 999
	return int(t["base_cost"]) + cur_lv * int(t["step_cost"])


static func get_talent_bonus_text(tid: String, lv: int) -> String:
	match tid:
		"vitality":
			return "生命 +%d" % (lv * 8)
		"hourglass":
			return "限时 +%.2fs" % (float(lv) * 0.16)
		"sharpness":
			return "攻击 +%d" % (lv * 3)
		"reroll_luck":
			return "免费刷新 +%d 次" % lv
		"start_shield":
			return "首战护盾 +%d" % lv
		"shard_boost":
			return "碎片 +%d%%" % (lv * 15)
		_:
			return ""


static func roll_blessing_choices(owned_stacks: Dictionary, count: int = 3, rng: RandomNumberGenerator = null) -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	for b in BLESSINGS:
		var bid: String = str(b["id"])
		var cur: int = int(owned_stacks.get(bid, 0))
		if cur < int(b.get("max_stacks", 1)):
			pool.append(b)
	if pool.size() <= count:
		return pool.duplicate(true)

	var picks: Array[Dictionary] = []
	var working: Array[Dictionary] = pool.duplicate()
	for _i in range(count):
		if working.is_empty():
			break
		var total_w: int = 0
		for item in working:
			var rm: Dictionary = RARITY_META.get(str(item["rarity"]), RARITY_META["common"])
			total_w += int(rm["weight"])
		var roll_val: int = (rng.randi_range(0, total_w - 1) if rng != null else randi() % total_w)
		var acc: int = 0
		var chosen_idx: int = 0
		for idx in range(working.size()):
			var rm: Dictionary = RARITY_META.get(str(working[idx]["rarity"]), RARITY_META["common"])
			acc += int(rm["weight"])
			if roll_val < acc:
				chosen_idx = idx
				break
		picks.append(working[chosen_idx].duplicate(true))
		working.remove_at(chosen_idx)
	return picks


static func roll_relic(owned_ids: Array, rng: RandomNumberGenerator = null) -> Dictionary:
	var pool: Array[Dictionary] = []
	for r in RELICS:
		if not owned_ids.has(str(r["id"])):
			pool.append(r)
	if pool.is_empty():
		return RELICS[0].duplicate(true)
	var idx: int = (rng.randi_range(0, pool.size() - 1) if rng != null else randi() % pool.size())
	return pool[idx].duplicate(true)


static func get_archetype_meta(archetype: String) -> Dictionary:
	return ARCHETYPE_META.get(archetype, ARCHETYPE_META["flash"])


static func get_rarity_meta(rarity: String) -> Dictionary:
	return RARITY_META.get(rarity, RARITY_META["common"])
