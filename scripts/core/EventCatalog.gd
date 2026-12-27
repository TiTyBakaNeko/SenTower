class_name EventCatalog
extends RefCounted

## V3.5 Mystery Event Room Catalog: 8 Japanese-themed learning & risk-reward roguelike events.
## All icons reuse existing hand-drawn res://assets/icons/ textures.

const EVENTS: Array[Dictionary] = [
	{
		"id": "ev_inari_lottery",
		"title": "稻荷狐狸签",
		"subtitle": "朱红鸟居下摇响铃铛，狐神将赐予未知命数",
		"icon_path": "res://assets/icons/gear_fox_bell.png",
		"accent": "#C93B37",
		"choices": [
			{"id": "shake_lot", "label": "诚心摇签（赌运）", "desc": "70% 获得稀有/史诗祝福 · 30% 扣 22 HP 得 55G"},
			{"id": "offer_gold", "label": "供奉 20G 祈福", "desc": "必得 +2 层护盾并回复 20 HP（不足时改获 15G 结缘礼）"},
		],
	},
	{
		"id": "ev_kyoto_teahouse",
		"title": "京都老茶屋",
		"subtitle": "竹帘微风拂过宇治茶香，稍作喘息或研习错题",
		"icon_path": "res://assets/icons/gear_linen_haori.png",
		"accent": "#2E8B57",
		"choices": [
			{"id": "matcha_rest", "label": "饮抹茶小憩", "desc": "回复 40% 最大 HP（满血时改为 +1 层护盾）"},
			{"id": "study_nemesis", "label": "28G 研习错题录", "desc": "化解最多 2 个宿敌词，本局暴击率永久 +12%"},
		],
	},
	{
		"id": "ev_kengo_duel",
		"title": "剑豪踢馆",
		"subtitle": "浪人剑豪拦路邀战！接下一道超纲 4.5s 极速快斩",
		"icon_path": "res://assets/icons/gear_imperial_odachi.png",
		"accent": "#D9901E",
		"choices": [
			{"id": "accept_duel", "label": "拔刀接招（高难挑战！）", "desc": "超纲一档 4.5s 词题：答对获传说/史诗遗物+30G，答错掉 28 HP"},
			{"id": "decline_duel", "label": "拱手避战", "desc": "稳妥离开，获得 45G 路费"},
		],
	},
	{
		"id": "ev_old_bookstall",
		"title": "古书摊残卷",
		"subtitle": "泛黄书架夹着前人批注，可修补弱点或淬炼祝福",
		"icon_path": "res://assets/icons/nav_codex.png",
		"accent": "#2474B5",
		"choices": [
			{"id": "mend_scroll", "label": "免费修补错题卷", "desc": "加护 2 个未掌握词并回复 15 HP"},
			{"id": "temper_blessing", "label": "30G 淬炼残卷", "desc": "随机强化 1 张已有祝福（无祝福则赠 1 张）"},
		],
	},
	{
		"id": "ev_jizo_shrine",
		"title": "地藏菩萨供奉",
		"subtitle": "石像静立樱花小径旁，以气血为诚可换史诗言灵",
		"icon_path": "res://assets/icons/gear_jade_magatama.png",
		"accent": "#7A49B8",
		"choices": [
			{"id": "blood_offering", "label": "献出 25% 最大 HP", "desc": "必得 1 张随机史诗祝福（最低保留 1 HP，池空免扣血）"},
			{"id": "silent_prayer", "label": "合十默祷", "desc": "获得 1 层护盾并回复 12 HP"},
		],
	},
	{
		"id": "ev_maneki_chest",
		"title": "招财猫宝匣",
		"subtitle": "金漆木匣在屋檐下轻晃，不知藏着遗物还是伏兵",
		"icon_path": "res://assets/icons/icon_treasure_chest.png",
		"accent": "#C98316",
		"choices": [
			{"id": "safe_gold", "label": "稳妥取走金币", "desc": "直接获得 75G"},
			{"id": "open_mystery", "label": "打开神秘宝匣", "desc": "50% 直接得随机遗物 · 50% 遭遇伏击精英（胜后掉精英赏金+遗物）"},
		],
	},
	{
		"id": "ev_sakura_haiku",
		"title": "樱下句会",
		"subtitle": "风吹落樱满庭，俳句同好邀你共赏一枚四字熟语",
		"icon_path": "res://assets/icons/gear_sakura_katana.png",
		"accent": "#BE4278",
		"choices": [
			{"id": "recite_idiom", "label": "吟咏四字熟语", "desc": "习得 1 则熟语小科普，获 +1 层常驻护盾与 35 言灵碎片"},
			{"id": "leave_poem", "label": "题诗留念", "desc": "回复 20 HP 并获得 35G"},
		],
	},
	{
		"id": "ev_word_smith",
		"title": "言灵铁匠铺",
		"subtitle": "炉火映红铁砧，老师傅愿替你重铸祝福或护甲",
		"icon_path": "res://assets/icons/icon_sword_slash.png",
		"accent": "#C93B37",
		"choices": [
			{"id": "upgrade_blessing", "label": "强化现有祝福（Stack +1）", "desc": "选 1 张已有未满层祝福叠加 1 层（无祝福则免费锻造 1 张）"},
			{"id": "reforge_armor", "label": "重铸护甲", "desc": "本局最大 HP +28 并立即回复 20 HP"},
		],
	},
	{
		"id": "ev_cursed_altar",
		"title": "暗夜禁忌祭坛",
		"subtitle": "紫焰石龛中封印着双刃剑妖器，敢缔结血契换取破格之力吗？",
		"icon_path": "res://assets/icons/gear_imperial_odachi.png",
		"accent": "#6E2B9E",
		"choices": [
			{"id": "accept_curse", "label": "缔结血契 · 汲取【诅咒遗物】", "desc": "立即获得 1 件随机暗紫赤金【诅咒遗物】＋ 40G（高风险高回报！）"},
			{"id": "purify_altar", "label": "净化祭坛稳妥离开", "desc": "回复 16 HP 并获 +1 层护盾"},
		],
	},
]

