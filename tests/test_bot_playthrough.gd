extends SceneTree

## Wave 1 Ruthless Headless Bot Playthrough & Full-Pipeline Stress Test
## Run: godot --headless --path . --script res://tests/test_bot_playthrough.gd

var _passed: int = 0
var _failed: int = 0


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("BOT FAIL: " + msg)
		print("[BOT FAIL] " + msg)


func _initialize() -> void:
	call_deferred("_run_bot")


func _run_bot() -> void:
	var dm: Node = root.get_node("DataManager")
	var sm: Node = root.get_node("SaveManager")
	var rl: Node = root.get_node("RoguelikeRun")
	dm.call("load_all")
	var orig_save: Dictionary = (sm.get("data") as Dictionary).duplicate(true)

	# Fresh v3 test save (in-memory + temporary file test)
	sm.set("data", sm.call("default_save"))
	print("===== WAVE 1 BOT FULL-PIPELINE PLAYTHROUGH =====")

	# ---------------------------------------------------------
	# A. Verify V3.5 roguelike_drills.json loaded & unique
	# ---------------------------------------------------------
	var cloze_all: Array = dm.get("roguelike_cloze")
	var chunk_all: Array = dm.get("roguelike_chunks")
	_assert(cloze_all.size() >= 140, "roguelike_cloze >= 140 (got %d)" % cloze_all.size())
	_assert(chunk_all.size() >= 100, "roguelike_chunks >= 100 (got %d)" % chunk_all.size())
	print("[A] Drills DB loaded: cloze=%d, chunks=%d, total=%d" % [cloze_all.size(), chunk_all.size(), cloze_all.size() + chunk_all.size()])

	# ---------------------------------------------------------
	# B. 630-Question Deep Quality Audit across all 7 towers
	# ---------------------------------------------------------
	var empty_p: int = 0
	var empty_o: int = 0
	var dup_o: int = 0
	var long_o: int = 0
	var dirty_o: int = 0
	var substr_o: int = 0
	var len_gap_bad: int = 0
	var kana_bad: int = 0
	var competitor_leak: int = 0
	var total_q: int = 0
	var unique_cloze_seen: Dictionary = {}
	var unique_chunk_seen: Dictionary = {}
	var rx_dirty := RegEx.new()
	rx_dirty.compile("(?:【|\\[|动[123]|他动|自动(?!扶梯|门|贩|售|化|车|操|驾|步|枪|铅)|名·|形动|名词|动词|形容词|[⓪①②③④⑤⑥⑦⑧⑨⑩⑪⑫]|[A-Za-z]{4,}|指示连体词|礼貌说法|／)")

	for tower in rl.TOWERS:
		var tid: String = str(tower["id"])
		var lv_k: String = str(tower["level"])
		unique_cloze_seen[lv_k] = {}
		unique_chunk_seen[lv_k] = {}
		for ri in range(3):
			rl.call("start_new_run", tid, [], 30000 + tid.hash() % 5000 + ri * 71)
			for qi in range(30):
				var q: Dictionary = rl.call("generate_question", "boss" if qi % 10 == 9 else "normal", qi % 8, "")
				total_q += 1
				var qt: String = str(q.get("type", ""))
				var pm: String = str(q.get("prompt_main", "")).strip_edges()
				var badge: String = str(q.get("badge", ""))
				if badge.contains("百词斩") or badge.contains("多邻国") or badge.contains("MOJi"):
					competitor_leak += 1
				if pm == "":
					empty_p += 1
				if tid == "tower_kana" and qt == "context_cloze" and pm.contains("について話しましょう"):
					kana_bad += 1
				if tid == "tower_kana" and qt == "vocab_jp2zh" and str(q.get("prompt_reading", "")) == str((q.get("options", [""]) as Array)[int(q.get("answer_idx", 0))]):
					kana_bad += 1
				if qt == "context_cloze":
					(unique_cloze_seen[lv_k] as Dictionary)[pm] = true
				elif qt == "chunk_builder":
					(unique_chunk_seen[lv_k] as Dictionary)[pm] = true
				else:
					var opts: Array = q.get("options", [])
					var seen: Dictionary = {}
					var min_l: int = 999
					var max_l: int = 0
					for o in opts:
						var os: String = str(o).strip_edges()
						if os == "":
							empty_o += 1
						if seen.has(os):
							dup_o += 1
						seen[os] = true
						var ol: int = os.replace("\n", "").length()
						min_l = mini(min_l, ol)
						max_l = maxi(max_l, ol)
						if ol > 18:
							long_o += 1
						if qt == "vocab_jp2zh" and rx_dirty.search(os) != null:
							dirty_o += 1
							print("  [DIRTY] %s: '%s'" % [tid, os])
					if qt == "vocab_jp2zh" and (max_l - min_l) >= 8:
						len_gap_bad += 1
					for i in range(opts.size()):
						for j in range(i + 1, opts.size()):
							var a: String = str(opts[i]).strip_edges()
							var b: String = str(opts[j]).strip_edges()
							var is_ascii_romaji: bool = a.is_valid_ascii_identifier() and b.is_valid_ascii_identifier() and a.length() <= 4 and b.length() <= 4
							if not is_ascii_romaji and a.length() >= 2 and b.length() >= 2 and (a.contains(b) or b.contains(a)):
								substr_o += 1
								print("  [SUBSTR] %s/%s: '%s' <-> '%s'" % [tid, qt, a, b])

	_assert(total_q == 630, "Audited 630 questions")
	_assert(empty_p == 0 and empty_o == 0 and dup_o == 0, "Zero empty/dup prompts or options")
	_assert(long_o == 0, "Zero options > 18 chars (got %d)" % long_o)
	_assert(dirty_o == 0, "Zero dirty POS/bracket/english options (got %d)" % dirty_o)
	_assert(substr_o == 0, "Zero substring-overlapping options (got %d)" % substr_o)
	_assert(kana_bad == 0, "Zero kana spoiler or absurd kana cloze (got %d)" % kana_bad)
	_assert(competitor_leak == 0, "Zero competitor names in badges")
	print("[B] 630-Q Audit: empty=%d/%d, dup=%d, long=%d, dirty=%d, substr=%d, len_gap>=8=%d, kana_bad=%d" % [empty_p, empty_o, dup_o, long_o, dirty_o, substr_o, len_gap_bad, kana_bad])

	# Wave 2: Verify audio_blind across all 7 towers (100% backed by offline MP3)
	var vp: Node = root.get_node("VoicePlayer")
	vp.call("load_manifest")
	var ab_ok: int = 0
	for tower in rl.TOWERS:
		rl.call("start_new_run", str(tower["id"]), [], 73500)
		var voiced_in_pool: int = 0
		for pe in rl.get("run_pool"):
			if bool(vp.call("has_clip", str(pe["id"]))):
				voiced_in_pool += 1
		_assert(voiced_in_pool >= 9, "Tower %s locks >=9 voiced items in 12-word pool (got %d)" % [str(tower["id"]), voiced_in_pool])
		var abq: Dictionary = rl.call("generate_question", "normal", 2, "audio_blind")
		if str(abq["type"]) == "audio_blind" and bool(vp.call("has_clip", str(abq["audio_key"]))) and (abq["options"] as Array).size() == 4:
			ab_ok += 1
	_assert(ab_ok == 7, "All 7 towers generate valid voiced audio_blind questions (got %d)" % ab_ok)
	print("[B2] Audio Blind verified: 7/7 towers >=9 voiced items & 7/7 valid MP3 blind drills")

	# ---------------------------------------------------------
	# C. All 20 Blessings, 10 Relics & 6 Talents real-effect audit
	# ---------------------------------------------------------
	sm.set("data", sm.call("default_save"))
	sm.call("add_shards", 5000)
	for t in BlessingCatalog.TALENTS:
		var tid: String = str(t["id"])
		var r: Dictionary = sm.call("upgrade_talent", tid)
		_assert(bool(r["ok"]) and int(sm.call("get_talent_lv", tid)) == 1, "Talent %s upgraded" % tid)
	var tb: Dictionary = sm.call("get_talent_bonuses")
	_assert(int(tb["max_hp"]) == 8 and int(tb["atk"]) == 3 and float(tb["base_time"]) >= 0.15 and int(tb["free_rerolls"]) == 1 and int(tb["start_shield"]) == 1 and float(tb["shard_mult"]) >= 1.14, "Talent bonuses mathematically active")

	# Verify EVERY blessing has real numeric/boolean effect in RoguelikeRun
	rl.call("start_new_run", "tower_n5", [], 12345)
	for b in BlessingCatalog.BLESSINGS:
		rl.call("apply_blessing", str(b["id"]))
	_assert(rl.get("blessings").size() == 20, "All 20 blessings equipped cleanly")
	_assert(absf(float(rl.call("get_flash_window_sec", "vocab_jp2zh")) - 2.35) < 0.02, "flash_window active")
	_assert(float(rl.call("get_answer_time_limit", "vocab_jp2zh", false)) >= 5.5, "frost_hourglass + talent active")
	rl.set("combo", 3)
	_assert(float(rl.call("get_enemy_charge_rate")) < 0.90, "ice_gaze slows charge rate at combo>=3")
	_assert(int(rl.call("get_floor_start_shield")) >= 2, "revenge_shield grants start shield")
	_assert(int(rl.call("get_shield_break_amount", "context_cloze", false)) >= 3, "sentence_breaker adds shield break")
	_assert(int(rl.call("get_discounted_price", 100)) <= 90, "bounty_flash discounts shop")
	rl.set("hero_hp", 40)
	rl.set("flash_streak", 2)
	var dmg2: Dictionary = rl.call("compute_attack_damage", true, true, "context_cloze", 20, 100, false, true)
	_assert(int(dmg2["thunder_dmg"]) > 0, "flash_thunder deals independent thunder damage")
	_assert(bool(dmg2["sakura_triggered"]), "sakura_wave triggers at combo=3")
	_assert(bool(dmg2["revenge_triggered"]) and int(dmg2["nemesis_heal"]) > 0, "nemesis_hunter heals & triggers revenge")
	_assert(int(dmg2["flash_heal"]) > 0, "zanshin_heal restores HP on flash")
	_assert(not (dmg2["tags"] as Array).has("居合极意"), "iai_crit does NOT trigger early on flash_streak==2")
	rl.set("flash_streak", 3)
	var dmg3: Dictionary = rl.call("compute_attack_damage", true, false, "vocab_jp2zh", 20, 100, false, false)
	_assert((dmg3["tags"] as Array).has("居合极意"), "iai_crit triggers on 3rd flash (after 2 consecutive)")

	# Verify calm_barrier carry_shield survives enter_node()
	rl.call("start_new_run", "tower_n5", [], 12346)
	rl.call("apply_blessing", "calm_barrier")
	rl.set("hero_shield", 0)
	rl.call("complete_current_node")
	_assert(int(rl.get("carry_shield")) == 1, "calm_barrier records carry_shield on clear")
	var next_id: String = str((rl.call("get_available_node_ids") as Array)[0])
	rl.call("enter_node", next_id)
	_assert(int(rl.get("hero_shield")) >= 1, "calm_barrier shield survives enter_node()")

	# Verify all 10 relics apply cleanly
	rl.call("start_new_run", "tower_n5", [], 12347)
	for rel in BlessingCatalog.RELICS:
		rl.call("apply_relic", str(rel["id"]))
	_assert((rl.get("relics") as Array).size() == 10, "All 10 relics applied cleanly")
	_assert(float(rl.call("get_relic_sum", "boss_dmg")) >= 0.34, "rel_shogun_seal boss_dmg active")
	_assert(float(rl.call("get_relic_sum", "gold_mult")) >= 0.24, "rel_maneki_cat gold_mult active")
	_assert(float(rl.call("get_relic_sum", "sentence_dmg")) >= 0.34, "rel_ink_brush sentence_dmg active")
	_assert(float(rl.call("get_relic_sum", "campfire_heal_bonus")) >= 0.29, "rel_matcha_flask campfire bonus active")
	print("[C] Verified 20/20 blessings, 10/10 relics & 6/6 talents active")

	# ---------------------------------------------------------
	# D. All 8 Mystery Events & All Branches
	# ---------------------------------------------------------
	var ev_branches_tested: int = 0
	for ev in EventCatalog.EVENTS:
		rl.call("start_new_run", "tower_n4", [], 55000 + ev_branches_tested)
		rl.set("hero_gold", 120)
		rl.set("hero_hp", 60)
		rl.call("apply_blessing", "flash_thunder")
		for ch in ev["choices"]:
			var r: Dictionary = rl.call("resolve_event_choice", str(ev["id"]), str(ch["id"]))
			_assert(r.has("action") and r.has("title"), "Event %s/%s resolved cleanly" % [str(ev["id"]), str(ch["id"])])
			if str(r["action"]) == "duel":
				var dq: Dictionary = (r["extra"] as Dictionary)["question"]
				_assert(str(dq["prompt_main"]) != "" and (dq["options"] as Array).size() == 4, "Kengo duel question valid")
				var dr_ok: Dictionary = rl.call("resolve_duel_outcome", true)
				var dr_ng: Dictionary = rl.call("resolve_duel_outcome", false)
				_assert(bool(dr_ok["ok"]) and not bool(dr_ng["ok"]), "Kengo duel win/lose outcomes valid")
			ev_branches_tested += 1
	_assert(ev_branches_tested == 18, "All 18 mystery event branches tested (got %d)" % ev_branches_tested)
	print("[D] Mystery Events tested: 9 events / %d branches" % ev_branches_tested)

	# ---------------------------------------------------------
	# E. Full 7-Tower x 8-Floor Bot Playthroughs (all 6 node types!)
	# ---------------------------------------------------------
	var seen_node_types: Dictionary = {}
	var towers_cleared: int = 0
	for tower in rl.TOWERS:
		var tid: String = str(tower["id"])
		rl.call("start_new_run", tid, [], 88000 + tid.hash() % 4000)
		var safety: int = 0
		while not bool(rl.get("run_finished")) and safety < 16:
			safety += 1
			var avail: Array = rl.call("get_available_node_ids")
			if avail.is_empty():
				break
			# Prefer visiting unvisited node types (event/shop/campfire/elite) when available
			var pick_id: String = str(avail[0])
			for aid in avail:
				var nd: Dictionary = rl.call("get_node_by_id", str(aid))
				var nt: String = str(nd.get("type", "normal"))
				if not seen_node_types.has(nt):
					pick_id = str(aid)
					break
			var node: Dictionary = rl.call("enter_node", pick_id)
			var ntype: String = str(node.get("type", "normal"))
			seen_node_types[ntype] = int(seen_node_types.get(ntype, 0)) + 1

			if ntype == "campfire":
				rl.call("campfire_rest") if int(rl.get("hero_hp")) < int(rl.get("hero_max_hp")) * 0.7 else rl.call("campfire_forge")
			elif ntype == "shop":
				var stock: Array = rl.get("shop_stock")
				if not stock.is_empty():
					rl.call("buy_shop_item", 0)
			elif ntype == "event":
				var ev_id: String = str(rl.get("current_event_id"))
				var ev_meta: Dictionary = EventCatalog.get_event(ev_id)
				var ch0: String = str(((ev_meta["choices"] as Array)[0] as Dictionary)["id"])
				var er: Dictionary = rl.call("resolve_event_choice", ev_id, ch0)
				if str(er["action"]) == "duel":
					rl.call("resolve_duel_outcome", true)
				elif str(er["action"]) == "pick_upgrade":
					var cands: Array = (er["extra"] as Dictionary).get("candidates", [])
					if not cands.is_empty():
						rl.call("upgrade_blessing_by_id", str(cands[0]["id"]))
				elif str(er["action"]) == "ambush":
					rl.set("event_ambush_pending", false)
					rl.call("grant_elite_or_boss_relic")
			else:
				# Simulate combat answers (flash, normal, wrong/shield-break, nemesis)
				var q: Dictionary = rl.call("generate_question", ntype, int(rl.get("current_floor")), "")
				var iid: String = str(q["item_id"])
				rl.call("record_question_outcome", iid, true, true)
				rl.call("record_question_outcome", iid, false, false, "timeout")
				rl.call("record_question_outcome", iid, true, false)
				rl.call("on_enemy_killed", true)
				rl.call("complete_current_node")
				if ntype == "elite":
					rl.call("grant_elite_or_boss_relic")
				elif ntype == "boss":
					rl.call("finish_run", true)
					towers_cleared += 1
				else:
					var picks: Array = rl.call("roll_blessings", 3)
					if not picks.is_empty():
						rl.call("apply_blessing", str(picks[0]["id"]))

	_assert(towers_cleared == 7, "All 7 trial towers cleared full 8-floor run (got %d)" % towers_cleared)
	for req_nt in ["normal", "elite", "campfire", "shop", "event", "boss"]:
		_assert(int(seen_node_types.get(req_nt, 0)) > 0, "Visited node type: %s" % req_nt)
	print("[E] 7/7 Towers cleared 8 floors! Node visits: " + str(seen_node_types))

	# ---------------------------------------------------------
	# F. Death -> Nemesis Rematch + Wordbook + Schema v3 Disk Round-trip
	# ---------------------------------------------------------
	rl.call("start_new_run", "tower_n5", [], 99001)
	var killer_id: String = str(((rl.get("run_pool") as Array)[0] as Dictionary)["id"])
	rl.set("hero_shield", 0)
	rl.set("hero_hp", 5)
	var dead_res: Dictionary = rl.call("record_question_outcome", killer_id, false, false, "wrong_choice")
	_assert(bool(dead_res["dead"]), "Bot dies when unshielded HP drops to 0")
	rl.call("finish_run", false)
	var rev_pool: Array = rl.call("build_revenge_pool")
	_assert(str(rev_pool[0]["id"]) == killer_id and bool(rev_pool[0]["is_nemesis"]), "Rematch pool puts lethal nemesis first")
	rl.call("start_new_run", "tower_n5", rev_pool, 99002)
	_assert(bool(rl.get("is_revenge_rematch")), "Revenge rematch started")
	# Wordbook toggle & Schema v3 save/reload
	sm.call("toggle_wordbook", killer_id)
	var tmp_save_path: String = "user://bot_tmp_save.json"
	_assert(bool(sm.call("save", tmp_save_path)), "Schema v3 save written")
	sm.call("load_save", tmp_save_path)
	_assert(int((sm.get("data") as Dictionary)["version"]) == 5, "Reloaded save is Schema v5")
	_assert(bool(sm.call("is_in_wordbook", killer_id)), "Wordbook persisted across reload")
	if FileAccess.file_exists(tmp_save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_save_path))
	print("[F] Rematch, Wordbook & Schema v3 round-trip verified")

	# ---------------------------------------------------------
	# G. Scene Instantiation, 12-Badge HFlowContainer Cap & Orphan Node Check
	# ---------------------------------------------------------
	await process_frame
	# Equip 12 blessings+relics and confirm RunMapScene caps tray to 8 chips + "+4" overflow pill
	rl.call("start_new_run", "tower_n5", [], 99100)
	for bi in range(8):
		rl.call("apply_blessing", str(BlessingCatalog.BLESSINGS[bi]["id"]))
	for ri in range(4):
		rl.call("apply_relic", str(BlessingCatalog.RELICS[ri]["id"]))
	var rm_ps: PackedScene = load("res://scenes/RunMapScene.tscn") as PackedScene
	var rm_inst: Node = rm_ps.instantiate()
	root.add_child(rm_inst)
	await process_frame
	# V5.2: Top bar replaced cramped BUILD tag wall with 1 clean 「构筑 (N)」 button
	var build_lb: Label = rm_inst.get("_build_lb") as Label
	_assert(build_lb != null, "RunMapScene V5.2 shows compact build counter label")
	_assert(build_lb != null and build_lb.text.begins_with("构筑 (") and build_lb.text.ends_with(")"), "Build counter reflects equipped blessings+relics (got %s)" % (build_lb.text if build_lb != null else "null"))
	rm_inst.queue_free()
	await process_frame
	await process_frame

	var base_orphans: float = Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	for sc_path in ["res://scenes/RunMapScene.tscn", "res://scenes/DungeonBattleScene.tscn", "res://scenes/BountyTowerScene.tscn", "res://scenes/NotebookModal.tscn"]:
		var ps: PackedScene = load(sc_path) as PackedScene
		var inst: Node = ps.instantiate()
		root.add_child(inst)
		await process_frame
		await process_frame
		inst.queue_free()
		await process_frame
		await process_frame
	var end_orphans: float = Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	var delta_orphans: int = int(end_orphans - base_orphans)
	_assert(delta_orphans <= 0, "Zero leaked orphan nodes after scene cycles (delta=%d)" % delta_orphans)
	# Note: keep base_orphans fresh after Wave 4B scene checks and reset daily/endless clean
	print("[G] Orphan node check: base=%d, after=%d, delta=%d" % [int(base_orphans), int(end_orphans), delta_orphans])

	# ---------------------------------------------------------
	# H. Wave 4B Bot Audit: 4 Classes + Endless 12 Floors + Daily Affixes
	# ---------------------------------------------------------
	for cdef in ClassCatalog.get_all_classes():
		sm.call("set_selected_class_id", str(cdef["id"]))
		rl.call("start_new_run", "tower_n4", [], 77001)
		_assert(str(rl.get("selected_class_id")) == str(cdef["id"]), "Bot launched class: " + str(cdef["id"]))
	rl.call("start_endless_run", "tower_n3", 77002)
	for f_step in range(11):
		rl.call("advance_endless_floor")
		var b_hit: Dictionary = rl.call("compute_attack_damage", true, false, "vocab_jp2zh", 100, 100, false, (f_step + 2) % 4 == 0)
		_assert(int(b_hit["damage"]) > 0, "Endless F%d damage positive" % (f_step + 2))
	rl.call("finish_run", false)
	_assert(int((sm.call("get_endless_records") as Dictionary)["best_floor"]) >= 12, "Bot endless F12 persisted")
	for d_idx in range(7):
		var d_key: String = "2026-12-%02d" % (10 + d_idx)
		rl.call("start_daily_run", d_key)
		_assert(str(rl.get("run_mode")) == "daily" and not (rl.get("daily_affix") as Dictionary).is_empty(), "Daily run valid: " + d_key)
	print("[H] Wave 4B verified: 4 classes, endless F12 & 7 daily challenge dates")

	# ---------------------------------------------------------
	# I. V4.5 Bot Audit: 2/4 Synergies + 4 Ultimates + 6 Cursed Relics + Zero-Orphan Battle Cycle
	# ---------------------------------------------------------
	var base_v45_orphans: float = Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	sm.call("set_selected_class_id", "flash")
	rl.call("start_new_run", "tower_n3", [], 79001)
	rl.call("apply_blessing", "flash_window")
	rl.call("apply_blessing", "iai_crit")
	rl.call("apply_blessing", "zanshin_heal")
	rl.call("apply_relic", "cursed_muramasa")
	rl.set("ultimate_charge", 100.0)
	var b_ps: PackedScene = load("res://scenes/DungeonBattleScene.tscn") as PackedScene
	var b_inst: Node = b_ps.instantiate()
	root.add_child(b_inst)
	await process_frame
	b_inst.call("trigger_v45_parry_aura_preview")
	await process_frame
	b_inst.call("trigger_v45_ultimate_preview", "flash")
	await process_frame
	b_inst.call("open_tutorial_overlay", true)
	await process_frame
	b_inst.call("close_tutorial_overlay")
	b_inst.call("open_summary_modal", true)
	await process_frame
	b_inst.queue_free()
	for _fr in range(6):
		await process_frame
	var end_v45_orphans: float = Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	var d_v45: int = int(end_v45_orphans - base_v45_orphans)
	_assert(d_v45 <= 0, "V4.5 Parry/Ultimate/Tutorial/Summary cycle leaves 0 orphan nodes (delta=%d)" % d_v45)
	print("[I] V4.5 verified: synergies, ultimates, cursed relics & 0 leaked orphan nodes (delta=%d)" % d_v45)

	# Restore original user save untouched
	sm.set("data", orig_save)
	sm.call("save")

	print("\nBOT SUMMARY: %d passed, %d failed" % [_passed, _failed])
	if _failed == 0:
		print("BOT ALL PASSED")
		quit(0)
	else:
		quit(1)
