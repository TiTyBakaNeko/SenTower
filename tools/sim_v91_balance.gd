extends SceneTree

## V9.1 战斗节奏与装备/技能价值实测脚本（100% 复用真实 SaveManager / RoguelikeRun / GameConfig 公式）

func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var sm: Node = root.get_node("SaveManager")
	var rl: Node = root.get_node("RoguelikeRun")
	sm.call("load_save")

	# 备份原始存档以便实测结束不污染本地用户存档
	var backup_json: String = str(sm.call("export_json"))

	print("===== V9.1 COMBAT PACING SIMULATION =====")
	var configs: Array[Dictionary] = [
		{"name": "白板起步(+0三件/无流派)", "mode": "whiteboard"},
		{"name": "中期蓝紫(+4三件/2件套)", "mode": "mid"},
		{"name": "毕业传说(+8三件/4件套)", "mode": "end"},
	]

	for cfg in configs:
		_setup_profile(sm, rl, str(cfg["mode"]))
		var bs: Dictionary = sm.call("get_roguelike_base_stats")
		var normal_q: int = _sim_encounter(rl, "normal", 1)
		var elite_q: int = _sim_encounter(rl, "elite", 3)
		var boss_q: int = _sim_encounter(rl, "boss", 7)
		print("[%s] ATK=%d HP=%d CRIT=%.0f%% BRK=%.2fx | 普通(2波)=%d题 | 精英=%d题 | Boss(含二阶段)=%d题" % [
			str(cfg["name"]),
			int(bs["atk"]),
			int(bs["max_hp"]),
			float(bs["crit"]) * 100.0,
			float(bs["break_mult"]),
			normal_q, elite_q, boss_q
		])

	sm.call("import_json", backup_json)
	print("===== DONE =====")
	quit(0)


func _setup_profile(sm: Node, rl: Node, mode: String) -> void:
	sm.data["coins"] = 5000
	sm.data["talents"] = {}
	sm.data["hero_lv"] = 1
	sm.data["inventory"] = [
		{"uid": "starter_wp", "id": "wp_wood", "slot": "weapon", "name": "樱木言灵刀", "rarity": "common", "atk": 12, "hp": 0, "crit": 0.05, "break_mult": 0.10, "affix": "morph_dmg", "affix_val": 0.10, "plus": 0},
		{"uid": "starter_ar", "id": "ar_linen", "slot": "armor", "name": "青绀旅装羽织", "rarity": "common", "atk": 0, "hp": 45, "crit": 0.0, "break_mult": 0.0, "affix": "grammar_shield", "affix_val": 0.15, "plus": 0},
		{"uid": "starter_ch", "id": "ch_bell", "slot": "charm", "name": "清音纸铃护符", "rarity": "common", "atk": 5, "hp": 20, "crit": 0.03, "break_mult": 0.15, "affix": "pitch_fever", "affix_val": 0.10, "plus": 0},
	]
	sm.data["equipped"] = {"weapon": "starter_wp", "armor": "starter_ar", "charm": "starter_ch"}

	if mode == "mid":
		sm.data["inventory"].append({"uid": "mid_wp", "id": "wp_sakura", "slot": "weapon", "name": "樱风连音刃", "rarity": "rare", "atk": 38, "hp": 20, "crit": 0.12, "break_mult": 0.25, "affix": "pitch_fever", "affix_val": 0.15, "plus": 4})
		sm.data["inventory"].append({"uid": "mid_ar", "id": "ar_forge", "slot": "armor", "name": "赤漆机关轻铠", "rarity": "rare", "atk": 12, "hp": 165, "crit": 0.04, "break_mult": 0.10, "affix": "grammar_shield", "affix_val": 0.40, "plus": 4})
		sm.data["inventory"].append({"uid": "mid_ch", "id": "ch_talisman", "slot": "charm", "name": "青岚狐灵玉佩", "rarity": "rare", "atk": 18, "hp": 70, "crit": 0.09, "break_mult": 0.30, "affix": "morph_dmg", "affix_val": 0.22, "plus": 4})
		sm.data["equipped"] = {"weapon": "mid_wp", "armor": "mid_ar", "charm": "mid_ch"}
		sm.data["talents"] = {"sharpness": 2, "vitality": 2}
	elif mode == "end":
		sm.data["inventory"].append({"uid": "end_wp", "id": "wp_kyoto", "slot": "weapon", "name": "紫宸天丛云", "rarity": "legend", "atk": 84, "hp": 60, "crit": 0.22, "break_mult": 0.50, "affix": "all_dmg", "affix_val": 0.28, "plus": 8})
		sm.data["inventory"].append({"uid": "end_ar", "id": "ar_sakura", "slot": "armor", "name": "银樱将军羽衣", "rarity": "legend", "atk": 32, "hp": 390, "crit": 0.10, "break_mult": 0.22, "affix": "combo_guard", "affix_val": 0.35, "plus": 8})
		sm.data["inventory"].append({"uid": "end_ch", "id": "ch_crown", "slot": "charm", "name": "言叶神乐勾玉", "rarity": "legend", "atk": 44, "hp": 160, "crit": 0.16, "break_mult": 0.55, "affix": "all_dmg", "affix_val": 0.30, "plus": 8})
		sm.data["equipped"] = {"weapon": "end_wp", "armor": "end_ar", "charm": "end_ch"}
		sm.data["talents"] = {"sharpness": 5, "vitality": 5}

	sm.call("set_selected_class_id", "flash")
	rl.call("start_new_run", "tower_n5", [], 91001)
	if mode == "whiteboard":
		# 纯白板：清空起手祝福与遗物，模拟完全不选流派
		rl.blessings.clear()
		rl.relics.clear()
		rl.ultimate_charge = 0.0
	elif mode == "end":
		rl.call("apply_blessing", "flash_window")
		rl.call("apply_blessing", "iai_crit")
		rl.ultimate_charge = 0.0
	else:
		rl.ultimate_charge = 0.0