const IDIOMS: Array[Dictionary] = [
	{"word": "一期一会", "reading": "いちごいちえ", "meaning": "一生一次的相遇，珍惜每次相会。"},
	{"word": "温故知新", "reading": "おんこちしん", "meaning": "温习旧知，领悟新理。"},
	{"word": "切磋琢磨", "reading": "せっさたくま", "meaning": "互相切磋交流，共同精进。"},
	{"word": "以心伝心", "reading": "いしんでんしん", "meaning": "心意相通，不必多言。"},
	{"word": "桜梅桃李", "reading": "おうばいとうり", "meaning": "各具特色，不必强求与他人雷同。"},
	{"word": "一石二鳥", "reading": "いっせきにちょう", "meaning": "一举两得，事半功倍。"},
	{"word": "七転八起", "reading": "しちてんはっき", "meaning": "百折不挠，跌倒七次爬起八次。"},
	{"word": "初志貫徹", "reading": "しょしかんてつ", "meaning": "不忘初心，贯彻到底。"},
]


static func get_event(event_id: String) -> Dictionary:
	for ev in EVENTS:
		if str(ev["id"]) == event_id:
			return ev
	return EVENTS[0]


static func pick_random_event(rng: RandomNumberGenerator = null, exclude_ids: Array = []) -> Dictionary:
	var pool: Array[Dictionary] = []
	for ev in EVENTS:
		if not exclude_ids.has(str(ev["id"])):
			pool.append(ev)
	if pool.is_empty():
		pool = EVENTS.duplicate()
	var idx: int = (rng.randi_range(0, pool.size() - 1) if rng != null else randi() % pool.size())
	return pool[idx]


static func pick_random_idiom(rng: RandomNumberGenerator = null) -> Dictionary:
	var idx: int = (rng.randi_range(0, IDIOMS.size() - 1) if rng != null else randi() % IDIOMS.size())
	return IDIOMS[idx]