func _sim_encounter(rl: Node, ntype: String, f_idx: int) -> int:
	var tower: Dictionary = rl.call("get_current_tower")
	var hp_scale: float = float(tower.get("hp_scale", 1.0))
	var ff: float = minf(float(f_idx), 16.0)
	var e_pool: Array = tower.get("enemies", ["fox", "lantern"])
	rl.call("reset_boss_phase2")
	rl.combo = 0
	rl.flash_streak = 0
	rl.ultimate_charge = 0.0

	var waves: Array[Dictionary] = []
	if ntype == "boss":
		var tpl: Dictionary = GameConfig.ENEMY_TEMPLATES.get(str(tower.get("boss", "shogun")), GameConfig.ENEMY_TEMPLATES["shogun"]).duplicate()
		tpl["max_hp"] = int(round((620.0 + ff * 32.0) * float(tpl.get("hp_mult", 2.4)) * hp_scale))
		tpl["shield"] = maxi(6, int(tpl.get("shield", 4)) + 2)
		tpl["is_boss"] = true
		waves.append(tpl)
	elif ntype == "elite":
		var tpl: Dictionary = GameConfig.ENEMY_TEMPLATES.get(str(tower.get("elite", "tengu")), GameConfig.ENEMY_TEMPLATES["tengu"]).duplicate()
		tpl["max_hp"] = int(round((710.0 + ff * 40.0) * float(tpl.get("hp_mult", 1.45)) * hp_scale))
		tpl["shield"] = maxi(6, int(tpl.get("shield", 3)) + 3)
		tpl["is_elite"] = true
		waves.append(tpl)
	else:
		for w in range(2):
			var ek: String = str(e_pool[(f_idx + w) % e_pool.size()])
			var tpl: Dictionary = GameConfig.ENEMY_TEMPLATES.get(ek, GameConfig.ENEMY_TEMPLATES["fox"]).duplicate()
			tpl["max_hp"] = int(round((250.0 + ff * 18.0 + w * 28.0) * float(tpl.get("hp_mult", 1.0)) * hp_scale))
			tpl["shield"] = maxi(4, int(tpl.get("shield", 2)) + 2)
			waves.append(tpl)

	var total_q: int = 0
	var is_be: bool = (ntype in ["boss", "elite"])
	for tpl in waves:
		var e_hp: int = int(tpl["max_hp"])
		var e_max: int = e_hp
		var e_sh: int = int(tpl["shield"])
		var e_broken: bool = false
		var is_boss: bool = bool(tpl.get("is_boss", false))
		while e_hp > 0 and total_q < 60:
			# 主动奥义满能量立即释放（与真实高玩一致）
			if bool(rl.call("can_cast_ultimate")):
				var ures: Dictionary = rl.call("cast_ultimate", e_hp, e_max, e_sh)
				e_hp = maxi(0, e_hp - int(ures.get("damage", 0)))
				e_sh = maxi(0, e_sh - int(ures.get("shield_break", 0)))
				if e_sh == 0:
					e_broken = true
				if is_boss and tpl.has("phase2_domain") and not bool(rl.phase2_active) and (float(e_hp) <= float(e_max) * 0.60 or e_hp <= 0):
					if e_hp <= 0:
						e_hp = 1
					var p2: Dictionary = rl.call("activate_boss_phase2", tpl["phase2_domain"])
					e_sh = mini(int(tpl["shield"]) + 2, e_sh + int(p2.get("extra_shields", 0)))
					e_broken = (e_sh == 0)
				if e_hp <= 0:
					break

			total_q += 1
			var is_flash: bool = true
			var q_type: String = "grammar_drill" if (total_q % 4 == 0) else "vocab_jp2zh"
			rl.combo += 1
			rl.flash_streak += 1
			rl.call("add_ultimate_charge", is_flash)
			var res: Dictionary = rl.call("compute_attack_damage", is_flash, false, q_type, e_hp, e_max, e_broken, is_be, is_boss)
			var sh_dmg: int = int(rl.call("get_shield_break_amount", q_type, is_flash)) + int(res.get("extra_shield_break", 0))
			if e_sh > 0:
				e_sh = maxi(0, e_sh - sh_dmg)
				if e_sh == 0:
					e_broken = true
			e_hp = maxi(0, e_hp - int(res["damage"]))
			if is_boss and tpl.has("phase2_domain") and not bool(rl.phase2_active) and (float(e_hp) <= float(e_max) * 0.60 or e_hp <= 0):
				if e_hp <= 0:
					e_hp = 1
				var p2b: Dictionary = rl.call("activate_boss_phase2", tpl["phase2_domain"])
				e_sh = mini(int(tpl["shield"]) + 2, e_sh + int(p2b.get("extra_shields", 0)))
				e_broken = (e_sh == 0)
	return total_q
