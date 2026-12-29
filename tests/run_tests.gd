extends SceneTree

## Comprehensive V3 Roguelike Headless Verification Suite for 千言塔 (SEN // TOWER).
## Run: godot --headless --path . --script res://tests/run_tests.gd

var _passed: int = 0
var _failed: int = 0


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL: " + msg)
		print("[FAIL] " + msg)


func _initialize() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	var dm: Node = root.get_node("DataManager")
	var sm: Node = root.get_node("SaveManager")
	var rl: Node = root.get_node("RoguelikeRun")
	dm.call("load_all")

	# Backup live save data so tests never corrupt user progress
	var orig_save_data: Dictionary = (sm.get("data") as Dictionary).duplicate(true)

	# 1. Existing Art, Icons & VFX Asset Integrity (100% reused, zero new bblabu images)
	for n in [
		"hero_sword", "enemy_kana_fox", "enemy_lantern_wisp", "enemy_verb_samurai",
		"enemy_tengu_blade", "enemy_syntax_spirit", "enemy_fan_maiden",
		"boss_kendo_master", "boss_ink_dragon", "boss_shogun", "title_logo",
	]:
		var p: String = ProjectSettings.globalize_path("res://assets/art/%s.png" % n)
		_assert(FileAccess.file_exists(p), "Cutout art exists: " + n)
	for n in [
		"hero_avatar", "bg_kana_valley", "bg_sakura_road", "bg_academy_tower",
		"bg_tokyo_dusk", "bg_ink_library", "bg_kyoto_sanctum", "bg_endless_tower", "title_key_art",
	]:
		var p: String = ProjectSettings.globalize_path("res://assets/art/%s.png" % n)
		_assert(FileAccess.file_exists(p), "BG/Portrait art exists: " + n)
	for ic in [
		"nav_campaign", "nav_gear", "nav_tower", "nav_codex",
		"gear_wood_blade", "gear_sakura_katana", "gear_imperial_odachi",
		"gear_linen_haori", "gear_indigo_armor", "gear_shogun_mantle",
		"gear_fox_bell", "gear_jade_magatama",
		"icon_shield_crystal", "icon_treasure_chest", "icon_sword_slash",
	]:
		var p: String = ProjectSettings.globalize_path("res://assets/icons/%s.png" % ic)
		_assert(FileAccess.file_exists(p), "Icon exists: " + ic)
	for vx in ["vfx_slash_sheet", "vfx_break_sheet", "vfx_fever_sheet"]:
		var p: String = ProjectSettings.globalize_path("res://assets/vfx/%s.png" % vx)
		_assert(FileAccess.file_exists(p), "VFX sheet exists: " + vx)

	# 2. Offline DB Integrity
	var vocab_n: int = int(dm.call("get_vocab_count"))
	var gram_n: int = int(dm.call("get_grammar_count"))
	_assert(vocab_n >= 7500, "Vocab >= 7500 (got %d)" % vocab_n)
	_assert(gram_n >= 500, "Grammar >= 500 (got %d)" % gram_n)

	# 3. BlessingCatalog: 20 blessings (4 archetypes x 5), 10 relics, 6 meta talents
	_assert(BlessingCatalog.BLESSINGS.size() == 20, "20 blessings defined (got %d)" % BlessingCatalog.BLESSINGS.size())
	_assert(BlessingCatalog.RELICS.size() == 10, "10 relics defined (got %d)" % BlessingCatalog.RELICS.size())
	_assert(BlessingCatalog.TALENTS.size() == 6, "6 permanent talents defined (got %d)" % BlessingCatalog.TALENTS.size())

	var arch_counts: Dictionary = {}
	var missing_icons: int = 0
	for b in BlessingCatalog.BLESSINGS:
		var a: String = str(b["archetype"])
		arch_counts[a] = int(arch_counts.get(a, 0)) + 1
		if not FileAccess.file_exists(ProjectSettings.globalize_path(str(b["icon_path"]))):
			missing_icons += 1
	for r in BlessingCatalog.RELICS:
		if not FileAccess.file_exists(ProjectSettings.globalize_path(str(r["icon_path"]))):
			missing_icons += 1
	for t in BlessingCatalog.TALENTS:
		if not FileAccess.file_exists(ProjectSettings.globalize_path(str(t["icon_path"]))):
			missing_icons += 1
	_assert(arch_counts.size() == 4, "4 blessing archetypes exist")
	for ak in ["flash", "frost", "revenge", "sakura"]:
		_assert(int(arch_counts.get(ak, 0)) == 5, "Archetype %s has 5 blessings" % ak)
	_assert(missing_icons == 0, "All blessing/relic/talent icons exist on disk (missing=%d)" % missing_icons)

	var draft: Array[Dictionary] = BlessingCatalog.roll_blessing_choices({}, 3)
	_assert(draft.size() == 3, "Blessing draft returns 3 choices")
	var draft_ids: Dictionary = {}
	for d in draft:
		draft_ids[str(d["id"])] = true
	_assert(draft_ids.size() == 3, "Blessing draft returns 3 unique cards")

	# 4. SaveManager Schema v2 -> v3 backward-compatible migration
	var legacy_v2: Dictionary = {
		"version": 2,
		"coins": 512,
		"xp": 300,
		"hero_lv": 3,
		"unlocked_chapter": 2,
		"cleared_stages": {"st-0-1": 3},
	}
	var migrated: Dictionary = sm.call("migrate_save_dict", legacy_v2)
	_assert(migrated.get("listening_questions") == true, "Legacy saves enable listening by default")
	_assert(int(migrated["version"]) == 5, "Migrated schema version == 5 (backward-compat from v2/v3/v4)")
	_assert(int(migrated["coins"]) == 512, "Migrated preserves v2 coins")
	_assert(int(migrated["unlocked_chapter"]) == 2, "Migrated preserves v2 unlocked_chapter")
	_assert((migrated["talents"] as Dictionary).size() == 6, "Migrated initializes 6 talents")
	_assert(migrated.has("wordbook_ids") and migrated.has("nemesis_history") and migrated.has("shards"), "Migrated adds v3 fields")
	_assert(migrated.has("selected_class_id") and migrated.has("endless_best_floor") and migrated.has("daily_cleared_dates"), "Migrated adds v4 fields")

	# Test permanent talent upgrades & wordbook toggle
	sm.set("data", sm.call("default_save"))
	_assert(int(sm.call("get_shards")) == 0, "V11.1 default save starts with 0 shards")
	sm.call("add_shards", 120)
	var start_shards: int = int(sm.call("get_shards"))
	_assert(start_shards == 120, "Granted shards applied before talent test")
	var up_res: Dictionary = sm.call("upgrade_talent", "vitality")
	_assert(bool(up_res["ok"]) and int(sm.call("get_talent_lv", "vitality")) == 1, "Vitality talent upgrades to Lv.1")
	_assert(int(sm.call("get_shards")) < start_shards, "Upgrading talent consumes shards")
	var tb: Dictionary = sm.call("get_talent_bonuses")
	_assert(int(tb["max_hp"]) == 8, "Vitality Lv.1 grants +8 max HP")
	var added_wb: bool = bool(sm.call("toggle_wordbook", "v-n5-0005"))
	_assert(added_wb and bool(sm.call("is_in_wordbook", "v-n5-0005")), "Wordbook favorite toggles ON")
	var rem_wb: bool = bool(sm.call("toggle_wordbook", "v-n5-0005"))
	_assert(not rem_wb and not bool(sm.call("is_in_wordbook", "v-n5-0005")), "Wordbook favorite toggles OFF")

	# 5. RoguelikeRun: All 7 towers lock 12 unique learning items (V5.1 P0-7)
	_assert(rl.TOWERS.size() == 7, "7 trial towers defined")
	for tower in rl.TOWERS:
		var tid: String = str(tower["id"])
		rl.call("start_new_run", tid, [], 42001)
		var pool: Array = rl.get("run_pool")
		_assert(pool.size() == 12, "Tower %s locks 12 items (got %d)" % [tid, pool.size()])
		var uniq_ids: Dictionary = {}
		var empty_items: int = 0
		for e in pool:
			uniq_ids[str(e["id"])] = true
			if str(e["surface"]).strip_edges() == "" or str(e["meaning"]).strip_edges() == "":
				empty_items += 1
		_assert(uniq_ids.size() == 12, "Tower %s pool items are all unique" % tid)
		_assert(empty_items == 0, "Tower %s pool has zero empty surfaces/meanings" % tid)

	# 6. Branching 8-Floor Map Connectivity across 40 seeds (zero dead ends, zero orphans)
	var map_bad: int = 0
	for s in range(40):
		var floors: Array = rl.call("generate_branch_map", 1000 + s * 37)
		if floors.size() != 8:
			map_bad += 1
			continue
		if (floors[0] as Array).size() != 1 or (floors[7] as Array).size() != 1:
			map_bad += 1
			continue
		for f in range(7):
			var cur_r: Array = floors[f]
			var nxt_r: Array = floors[f + 1]
			var in_deg: Dictionary = {}
			for cn in cur_r:
				var nxts: Array = cn["next"]
				if nxts.is_empty():
					map_bad += 1
				for nid in nxts:
					in_deg[str(nid)] = int(in_deg.get(str(nid), 0)) + 1
			for nn in nxt_r:
				if int(in_deg.get(str(nn["id"]), 0)) == 0:
					map_bad += 1
	_assert(map_bad == 0, "40/40 generated 8-floor branch maps fully connected (bad=%d)" % map_bad)

	# 7. All 4 Fast Question Types: zero empty values, strictly 4 unique options, valid answer_idx
	for tid in ["tower_kana", "tower_n5", "tower_n3", "tower_n1"]:
		rl.call("start_new_run", tid, [], 7777)
		for qt in ["vocab_jp2zh", "vocab_zh2jp", "context_cloze", "chunk_builder"]:
			for _k in range(4):
				var q: Dictionary = rl.call("generate_question", "normal", 2, qt)
				_assert(str(q["prompt_main"]).strip_edges() != "", "%s/%s non-empty prompt" % [tid, qt])
				if qt == "chunk_builder":
					var chs: Array = q["chunks"]
					var ans: Array = q["chunk_answer"]
					_assert(chs.size() >= 3 and chs.size() == ans.size(), "%s chunk_builder valid chunks" % tid)
				else:
					var opts: Array = q["options"]
					var a_idx: int = int(q["answer_idx"])
					var uniq_o: Dictionary = {}
					var has_empty: bool = false
					for o in opts:
						var os: String = str(o).strip_edges()
						if os == "":
							has_empty = true
						uniq_o[os] = true
					_assert(opts.size() == 4 and uniq_o.size() == 4 and not has_empty, "%s/%s has 4 unique non-empty options" % [tid, qt])
					_assert(a_idx >= 0 and a_idx < 4, "%s/%s valid answer_idx=%d" % [tid, qt, a_idx])

	# 8. Nemesis flagging, weighted rematch pool, blessings/relics/ATB damage formulas
	rl.call("start_new_run", "tower_n5", [], 9001)
	var first_item: Dictionary = (rl.get("run_pool") as Array)[0]
	var fid: String = str(first_item["id"])
	rl.call("apply_blessing", "flash_window")
	_assert(absf(float(rl.call("get_flash_window_sec", "vocab_jp2zh")) - 2.35) < 0.02, "flash_window expands absolute parry window +0.55s (1.80 -> 2.35s)")
	rl.call("apply_blessing", "frost_hourglass")
	_assert(float(rl.call("get_answer_time_limit", "vocab_jp2zh", false)) >= 5.45, "frost_hourglass adds +0.75s timer")
	rl.call("apply_blessing", "nemesis_hunter")
	rl.call("apply_blessing", "wrath_charge")
	rl.set("hero_shield", 0)
	var out_wrong: Dictionary = rl.call("record_question_outcome", fid, false, false, "timeout")
	_assert(int(out_wrong["took_dmg"]) > 0, "Wrong/timeout deals enemy strike damage when unshielded")
	var nems: Array = rl.call("get_nemesis_entries")
	_assert(nems.size() == 1 and str(nems[0]["id"]) == fid, "Wrong item flagged as nemesis")
	var dmg_nem: Dictionary = rl.call("compute_attack_damage", true, true, "vocab_jp2zh", 100, 100, false, false)
	var dmg_norm: Dictionary = rl.call("compute_attack_damage", false, false, "vocab_jp2zh", 100, 100, false, false)
	_assert(int(dmg_nem["damage"]) > int(dmg_norm["damage"]) * 2, "Flash + Nemesis Hunter + Wrath strongly boosts damage")

	# Rematch pool carries nemesis words (12-word pool in V5.1)
	var rematch_p: Array = rl.call("build_revenge_pool")
	_assert(rematch_p.size() == 12 and bool(rematch_p[0]["is_nemesis"]), "Rematch pool carries nemesis words to top")
	rl.call("start_new_run", "tower_n5", rematch_p, 9002)
	_assert(bool(rl.get("is_revenge_rematch")), "is_revenge_rematch flag set")
	_assert(str((rl.get("run_pool") as Array)[0]["id"]) == fid, "Rematch run keeps target nemesis word")

	# Shop & Campfire mechanics
	rl.call("campfire_forge")
	_assert(float(rl.get("atk_bonus_pct")) >= 0.14, "Campfire forge boosts atk_bonus_pct")
	rl.set("hero_gold", 300)
	var stock: Array = rl.call("generate_shop_items")
	rl.set("shop_stock", stock)
	_assert(stock.size() >= 4, "Shop generates >= 4 purchasable items")
	var buy_r: Dictionary = rl.call("buy_shop_item", 0)
	_assert(bool(buy_r["ok"]) and int(rl.get("hero_gold")) < 300, "Buying shop item deducts gold")

	# Finish run awards shards
	var fin: Dictionary = rl.call("finish_run", false)
	_assert(int(fin["shards"]) >= 12 and bool(rl.get("run_finished")), "Finishing run awards meta shards")

	# 9. Morphology, meaning spoiler/POS strip, competitor-name ban & FSRS regression checks
	var cleaned_m: String = str(rl.call("_clean_meaning", {"meaning_zh": "（した）② 【名】 舌头"}))
	_assert(cleaned_m == "舌头", "Clean meaning strips reading & POS tag (got: %s)" % cleaned_m)
	var cleaned_m2: String = str(rl.call("_clean_meaning", {"meaning_zh": "（ぜんしん0）名词 通体，全身"}))
	_assert(cleaned_m2 == "通体，全身", "Clean meaning strips ascii pitch & POS word (got: %s)" % cleaned_m2)
	var cleaned_m3: String = str(rl.call("_clean_meaning", {"meaning_zh": "【名·他动3】 管理；保管"}))
	_assert(cleaned_m3 == "管理；保管", "Clean meaning strips compound POS tag (got: %s)" % cleaned_m3)
	var cleaned_m4: String = str(rl.call("_clean_meaning", {"meaning_zh": "⓪【名·ナ形】讨厌，厌恶；有⋯⋯之嫌"}))
	_assert(cleaned_m4 == "讨厌，厌恶；有⋯⋯之嫌", "Clean meaning strips leading circle digit & POS (got: %s)" % cleaned_m4)
	var cleaned_m5: String = str(rl.call("_clean_meaning", {"meaning_zh": "动2 缴纳，交纳；结束，完毕"}))
	_assert(cleaned_m5 == "缴纳，交纳；结束，完毕", "Clean meaning strips short POS tag 动2 (got: %s)" % cleaned_m5)
	var cleaned_m6: String = str(rl.call("_clean_meaning", {"meaning_zh": "牛奶（ミルク）"}))
	_assert(cleaned_m6 == "牛奶", "Clean meaning strips katakana paren note (got: %s)" % cleaned_m6)
	var cleaned_m7: String = str(rl.call("_clean_meaning", {"meaning_zh": "月份（month的复数）"}))
	_assert(cleaned_m7 == "月份", "Clean meaning strips english paren note (got: %s)" % cleaned_m7)
	# Wave 1 regressions: drills DB, EventCatalog, iai_crit, calm_barrier, campfire full HP
	_assert((dm.get("roguelike_cloze") as Array).size() >= 140, "roguelike_drills.json cloze >= 140")
	_assert((dm.get("roguelike_chunks") as Array).size() >= 100, "roguelike_drills.json chunks >= 100")
	_assert(EventCatalog.EVENTS.size() == 9, "EventCatalog defines 9 mystery events (incl. cursed altar)")
	var ev_missing_icons: int = 0
	for ev in EventCatalog.EVENTS:
		if not FileAccess.file_exists(ProjectSettings.globalize_path(str(ev["icon_path"]))):
			ev_missing_icons += 1
	_assert(ev_missing_icons == 0, "All 9 mystery event icons exist on disk")
	rl.call("start_new_run", "tower_n5", [], 18888)
	rl.set("hero_hp", rl.get("hero_max_hp"))
	_assert(int(rl.call("campfire_rest")) == 0, "campfire_rest returns 0 actual heal at full HP")
	rl.call("apply_blessing", "calm_barrier")
	rl.set("hero_shield", 0)
	rl.call("complete_current_node")
	rl.call("enter_node", str((rl.call("get_available_node_ids") as Array)[0]))
	_assert(int(rl.get("hero_shield")) >= 1, "calm_barrier carry shield persists into next battle")
	var q_sample: Dictionary = rl.call("generate_question", "normal", 1, "vocab_jp2zh")
	var badge_s: String = str(q_sample.get("badge", ""))
	_assert(not badge_s.contains("百词斩") and not badge_s.contains("多邻国") and not badge_s.contains("MOJi"), "Question badge contains zero competitor names (got: %s)" % badge_s)
	for ak in BlessingCatalog.ARCHETYPE_META.keys():
		var sh_txt: String = str((BlessingCatalog.ARCHETYPE_META[ak] as Dictionary)["short"])
		_assert(not sh_txt.contains("⚡") and not sh_txt.contains("❄") and not sh_txt.contains("🔥") and not sh_txt.contains("🌸"), "Archetype pill %s uses crisp geometric symbol" % ak)
	var m_iku: Dictionary = Morphology.conjugate_parts({"surface": "行く", "reading": "いく", "group": "godan_iku"}, "te")
	_assert(str(m_iku["surface"]) == "行って", "Morph 行く -> 行って")
	var card: Dictionary = FSRS.create_card("m1", "pitch", "假名入门", "雨", 1000)
	var c2: Dictionary = FSRS.review_card(card, 3, 2000, true)
	var c3: Dictionary = FSRS.review_card(c2, 3, 3000, true)
	_assert(int(c3["mastery_tier"]) == 3, "FSRS consecutive blind passes unlock Lv.3 Mastery")

	# 10. All V3 Scenes load cleanly
	for sc_path in [
		"res://scenes/TitleScene.tscn",
		"res://scenes/CampaignMapScene.tscn",
		"res://scenes/RunMapScene.tscn",
		"res://scenes/DungeonBattleScene.tscn",
		"res://scenes/HeroGearScene.tscn",
		"res://scenes/BountyTowerScene.tscn",
		"res://scenes/NotebookModal.tscn",
	]:
		var ps: PackedScene = load(sc_path) as PackedScene
		_assert(ps != null, "V3 Scene loads cleanly: " + sc_path)

	# 11. Wave 2: Offline JP Neural Voice Pack + Audio Blind Mode + 12 V3.5 Art Assets
	var vp: Node = root.get_node("VoicePlayer")
	vp.call("load_manifest")
	var clip_cnt: int = int(vp.call("get_clip_count"))
	_assert(clip_cnt >= 600, "Offline JP MP3 voice pack >= 600 clips (got %d)" % clip_cnt)
	var manifest_d: Dictionary = vp.get("manifest")
	var missing_mp3: int = 0
	var total_mp3_bytes: int = 0
	var seen_mp3: Dictionary = {}
	var sample_checked: int = 0
	for k in manifest_d.keys():
		var rp: String = str(manifest_d[k])
		var gp: String = ProjectSettings.globalize_path(rp)
		if not FileAccess.file_exists(gp):
			missing_mp3 += 1
			continue
		if not seen_mp3.has(rp):
			seen_mp3[rp] = true
			var fa := FileAccess.open(gp, FileAccess.READ)
			if fa != null:
				total_mp3_bytes += fa.get_length()
				fa.close()
			if sample_checked < 10:
				var strm = vp.call("load_mp3_stream", rp)
				_assert(strm != null and strm.get_length() > 0.0, "MP3 stream decodes cleanly: " + rp)
				sample_checked += 1
	_assert(missing_mp3 == 0, "All manifest MP3 files exist on disk (missing=%d)" % missing_mp3)
	var mp3_mb: float = float(total_mp3_bytes) / (1024.0 * 1024.0)
	_assert(mp3_mb <= 30.0, "Total MP3 pack <= 30 MB (got %.2f MB)" % mp3_mb)

	# Verify 12 V3.5 art assets & real transparency on cutouts
	var v35_cutouts: Array[String] = [
		"archetype_flash", "archetype_frost", "archetype_revenge", "archetype_sakura",
		"enemy_raijin", "enemy_yukionna", "enemy_ink_dragon",
		"icon_shard", "icon_relic_box",
	]
	for nm in v35_cutouts:
		var gp: String = ProjectSettings.globalize_path("res://assets/v35/%s.png" % nm)
		_assert(FileAccess.file_exists(gp), "V3.5 cutout exists: " + nm)
		if FileAccess.file_exists(gp):
			var img := Image.load_from_file(gp)
			_assert(img != null and not img.is_empty(), "V3.5 cutout loads: " + nm)
			if img != null and not img.is_empty():
				var corner_a: float = img.get_pixel(0, 0).a
				_assert(corner_a < 0.05, "V3.5 cutout corner is transparent: %s (a=%.2f)" % [nm, corner_a])
	for bn in ["banner_campfire", "banner_shop", "banner_event"]:
		var gp: String = ProjectSettings.globalize_path("res://assets/v35/%s.png" % bn)
		_assert(FileAccess.file_exists(gp), "V3.5 banner exists: " + bn)
		if FileAccess.file_exists(gp):
			var img := Image.load_from_file(gp)
			_assert(img != null and img.get_width() > img.get_height() * 2, "V3.5 banner wide ratio: " + bn)

	# Verify new elite enemy templates & audio_blind question generation
	for ek in ["raijin", "yukionna", "ink_drake"]:
		_assert(GameConfig.ENEMY_TEMPLATES.has(ek), "New elite template registered: " + ek)
	rl.call("start_new_run", "tower_n5", [], 52026)
	_assert(sm.call("listening_questions_enabled"), "Listening enabled by default")
	sm.call("toggle_listening_questions")
	var quiet_save: Dictionary = sm.call("migrate_save_dict", sm.data.duplicate(true))
	_assert(quiet_save.get("listening_questions") == false, "Listening preference survives migration")
	var quiet_q: Dictionary = rl.call("generate_question", "boss", 4, "audio_blind")
	_assert(quiet_q.type == "vocab_jp2zh" and quiet_q.options.size() == 4, "Forced listening becomes a playable text question")
	var quiet_ok := true
	for i in range(60):
		var random_q: Dictionary = rl.call("generate_question", "boss" if i % 2 else "normal", i % 5)
		if random_q.type == "audio_blind":
			quiet_ok = false
	_assert(quiet_ok, "No random listening questions when disabled")
	sm.call("toggle_listening_questions")
	var aq: Dictionary = rl.call("generate_question", "normal", 1, "audio_blind")
	_assert(str(aq["type"]) == "audio_blind", "audio_blind generated on voiced N5 pool")
	_assert(bool(vp.call("has_clip", str(aq["audio_key"]))), "audio_blind audio_key has real offline MP3")
	_assert(str(aq["reveal_surface"]) != "", "audio_blind carries reveal_surface for post-answer reveal")

	# 12. Wave 3 polish assertions: relic rename, safe area helper, HFlowContainer overflow cap
	var mcat_rel: Dictionary = BlessingCatalog.get_relic("rel_maneki_cat")
	_assert(str(mcat_rel.get("name", "")) == "招财百宝箱", "rel_maneki_cat renamed to 招财百宝箱")
	_assert(str(mcat_rel.get("icon_path", "")) == "res://assets/v35/icon_relic_box.png", "rel_maneki_cat icon matches treasure box")
	var ms_script: GDScript = load("res://scripts/ui/MobileShell.gd") as GDScript
	var insets: Dictionary = ms_script.call("get_safe_insets") if ms_script != null else {}
	_assert(insets.has("top") and insets.has("bottom") and float(insets["top"]) == 0.0 and float(insets["bottom"]) == 0.0, "Safe area returns 0 on headless/PC")
	vp.call("set_preview_playing", true)
	_assert(bool(vp.call("is_playing")), "VoicePlayer.is_playing() reflects active speech preview")
	vp.call("set_preview_playing", false)
	_assert(not bool(vp.call("is_playing")), "VoicePlayer.is_playing() resets cleanly")

	# 13. Wave 4A Assertions: 4 Seamless OGG BGM + Ducking + Dual Voice >=2000 + 296 Drills + 16 V4 Art + 4 Avatars
	var mp: Node = root.get_node("MusicPlayer")
	var bgm_total_bytes: int = 0
	for tid_b in ["title_map", "battle_normal", "battle_boss", "campfire_shop"]:
		_assert(bool(mp.call("has_track", tid_b)), "BGM track exists: " + tid_b)
		var brp: String = str(mp.TRACKS[tid_b])
		var bgp: String = ProjectSettings.globalize_path(brp)
		if FileAccess.file_exists(bgp):
			var bfa := FileAccess.open(bgp, FileAccess.READ)
			if bfa != null:
				bgm_total_bytes += bfa.get_length()
				bfa.close()
		var ogg_s = mp.call("load_ogg_stream", brp)
		_assert(ogg_s != null and ogg_s is AudioStreamOggVorbis and ogg_s.get_length() > 25.0, "BGM decodes cleanly (>25s): " + tid_b)
		if ogg_s != null:
			_assert(bool(ogg_s.loop), "BGM stream loops seamlessly: " + tid_b)
	var bgm_mb: float = float(bgm_total_bytes) / (1024.0 * 1024.0)
	_assert(bgm_mb <= 4.5, "4 OGG BGM total <= 4.5 MB (got %.2f MB)" % bgm_mb)

	# MusicPlayer state, tension & VoicePlayer ducking verification
	mp.call("set_bgm_enabled", true)
	_assert(bool(mp.call("play_track", "battle_boss")), "MusicPlayer switches to battle_boss")
	_assert(str(mp.call("get_current_track")) == "battle_boss", "Current track == battle_boss")
	mp.call("set_tension", true)
	_assert(absf(float(mp.call("get_pitch_scale")) - 1.04) < 0.005, "Tension boosts pitch_scale to 1.04")
	mp.call("set_tension", false)
	_assert(absf(float(mp.call("get_pitch_scale")) - 1.0) < 0.005, "Normal restores pitch_scale to 1.0")
	mp.call("unduck_for_voice")
	_assert(not bool(mp.call("is_ducked")), "BGM starts unducked")
	var sample_key: String = str(manifest_d.keys()[0]) if not manifest_d.is_empty() else ""
	if sample_key != "":
		vp.call("play_jp", sample_key, "", true)
		_assert(bool(mp.call("is_ducked")) and absf(float(mp.call("get_duck_db_offset")) - (-6.0)) < 0.01, "VoicePlayer triggers -6 dB BGM ducking")
	mp.call("unduck_for_voice")
	_assert(not bool(mp.call("is_ducked")) and absf(float(mp.call("get_duck_db_offset"))) < 0.01, "unduck_for_voice restores BGM volume")
	_assert(not bool(mp.call("toggle_bgm")) and not bool(mp.call("is_bgm_enabled")), "BGM toggle OFF persists")
	_assert(bool(mp.call("toggle_bgm")) and bool(mp.call("is_bgm_enabled")), "BGM toggle ON persists")

	# Dual-voice >=2000 MP3 + 100% 296 drills coverage
	_assert(clip_cnt >= 2000, "V4.0 JP voice pack >= 2000 clips (got %d)" % clip_cnt)
	var v_counts: Dictionary = vp.call("get_voice_counts")
	_assert(int(v_counts.get("nanami", 0)) >= 400, "Nanami female clips >= 400 (got %d)" % int(v_counts.get("nanami", 0)))
	_assert(int(v_counts.get("keita", 0)) >= 400, "Keita male clips >= 400 (got %d)" % int(v_counts.get("keita", 0)))
	var missing_drill_audio: int = 0
	for dc in (dm.get("roguelike_cloze") as Array):
		if not bool(vp.call("has_clip", str(dc.get("id", "")))):
			missing_drill_audio += 1
	for dck in (dm.get("roguelike_chunks") as Array):
		if not bool(vp.call("has_clip", str(dck.get("id", "")))):
			missing_drill_audio += 1
	_assert(missing_drill_audio == 0, "All 296 roguelike_drills have offline MP3 (missing=%d)" % missing_drill_audio)

	# 16 V4.0 Art Assets + 4 cropped avatars
	var v4_cutouts: Array[String] = [
		"boss_tengu", "boss_shuten", "boss_orochi", "boss_tamamo", "boss_takemikazuchi", "boss_tsukuyomi",
		"hero_flash", "hero_frost", "hero_revenge", "hero_sakura",
		"relic_kitsune_bell", "relic_daruma", "relic_pocket_watch", "relic_sakura_amulet",
	]
	for nm4 in v4_cutouts:
		var gp4: String = ProjectSettings.globalize_path("res://assets/v4/%s.png" % nm4)
		_assert(FileAccess.file_exists(gp4), "V4 cutout exists: " + nm4)
		if FileAccess.file_exists(gp4):
			var img4 := Image.load_from_file(gp4)
			_assert(img4 != null and not img4.is_empty(), "V4 cutout loads: " + nm4)
			if img4 != null and not img4.is_empty():
				_assert(img4.get_pixel(0, 0).a < 0.05, "V4 cutout corner transparent: %s" % nm4)
	for av4 in ["hero_avatar_flash", "hero_avatar_frost", "hero_avatar_revenge", "hero_avatar_sakura"]:
		var agp: String = ProjectSettings.globalize_path("res://assets/v4/%s.png" % av4)
		_assert(FileAccess.file_exists(agp), "V4 avatar exists: " + av4)
	for bn4 in ["banner_endless", "banner_daily"]:
		var bgp4: String = ProjectSettings.globalize_path("res://assets/v4/%s.png" % bn4)
		_assert(FileAccess.file_exists(bgp4), "V4 banner exists: " + bn4)
		if FileAccess.file_exists(bgp4):
			var bimg4 := Image.load_from_file(bgp4)
			_assert(bimg4 != null and bimg4.get_width() > bimg4.get_height(), "V4 banner landscape ratio: " + bn4)

	# 6 unique tower Bosses + 4 V4 relic icons wired
	var boss_keys_seen: Dictionary = {}
	for t_id in ["tower_kana", "tower_n5", "tower_n4", "tower_n3", "tower_n2", "tower_n1"]:
		var tw_m: Dictionary = rl.call("get_tower", t_id)
		var bk: String = str(tw_m.get("boss", ""))
		_assert(GameConfig.ENEMY_TEMPLATES.has(bk), "Tower %s boss template exists: %s" % [t_id, bk])
		_assert(bool((GameConfig.ENEMY_TEMPLATES[bk] as Dictionary).get("is_boss", false)), "Tower %s boss has is_boss=true" % t_id)
		boss_keys_seen[bk] = true
	_assert(boss_keys_seen.size() == 6, "All 6 progression towers have unique Bosses (got %d)" % boss_keys_seen.size())
	for rp_check in [
		["rel_tamamo_bell", "res://assets/v4/relic_kitsune_bell.png"],
		["rel_red_daruma", "res://assets/v4/relic_daruma.png"],
		["rel_kyoto_watch", "res://assets/v4/relic_pocket_watch.png"],
		["rel_senbon_charm", "res://assets/v4/relic_sakura_amulet.png"],
	]:
		var rel_m: Dictionary = BlessingCatalog.get_relic(rp_check[0])
		_assert(str(rel_m.get("icon_path", "")) == rp_check[1], "Relic %s wired to %s" % [rp_check[0], rp_check[1]])

	# 14. Wave 4B Assertions: 4 Starter Classes + 6 Boss Phase 2 Domains + Endless Abyss + Daily Seed + JLPT Mastery Dashboard
	_assert(ClassCatalog.CLASSES.size() == 4, "4 starter classes defined")
	_assert(ClassCatalog.DAILY_AFFIXES.size() == 7, "7 daily double-edged affixes defined")
	for cdef in ClassCatalog.get_all_classes():
		var cid4: String = str(cdef["id"])
		_assert(FileAccess.file_exists(ProjectSettings.globalize_path(str(cdef["hero_tex"]))), "Class hero sprite exists: " + cid4)
		_assert(FileAccess.file_exists(ProjectSettings.globalize_path(str(cdef["avatar_tex"]))), "Class avatar exists: " + cid4)
		_assert(bool(sm.call("set_selected_class_id", cid4)), "Select class: " + cid4)
		rl.call("start_new_run", "tower_n5", [], 44001)
		for sb_id in cdef["start_blessings"]:
			_assert(bool(rl.call("has_blessing", str(sb_id))), "Class %s grants starter blessing %s" % [cid4, str(sb_id)])
		if cid4 == "revenge":
			_assert(int(rl.call("get_synergy_tier", "revenge")) == 2 and (cdef["start_blessings"] as Array).size() == 2, "Revenge class starts with balanced 2pc synergy")
		elif cid4 == "flash":
			_assert(absf(float(rl.get("class_crit_bonus")) - 0.10) < 0.005, "Flash class grants +10% crit bonus")
	sm.call("set_selected_class_id", "flash")

	# All 6 Boss Phase 2 domains exist & apply real rules
	for bk in ["boss_tengu", "boss_shuten", "boss_orochi", "boss_tamamo", "boss_takemikazuchi", "boss_tsukuyomi"]:
		var btpl: Dictionary = GameConfig.ENEMY_TEMPLATES[bk]
		_assert(btpl.has("phase2_domain"), "Boss %s has phase2_domain" % bk)
		var dom: Dictionary = btpl["phase2_domain"]
		rl.call("start_new_run", "tower_n3", [], 44010)
		var act_d: Dictionary = rl.call("activate_boss_phase2", dom)
		_assert(bool(rl.get("phase2_active")) and str(act_d["id"]) == str(dom["id"]), "Activated phase2 domain: " + bk)
		if bk == "boss_shuten":
			_assert(int(act_d["extra_shields"]) == 2, "Shuten phase2 grants 2 shields")
		elif bk == "boss_tsukuyomi":
			_assert(int(act_d["extra_shields"]) == 3, "Tsukuyomi phase2 grants 3 shields")
			rl.set("phase2_barrier_broken", true)
			var ts_dmg: Dictionary = rl.call("compute_attack_damage", false, false, "context_cloze", 100, 100, false, true)
			_assert((ts_dmg["tags"] as Array).has("结界崩裂×1.6"), "Tsukuyomi barrier shatter triggers x1.6 vulnerable")
		elif bk == "boss_tengu":
			_assert(float(rl.call("get_answer_time_limit", "vocab_jp2zh", false)) < 4.5, "Tengu phase2 tightens answer timer")
		elif bk == "boss_takemikazuchi":
			_assert(float(rl.call("get_answer_time_limit", "vocab_jp2zh", false)) <= 3.61, "Takemikazuchi phase2 caps timer at 3.6s")
		elif bk == "boss_tamamo":
			rl.set("hero_hp", 40)
			var tm_dmg: Dictionary = rl.call("compute_attack_damage", false, false, "vocab_jp2zh", 100, 100, false, true)
			_assert(int(tm_dmg["flash_heal"]) == 0, "Tamamo phase2 no longer free-heals player")
		elif bk == "boss_orochi":
			_assert(int(act_d["extra_shields"]) == 1, "Orochi phase2 grants +1 pressure shield instead of free thunder")

	# Endless Abyss 12-floor rotation + Daily deterministic seed
	rl.call("start_endless_run", "tower_n3", 44099)
	_assert(str(rl.get("run_mode")) == "endless", "Endless mode active")
	var endless_bosses: Array[String] = []
	for _ef in range(11):
		var nt_e: String = str(rl.call("advance_endless_floor"))
		if nt_e == "boss":
			endless_bosses.append(str(rl.call("get_endless_boss_key")))
	_assert(int(rl.get("current_floor")) == 11, "Endless reached F12 (idx=11)")
	_assert(endless_bosses.size() == 3 and endless_bosses[0] == "boss_tengu" and endless_bosses[1] == "boss_shuten" and endless_bosses[2] == "boss_orochi", "Endless rotates bosses every 4 floors (F4/F8/F12)")
	rl.set("endless_max_hit", 420)
	rl.call("finish_run", false)
	var erec: Dictionary = sm.call("get_endless_records")
	_assert(int(erec["best_floor"]) >= 12 and int(erec["max_hit"]) >= 420, "Endless records persisted")

	# Daily deterministic seed consistency
	rl.call("start_daily_run", "2026-12-25")
	var d_map1: String = JSON.stringify(rl.get("map_floors"))
	var d_pool1: Array[String] = []
	for pe1 in rl.get("run_pool"):
		d_pool1.append(str(pe1["id"]))
	var d_affix1: String = str((rl.get("daily_affix") as Dictionary).get("id", ""))
	rl.call("start_daily_run", "2026-12-25")
	var d_map2: String = JSON.stringify(rl.get("map_floors"))
	var d_pool2: Array[String] = []
	for pe2 in rl.get("run_pool"):
		d_pool2.append(str(pe2["id"]))
	var d_affix2: String = str((rl.get("daily_affix") as Dictionary).get("id", ""))
	_assert(d_map1 == d_map2 and d_pool1 == d_pool2 and d_affix1 == d_affix2, "Daily run generates identical map, 16-word pool & affix for same date")
	_assert(d_affix1 != "", "Daily affix assigned")
	rl.call("finish_run", true)
	_assert(bool(sm.call("is_daily_cleared", "2026-12-25")) and int(sm.call("get_daily_seals")) >= 1, "Daily clear grants daily seal")

	# JLPT N5 -> N1 mastery stats check
	var mastery_rows: Array = sm.call("get_jlpt_mastery_stats")
	_assert(mastery_rows.size() == 5, "JLPT mastery stats covers N5-N1 (5 levels)")
	for mr in mastery_rows:
		_assert(int(mr["total"]) > 100 and float(mr["pct"]) >= 0.0 and float(mr["pct"]) <= 100.0, "Valid JLPT mastery row: " + str(mr["level"]))

	# 15. Wave 4C Assertions: 3 Pace Modes, 3 Furigana Policies, SFX toggle, 16-Word Pool Modal & Pause Settings
	sm.call("set_pace_mode", "steady")
	_assert(absf(float(sm.call("get_pace_base_time")) - 6.0) < 0.01, "Steady pace base time == 6.0s")
	rl.call("start_new_run", "tower_n5", [], 55010)
	_assert(float(rl.call("get_answer_time_limit", "vocab_jp2zh", false)) >= 5.95, "RoguelikeRun honors steady 6.0s pace")
	sm.call("set_pace_mode", "turbo")
	_assert(absf(float(sm.call("get_pace_base_time")) - 3.2) < 0.01, "Turbo pace base time == 3.2s")
	sm.call("set_pace_mode", "normal")
	_assert(absf(float(sm.call("get_pace_base_time")) - 4.5) < 0.01, "Normal pace base time == 4.5s")

	sm.call("set_furi_mode", "always")
	_assert(str(sm.call("get_furi_mode")) == "always" and bool(sm.call("is_furigana_on")), "Furigana always mode persists")
	sm.call("set_furi_mode", "never")
	_assert(str(sm.call("get_furi_mode")) == "never" and not bool(sm.call("is_furigana_on")), "Furigana never mode persists")
	sm.call("set_furi_mode", "auto")
	_assert(str(sm.call("get_furi_mode")) == "auto", "Furigana auto mode persists")

	_assert(not bool(sm.call("toggle_sfx")) and not bool(sm.call("is_sfx_enabled")), "SFX toggle OFF persists")
	_assert(bool(sm.call("toggle_sfx")) and bool(sm.call("is_sfx_enabled")), "SFX toggle ON persists")

	# 16. V5.1 Balanced Hades 2/4-Piece Archetype Synergies, 4 Active Ultimates, 6 Cursed Relics, Tutorial & Vocab Alignment Regressions
	# 16a. Flash 2pc & 4pc Synergy (all 4 classes now start 2/4!)
	sm.call("set_selected_class_id", "flash")
	rl.call("start_new_run", "tower_n5", [], 61001)
	_assert(int(rl.call("get_synergy_tier", "flash")) == 2, "Flash starter (2 blessings) activates tier 2【疾雷之势】")
	rl.set("ultimate_charge", 0.0)
	var fl_gain2: float = float(rl.call("add_ultimate_charge", true))
	_assert(absf(fl_gain2 - 39.0) < 0.01, "Flash 2pc flash adds +39%% ultimate charge (24+15, got %.1f)" % fl_gain2)
	var fl_hit2: Dictionary = rl.call("compute_attack_damage", true, false, "vocab_jp2zh", 200, 200, false, false)
	_assert(int(fl_hit2["thunder_dmg"]) > 0 and (fl_hit2["tags"] as Array).has("疾雷溅射"), "Flash 2pc triggers 20% splash thunder dmg")
	rl.call("apply_blessing", "flash_window")
	rl.call("apply_blessing", "iai_crit")
	_assert(int(rl.call("get_synergy_tier", "flash")) == 4, "Flash 4pc activates tier 4【天照雷神域】")
	rl.set("ultimate_charge", 0.0)
	var fl_gain4: float = float(rl.call("add_ultimate_charge", true))
	_assert(absf(fl_gain4 - 62.4) < 0.01, "Flash 4pc scales ultimate charge gain x1.6 (39*1.6=62.4, got %.1f)" % fl_gain4)
	rl.set("flash_streak", 4)
	var fl_hit4: Dictionary = rl.call("compute_attack_damage", true, false, "vocab_jp2zh", 300, 300, false, false)
	_assert(int(fl_hit4["damage"]) > int(fl_hit2["damage"]), "Flash 4pc stacks lightning multiplier on consecutive flashes")

	# 16b. Frost 2pc & 4pc Synergy
	sm.call("set_selected_class_id", "frost")
	rl.call("start_new_run", "tower_n5", [], 61002)
	_assert(int(rl.call("get_synergy_tier", "frost")) == 2, "Frost starter (2 blessings) activates tier 2【玄冰结界】")
	rl.set("hero_shield", 0)
	var f_gained: bool = false
	for _q in range(5):
		var ro_f: Dictionary = rl.call("record_question_outcome", "v-n5-0001", true, false)
		if bool(ro_f.get("frost_shield_gained", false)):
			f_gained = true
	_assert(f_gained and int(rl.get("hero_shield")) == 1, "Frost 2pc grants +1 shield every 5 correct answers")
	rl.call("apply_blessing", "ice_gaze")
	rl.call("apply_blessing", "true_eye")
	_assert(int(rl.call("get_synergy_tier", "frost")) == 4, "Frost 4pc activates tier 4【永恒冰庭】")
	_assert(float(rl.call("get_enemy_charge_rate")) <= 0.901, "Frost 4pc reduces enemy charge rate by >=10%")
	_assert(int(rl.call("get_eliminate_wrong_count")) == 1, "Frost 4pc no longer stacks extra elimination overflow")

	# 16c. Revenge 2pc & 4pc Synergy (V5.1: triggers on real HP loss, once per run undying!)
	sm.call("set_selected_class_id", "revenge")
	rl.call("start_new_run", "tower_n5", [], 61003)
	_assert(int(rl.call("get_synergy_tier", "revenge")) == 2, "Revenge starter (2 blessings) activates tier 2【修罗执念】")
	var base_t_rev: float = float(rl.call("get_answer_time_limit", "vocab_jp2zh", false))
	var base_dmg_rev: int = int((rl.call("compute_attack_damage", false, false, "vocab_jp2zh", 200, 200, false, false) as Dictionary)["damage"])
	rl.set("hero_shield", 0)
	rl.set("hero_hp", 100)
	rl.call("record_question_outcome", "v-n5-0001", false, false, "wrong_choice")
	_assert(bool(rl.get("revenge_t2_buff_active")), "Revenge 2pc activates buff on real HP loss")
	var buffed_t_rev: float = float(rl.call("get_answer_time_limit", "vocab_jp2zh", false))
	_assert(buffed_t_rev >= base_t_rev + 0.25, "Revenge 2pc grants +0.3s next-question time bonus")
	var buffed_hit_rev: Dictionary = rl.call("compute_attack_damage", false, false, "vocab_jp2zh", 200, 200, false, false)
	_assert(int(buffed_hit_rev["damage"]) >= int(round(float(base_dmg_rev) * 1.25)) and (buffed_hit_rev["tags"] as Array).has("修罗执念×1.35"), "Revenge 2pc boosts next-hit damage x1.35")
	rl.call("apply_blessing", "last_stand_fury")
	rl.call("apply_blessing", "nemesis_hunter")
	_assert(int(rl.call("get_synergy_tier", "revenge")) == 4, "Revenge 4pc activates tier 4【不灭修罗身】")
	rl.set("hero_shield", 0)
	rl.set("hero_hp", 5)
	rl.set("ultimate_charge", 10.0)
	var lethal_res: Dictionary = rl.call("record_question_outcome", "v-n5-0001", false, false, "wrong_choice")
	_assert(bool(lethal_res["undying_triggered"]) and not bool(lethal_res["dead"]) and int(rl.get("hero_hp")) == 1 and int(rl.get("hero_shield")) >= 2 and float(rl.get("ultimate_charge")) >= 100.0, "Revenge 4pc undying locks 1 HP + 2 shields + 100% ultimate (once per run)")

	# 16d. Sakura 2pc & 4pc Synergy
	sm.call("set_selected_class_id", "sakura")
	rl.call("start_new_run", "tower_n5", [], 61004)
	_assert(int(rl.call("get_synergy_tier", "sakura")) == 2, "Sakura starter (2 blessings) activates tier 2【落樱连舞】")
	var fw_base_sk: float = float(rl.call("get_flash_window_sec", "vocab_jp2zh"))
	rl.set("combo", 7)
	_assert(absf(float(rl.call("get_flash_window_sec", "vocab_jp2zh")) - (fw_base_sk + 0.25)) < 0.02, "Sakura 2pc widens flash window +0.25s above 6 combo")
	rl.set("combo", 2)
	var sk_hit2: Dictionary = rl.call("compute_attack_damage", false, false, "vocab_jp2zh", 200, 200, false, false)
	_assert(bool(sk_hit2["sakura_triggered"]) and (sk_hit2["tags"] as Array).has("落樱连舞"), "Sakura 2pc triggers petal chase on 2-combo")
	rl.call("apply_blessing", "bounty_flash")
	rl.call("apply_blessing", "sentence_breaker")
	_assert(int(rl.call("get_synergy_tier", "sakura")) == 4, "Sakura 4pc activates tier 4【千本樱风暴】")
	rl.set("combo", 3)
	var sk_hit4: Dictionary = rl.call("compute_attack_damage", false, false, "vocab_jp2zh", 200, 200, false, false)
	_assert(int(sk_hit4["extra_shield_break"]) >= 1 and (sk_hit4["tags"] as Array).has("千本樱风暴"), "Sakura 4pc triggers double storm + 1 direct shield break on 3-combo")

	# 16e. All 4 Active Ultimates
	# Flash Ultimate【天照・雷切瞬狱】
	sm.call("set_selected_class_id", "flash")
	rl.call("start_new_run", "tower_n5", [], 61005)
	rl.set("ultimate_charge", 100.0)
	var uf: Dictionary = rl.call("cast_ultimate", 300, 300, 3)
	_assert(bool(uf["ok"]) and (uf["hits"] as Array).size() == 5 and int(uf["shield_break"]) == 2 and int(uf["damage"]) >= 60 and float(rl.get("ultimate_charge")) == 0.0, "Flash Ultimate deals 5-hit thunder + breaks 2 shields")
	# Frost Ultimate【冰华・绝对零度】
	sm.call("set_selected_class_id", "frost")
	rl.call("start_new_run", "tower_n5", [], 61006)
	rl.set("ultimate_charge", 100.0)
	var ufr: Dictionary = rl.call("cast_ultimate", 300, 300, 3)
	_assert(bool(ufr["ok"]) and int(ufr["freeze_questions"]) == 2 and bool(rl.call("is_frost_frozen")), "Frost Ultimate freezes next 2 questions")
	rl.call("consume_frost_freeze_question")
	_assert(bool(rl.call("is_frost_frozen")), "Frost freeze remains active for question 2")
	rl.call("consume_frost_freeze_question")
	_assert(not bool(rl.call("is_frost_frozen")), "Frost freeze expires after 2 questions")
	# Revenge Ultimate【修罗・血怒斩】
	sm.call("set_selected_class_id", "revenge")
	rl.call("start_new_run", "tower_n5", [], 61007)
	rl.set("hero_hp", 40)
	rl.set("hero_shield", 0)
	rl.set("ultimate_charge", 100.0)
	var urv: Dictionary = rl.call("cast_ultimate", 300, 300, 3)
	_assert(bool(urv["ok"]) and int(urv["healed"]) >= 16 and int(rl.get("hero_shield")) >= 1 and absf(float(rl.get("ult_revenge_next_mult")) - 2.0) < 0.01, "Revenge Ultimate heals 20% + 1 shield + x2.0 next hit")
	var nem_exec: Dictionary = rl.call("compute_attack_damage", false, true, "vocab_jp2zh", 300, 300, false, false)
	_assert(int(nem_exec["damage"]) >= 300, "Revenge Ultimate instant-executes non-Boss nemesis enemy")
	# Sakura Ultimate【樱吹雪・万花缭乱】
	sm.call("set_selected_class_id", "sakura")
	rl.call("start_new_run", "tower_n5", [], 61008)
	rl.set("combo", 2)
	rl.set("ultimate_charge", 100.0)
	var usk: Dictionary = rl.call("cast_ultimate", 400, 400, 3)
	_assert(bool(usk["ok"]) and int(usk["damage"]) == 112 and int(usk["combo_gained"]) == 5 and int(rl.get("combo")) == 7, "Sakura Ultimate shaves 28% HP (112) and adds +5 combo")

	# 16f. All 6 Cursed Relics (V5.1 balanced pros & cons verified!)
	_assert(BlessingCatalog.CURSED_RELICS.size() == 6, "BlessingCatalog defines 6 cursed relics")
	# Muramasa (use is_flash=true so crit is deterministic)
	rl.call("start_new_run", "tower_n5", [], 61010)
	var dmg_no_m: int = int((rl.call("compute_attack_damage", true, false, "vocab_jp2zh", 500, 500, false, false) as Dictionary)["damage"])
	rl.call("apply_relic", "cursed_muramasa")
	var dmg_with_m: int = int((rl.call("compute_attack_damage", true, false, "vocab_jp2zh", 500, 500, false, false) as Dictionary)["damage"])
	_assert(dmg_with_m >= int(round(float(dmg_no_m) * 1.28)), "cursed_muramasa boosts damage x1.35 (base=%d, muramasa=%d)" % [dmg_no_m, dmg_with_m])
	rl.set("hero_shield", 0)
	var m_pen: Dictionary = rl.call("record_question_outcome", "v-n5-0001", false, false, "wrong_choice")
	_assert(int(m_pen["took_dmg"]) >= 24, "cursed_muramasa adds +8 piercing damage taken on wrong/timeout")
	# Mirror
	rl.call("start_new_run", "tower_n5", [], 61011)
	var t_no_mir: float = float(rl.call("get_answer_time_limit", "vocab_jp2zh", false))
	rl.call("apply_relic", "cursed_mirror")
	_assert(int(rl.call("get_eliminate_wrong_count")) == 2 and float(rl.call("get_answer_time_limit", "vocab_jp2zh", false)) <= t_no_mir - 0.45, "cursed_mirror eliminates 2 wrong options and reduces time -0.5s")
	# Greed
	rl.call("start_new_run", "tower_n5", [], 61012)
	rl.call("apply_relic", "cursed_greed")
	rl.set("hero_hp", 40)
	_assert(int(rl.call("campfire_rest")) == 0, "cursed_greed blocks campfire healing")
	var g_greed: int = int(rl.call("on_enemy_killed", false))
	_assert(g_greed >= 12 and g_greed <= 14, "cursed_greed multiplies battle gold x1.8 (got %d)" % g_greed)
	# Hourglass (V5.1: retains weak flash x1.25 instead of full disable)
	rl.call("start_new_run", "tower_n5", [], 61013)
	var t_no_hg: float = float(rl.call("get_answer_time_limit", "vocab_jp2zh", false))
	rl.call("apply_relic", "cursed_hourglass")
	var hg_hit: Dictionary = rl.call("compute_attack_damage", true, false, "vocab_jp2zh", 500, 500, false, false)
	_assert(float(rl.call("get_answer_time_limit", "vocab_jp2zh", false)) >= t_no_hg + 1.75 and (hg_hit["tags"] as Array).has("时砂弱闪"), "cursed_hourglass adds +1.8s and keeps weak flash x1.25")
	# Blood Scroll (deterministic flash check)
	rl.call("start_new_run", "tower_n5", [], 61014)
	rl.call("apply_relic", "cursed_blood_scroll")
	var hp_pre_bs: int = int(rl.get("hero_hp"))
	var bs_start: Dictionary = rl.call("apply_combat_start_relics")
	_assert(int(bs_start["hp_lost"]) == 8 and int(rl.get("hero_hp")) == hp_pre_bs - 8, "cursed_blood_scroll drains 8 HP on combat start")
	var d_bs0: int = int((rl.call("compute_attack_damage", true, false, "vocab_jp2zh", 500, 500, false, false) as Dictionary)["damage"])
	rl.call("on_enemy_killed", false)
	rl.call("on_enemy_killed", false)
	rl.call("on_enemy_killed", false)
	var d_bs3: int = int((rl.call("compute_attack_damage", true, false, "vocab_jp2zh", 500, 500, false, false) as Dictionary)["damage"])
	_assert(d_bs3 > d_bs0, "cursed_blood_scroll permanently increases damage +4%% per kill (%d -> %d)" % [d_bs0, d_bs3])
	# Blindfold (deterministic flash check)
	rl.call("start_new_run", "tower_n5", [], 61015)
	rl.call("apply_blessing", "furigana_lens")
	var d_bf0: int = int((rl.call("compute_attack_damage", true, false, "vocab_jp2zh", 500, 500, false, false) as Dictionary)["damage"])
	rl.call("apply_relic", "cursed_blindfold")
	var d_bf1: int = int((rl.call("compute_attack_damage", true, false, "vocab_jp2zh", 500, 500, false, false) as Dictionary)["damage"])
	var q_bf: Dictionary = rl.call("generate_question", "normal", 0, "vocab_jp2zh")
	_assert(str(q_bf["prompt_reading"]) == "" and d_bf1 >= int(round(float(d_bf0) * 1.24)), "cursed_blindfold forces furigana hidden and boosts damage +28%% (%d -> %d)" % [d_bf0, d_bf1])
	var bsum_test: Dictionary = rl.call("get_build_summary")
	_assert(int(bsum_test["cursed_count"]) == 1 and int(bsum_test["max_hit"]) > 0, "Run build summary reports cursed count and max single hit")

	# 16g. Tutorial Save Flag & Shop Forbidden Shelf
	sm.call("set_tutorial_seen", false)
	_assert(not bool(sm.call("is_tutorial_seen")), "Tutorial seen flag starts false when reset")
	sm.call("mark_tutorial_seen")
	_assert(bool(sm.call("is_tutorial_seen")), "Tutorial seen flag persists true")
	var shop_items: Array = rl.call("generate_shop_items")
	var has_cursed_slot: bool = false
	for si in shop_items:
		if bool((si as Dictionary).get("cursed", false)):
			has_cursed_slot = true
	_assert(has_cursed_slot, "Shop includes Forbidden Shelf cursed relic slot")

	# 16h. 7,972 Vocab Alignment Regression Assertions (v-n5-0142, ～回, ～人, 本, 辛い, 蕎麦, 0 empty meanings!)
	var v_total: int = 0
	var v_empty_zh: int = 0
	var v_dirty_cnt: int = 0
	var v_by_id: Dictionary = {}
	for lv_k in ["N5", "N4", "N3", "N2", "N1"]:
		for raw_v in (dm.get("vocab_by_level") as Dictionary).get(lv_k, []):
			var vd: Dictionary = raw_v
			v_total += 1
			var id_k: String = str(vd.get("id", ""))
			v_by_id[id_k] = vd
			var mzh: String = str(vd.get("meaning_zh", "")).strip_edges()
			if mzh == "":
				v_empty_zh += 1
			if mzh.contains("大叔腔") or mzh.contains("澳大利亚人") or mzh.contains("[化] 乙基") or mzh.contains("[法] 孽息") or mzh.contains("[地名]"):
				v_dirty_cnt += 1
	_assert(v_total == 7972 and v_empty_zh == 0 and v_dirty_cnt == 0, "All 7,972 vocab entries have 0 empty meanings & 0 dirty misalignments (total=%d, empty=%d, dirty=%d)" % [v_total, v_empty_zh, v_dirty_cnt])
	var v142: String = str((v_by_id.get("v-n5-0142", {}) as Dictionary).get("meaning_zh", ""))
	var v326: String = str((v_by_id.get("v-n5-0326", {}) as Dictionary).get("meaning_zh", ""))
	var v505: String = str((v_by_id.get("v-n5-0505", {}) as Dictionary).get("meaning_zh", ""))
	var v610: String = str((v_by_id.get("v-n5-0610", {}) as Dictionary).get("meaning_zh", ""))
	var v178: String = str((v_by_id.get("v-n5-0178", {}) as Dictionary).get("meaning_zh", ""))
	var vsoba: String = str((v_by_id.get("v-n3-1338", {}) as Dictionary).get("meaning_zh", ""))
	_assert(v142.contains("次") or v142.contains("回"), "v-n5-0142 (～回) aligned cleanly (got: %s)" % v142)
	_assert(v326.contains("人") and not v326.contains("澳大利亚"), "v-n5-0326 (～人) aligned cleanly (got: %s)" % v326)
	_assert(v505.contains("人") and not v505.contains("澳大利亚"), "v-n5-0505 (～人) aligned cleanly (got: %s)" % v505)
	_assert(v610.contains("书"), "v-n5-0610 (本) aligned cleanly (got: %s)" % v610)
	_assert(v178.contains("辣"), "v-n5-0178 (辛い) aligned cleanly (got: %s)" % v178)
	_assert(vsoba.contains("荞麦"), "v-n3-1338 (蕎麦) aligned cleanly (got: %s)" % vsoba)

	# 17. V5.0 Obsidian Tactical Overhaul Assertions (2 backgrounds + 3 shaders + chamfer helpers)
	for bg5 in ["bg_hub_tactical_night", "bg_map_tactical"]:
		var gp5: String = ProjectSettings.globalize_path("res://assets/v5/%s.png" % bg5)
		_assert(FileAccess.file_exists(gp5), "V5.0 tactical background exists: " + bg5)
		if FileAccess.file_exists(gp5):
			var img5 := Image.load_from_file(gp5)
			_assert(img5 != null and img5.get_height() > img5.get_width(), "V5.0 tactical background is vertical 9:16: " + bg5)
	for sh5 in ["chamfer_panel", "tactical_grid", "holo_card", "paper_grain"]:
		var sp5: String = "res://assets/shaders/%s.gdshader" % sh5
		var sh_obj: Shader = load(sp5) as Shader
		_assert(sh_obj != null and sh_obj.get_shader_uniform_list().size() >= 3, "Shader compiles cleanly: " + sh5)
	var test_pc: PanelContainer = ThemeFactory.make_chamfer_panel(16, 12, {"chamfer": 16.0})
	_assert(test_pc != null and test_pc.get_theme_stylebox("panel") is StyleBoxFlat, "ThemeFactory.make_chamfer_panel applies V9 paper card StyleBoxFlat")
	test_pc.free()
	var test_tb: Button = ThemeFactory.make_tactical_btn("开始", "primary", 28, 24.0, 0.0)
	_assert(test_tb != null and test_tb.get_theme_stylebox("normal") is StyleBoxFlat, "ThemeFactory.make_tactical_btn applies V9 flat button StyleBoxFlat")
	test_tb.free()

	# 18. V5.0 Final Rename & 85+ Polish Assertions (千言塔 / SEN // TOWER)
	_assert(str(ProjectSettings.get_setting("application/config/name")) == "千言塔", "project.godot config/name is 千言塔")
	_assert(str(ProjectSettings.get_setting("application/config/description")).contains("SEN // TOWER"), "project.godot description carries SEN // TOWER")
	var presets_txt: String = FileAccess.get_file_as_string("res://export_presets.cfg")
	_assert(presets_txt.contains('package/unique_name="cn.tityneko.sentower"'), "export preset unique_name is cn.tityneko.sentower")
	_assert(presets_txt.contains('package/name="千言塔"'), "export preset package name is 千言塔")
	_assert(presets_txt.contains("version/code=22") and presets_txt.contains('version/name="1.2.0"'), "export preset version is 22 / 1.2.0")
	_assert(presets_txt.contains('export_path="build/SenTower-v1.2.0.apk"'), "export preset output is build/SenTower-v1.2.0.apk")
	_assert(presets_txt.contains("addons/*") and presets_txt.contains("tests/*") and presets_txt.contains("godot_v9_qa/*"), "export preset exclude_filter strips dev/QA folders")
	_assert(presets_txt.contains("permissions/internet=true") and presets_txt.contains("android.permission.REQUEST_INSTALL_PACKAGES"), "export preset declares INTERNET and REQUEST_INSTALL_PACKAGES")

	# 19. V5.1 Balance Rework Core Regression Assertions (P0-1..P0-9, P1/P2 fixes)
	var battle_src: String = FileAccess.get_file_as_string("res://scripts/scenes/DungeonBattleScene.gd")
	# 19a. start_shield zero dead levels (3 levels, +1 per level)
	sm.set("data", sm.call("default_save"))
	sm.call("add_shards", 2000)
	var sh_prev: int = 0
	for _sl in range(3):
		var sr_up: Dictionary = sm.call("upgrade_talent", "start_shield")
		var sh_now: int = int((sm.call("get_talent_bonuses") as Dictionary)["start_shield"])
		_assert(bool(sr_up["ok"]) and sh_now == sh_prev + 1, "start_shield Lv.%d strictly grants +1 shield (no dead level)" % (_sl + 1))
		sh_prev = sh_now
	_assert(not bool((sm.call("upgrade_talent", "start_shield") as Dictionary)["ok"]), "start_shield caps cleanly at Lv.3")

	# 19b. Decoupled roguelike baseline ignores legacy hero_lv / gear
	sm.set("data", sm.call("default_save"))
	var rl_base0: Dictionary = sm.call("get_roguelike_base_stats")
	var d_xp: Dictionary = sm.get("data")
	d_xp["xp"] = 50000
	sm.set("data", d_xp)
	var rl_base1: Dictionary = sm.call("get_roguelike_base_stats")
	_assert(int(rl_base1["lv"]) > int(rl_base0["lv"]) and int(rl_base0["atk"]) == int(rl_base1["atk"]) and int(rl_base0["max_hp"]) == int(rl_base1["max_hp"]), "Roguelike base stats decoupled from legacy hero_lv")

	# 19c. Combat end clears combo & shield hard cap == 10 / carry cap == 3
	rl.call("start_new_run", "tower_n5", [], 71001)
	rl.set("combo", 14)
	rl.call("apply_blessing", "calm_barrier")
	rl.call("apply_blessing", "calm_barrier")
	rl.call("apply_blessing", "calm_barrier")
	rl.set("hero_shield", 9)
	rl.call("add_hero_shield", 5)
	_assert(int(rl.get("hero_shield")) == 10, "Hero shield hard-capped at 10")
	rl.call("complete_current_node")
	_assert(int(rl.get("combo")) == 0 and int(rl.get("carry_shield")) <= 3, "complete_current_node resets combo and caps carry_shield at 3")

	# 19d. Audio/Cloze fair timers & chunk wrong penalty present
	_assert(float(rl.call("get_answer_time_limit", "context_cloze", false)) >= 6.0, "context_cloze receives +1.6s fair timer")
	_assert(float(rl.call("get_flash_window_sec", "audio_blind", 1.5)) >= 2.89, "audio_blind flash window starts after clip + 1.4s")
	_assert(battle_src.contains("_chunk_wrong_count >= 2") and battle_src.contains("_time_left - 1.0"), "chunk_builder penalizes wrong taps (-1.0s, fail at 2)")
	_assert(battle_src.contains("open_ambush_clear_modal"), "ev_maneki_chest ambush avoids double blessing draft reward")
	var title_src: String = FileAccess.get_file_as_string("res://scripts/scenes/TitleScene.gd")
	_assert(title_src.contains("千言塔") and title_src.contains("开始攀登") and title_src.contains("bg_title_paper.png") and not title_src.contains("言の葉クエスト") and not title_src.contains("//  DEPLOY"), "TitleScene V9.0 minimalist paper-cut cover verified")
	_assert(ResourceLoader.exists("res://assets/fonts/YouSheBiaoTiHei.ttf"), "Title wordmark display font exists")
	var hub_src: String = FileAccess.get_file_as_string("res://scripts/scenes/CampaignMapScene.gd")
	_assert(hub_src.contains("开始本课") and hub_src.contains("课前速览") and hub_src.contains("切换课程") and not hub_src.contains("UNIT // 04") and not hub_src.contains("THUNDER IAIJUTSU"), "CampaignMapScene V9.0 clean paper-cut curriculum hub")
	var runmap_src: String = FileAccess.get_file_as_string("res://scripts/scenes/RunMapScene.gd")
	_assert(runmap_src.contains("构筑 (%d)") and runmap_src.contains("0.38") and runmap_src.contains("bg_run_map_paper.png") and not runmap_src.contains("CLEARED") and not runmap_src.contains("BUILD"), "RunMapScene V9.0 paper-cut route map verified")
	var nb_src: String = FileAccess.get_file_as_string("res://scripts/scenes/NotebookModal.gd")
	_assert(nb_src.contains("LAYER 1") and nb_src.contains("LAYER 2") and nb_src.contains("LAYER 3") and not nb_src.contains("JLPT MASTERY") and not nb_src.contains("SEARCH //"), "NotebookModal V9.0 paper-cut notebook verified")
	var bt_src: String = FileAccess.get_file_as_string("res://scripts/scenes/BountyTowerScene.gd")
	_assert(bt_src.contains("赛季总览") and bt_src.contains("_build_season_record_card") and bt_src.contains("bg_bounty_endless_paper.png") and bt_src.contains("bg_bounty_daily_paper.png"), "BountyTowerScene V9.0 dual paper banners verified")
	_assert(battle_src.contains("-45.0, -95.0, -145.0") and battle_src.contains("0.36, 0.22, 0.11") and battle_src.contains("bg_battle_paper.png"), "DungeonBattleScene V9.0 paper stage & afterimages verified")
	_assert(battle_src.contains("亮蓝区内作答触发「一闪」暴击") and battle_src.contains("_ult_idle_row") and not battle_src.contains("ATB // CHARGE") and not battle_src.contains("SELECT BLESSING //"), "DungeonBattleScene V9.0 flash hint & collapsible ult rail")
	_assert(battle_src.contains("_stage_clip.offset_left = 8.0") and battle_src.contains("_stage_clip.offset_right = -8.0"), "Battle stage crops cool source edge pixels on both sides")
	_assert(battle_src.contains("ThemeFactory.INK_SECONDARY") and not battle_src.contains('Color(\"#D4E2F5\")'), "Blessing draft descriptions keep readable paper-card contrast")
	_assert(battle_src.contains("seal.color = Color(0.965, 0.949, 0.918, 0.96)") and battle_src.contains('"bg": ThemeFactory.CARD_WHITE'), "Summary overlay keeps V9 ivory paper palette")
	_assert(battle_src.contains("dom_col.lerp(ThemeFactory.PAPER_IVORY, 0.78)") and battle_src.contains('"shimmer": 0.0'), "Boss phase two remains a light coral paper domain")
	# N5 unit on-ramp regression: early normal mistakes are capped for new
	# players, then the regular damage curve returns after the first lessons.
	rl.call("start_unit_run", "n5-u01", 88001)
	rl.set("current_node_type", "normal")
	rl.set("current_floor", 0)
	rl.set("hero_shield", 0)
	rl.set("hero_hp", int(rl.get("hero_max_hp")))
	var novice_item: Dictionary = (rl.get("run_pool") as Array)[0]
	var novice_wrong: Dictionary = rl.call("record_question_outcome", str(novice_item.get("id", "")), false, false, "wrong_choice")
	_assert(int(novice_wrong.get("took_dmg", 99)) <= 8, "N5 unit early damage stays within the novice on-ramp cap")
	rl.call("start_new_run", "tower_n5", [], 88002)
	rl.set("current_node_type", "normal")
	rl.set("current_floor", 5)
	rl.set("hero_shield", 0)
	var regular_item: Dictionary = (rl.get("run_pool") as Array)[0]
	var regular_wrong: Dictionary = rl.call("record_question_outcome", str(regular_item.get("id", "")), false, false, "wrong_choice")
	_assert(int(regular_wrong.get("took_dmg", 0)) >= 16, "N5 regular damage curve returns after the on-ramp")

	# 20. V6.0 Four-Tier Curriculum System Assertions (57 chapters, 328 units, 7972 vocab, 511 grammar, 100% N5/N4 audio, Spiral, grammar_drill, Stars, Exams, Schema v5)
	_assert(int(dm.call("get_curriculum_chapter_count")) == 57, "V6 curriculum has exact 57 chapters")
	_assert(int(dm.call("get_curriculum_unit_count")) == 328, "V6 curriculum has exact 328 units (incl. 6 kana)")
	var cur_tiers: Array = dm.call("get_curriculum_tiers")
	_assert(cur_tiers.size() == 6, "V6 curriculum has 6 tiers (kana, n5..n1)")

	var seen_v_union: Dictionary = {}
	var dup_v_cnt: int = 0
	var seen_g_union: Dictionary = {}
	var dup_g_cnt: int = 0
	for t_raw in cur_tiers:
		var td: Dictionary = t_raw
		var tid_s: String = str(td.get("id", ""))
		if tid_s == "kana":
			continue
		for ch_raw in td.get("chapters", []):
			for u_raw in (ch_raw as Dictionary).get("units", []):
				var ud: Dictionary = u_raw
				for rvid in ud.get("vocab_ids", []):
					var svid: String = str(rvid)
					if seen_v_union.has(svid):
						dup_v_cnt += 1
					seen_v_union[svid] = true
				for rgid in ud.get("grammar_ids", []):
					var sgid: String = str(rgid)
					if seen_g_union.has(sgid):
						dup_g_cnt += 1
					seen_g_union[sgid] = true
	_assert(seen_v_union.size() == 7972 and dup_v_cnt == 0, "V6 JLPT units cover exact 7,972/7,972 vocab (0 missing, 0 dup; got %d, dup=%d)" % [seen_v_union.size(), dup_v_cnt])
	_assert(seen_g_union.size() == 511 and dup_g_cnt == 0, "V6 JLPT units cover exact 511/511 grammar (0 missing, 0 dup; got %d, dup=%d)" % [seen_g_union.size(), dup_g_cnt])

	# 20b. N5 (718/718) + N4 (668/668) 100% offline MP3 audio verification
	var vp6: Node = root.get_node("VoicePlayer")
	var n5_miss: int = 0
	var n4_miss: int = 0
	for raw_v5 in (dm.get("vocab_by_level") as Dictionary).get("N5", []):
		var vid5: String = str((raw_v5 as Dictionary).get("id", ""))
		var cp5: String = str(vp6.call("get_clip_path", vid5))
		if cp5 == "" or not FileAccess.file_exists(cp5):
			n5_miss += 1
	for raw_v4 in (dm.get("vocab_by_level") as Dictionary).get("N4", []):
		var vid4: String = str((raw_v4 as Dictionary).get("id", ""))
		var cp4: String = str(vp6.call("get_clip_path", vid4))
		if cp4 == "" or not FileAccess.file_exists(cp4):
			n4_miss += 1
	_assert(n5_miss == 0, "V6 N5 offline MP3 audio coverage is 100%% (718/718, miss=%d)" % n5_miss)
	_assert(n4_miss == 0, "V6 N4 offline MP3 audio coverage is 100%% (668/668, miss=%d)" % n4_miss)

	# 20c. Schema v5 migration keeps all v4 fields untouched
	var old_v4: Dictionary = {
		"version": 4, "shards": 777, "selected_class_id": "sakura",
		"wordbook_ids": ["v-n5-0001"], "endless_best_floor": 19,
		"talents": {"vitality": 3},
	}
	var mig_v5: Dictionary = sm.call("migrate_save_dict", old_v4)
	_assert(int(mig_v5["version"]) == 5 and int(mig_v5["shards"]) == 777 and str(mig_v5["selected_class_id"]) == "sakura" and int(mig_v5["endless_best_floor"]) == 19, "Schema v5 migration preserves v4 progression")
	_assert(str(mig_v5["current_tier"]) == "n5" and str(mig_v5["current_unit_id"]) == "n5-u01" and (mig_v5["tier_promoted"] is Dictionary), "Schema v5 migration initializes V6 curriculum fields")

	# 20d. Spiral 70/30 pool + grammar_drill zero-empty/zero-dup/zero-leak + fair timer
	sm.set("data", sm.call("default_save"))
	rl.call("start_unit_run", "n5-u01", 60001)
	_assert((rl.get("run_pool") as Array).size() == 12 and (rl.get("active_unit_grammar_ids") as Array).size() == 4, "n5-u01 injects 12 words & 4 grammar points")
	var gd_q: Dictionary = rl.call("generate_question", "normal", 0, "grammar_drill")
	var gd_opts: Array = gd_q.get("options", [])
	var gd_uniq: Dictionary = {}
	var gd_empty: bool = false
	for go in gd_opts:
		var gs_t: String = str(go).strip_edges()
		if gs_t == "":
			gd_empty = true
		gd_uniq[gs_t] = true
	_assert(str(gd_q.get("type", "")) == "grammar_drill" and gd_opts.size() == 4 and gd_uniq.size() == 4 and not gd_empty and str(gd_q.get("prompt_main", "")) != "", "grammar_drill produces clean 4 unique non-empty options")
	_assert(float(rl.call("get_answer_time_limit", "grammar_drill", false)) >= 6.0, "grammar_drill inherits fair +1.6s timer")

	# 20e. Unit progression, 1-3 star mastery, spiral review in u02, promotion & skip exam
	var clr1: Dictionary = sm.call("record_unit_clear", "n5-u01", 0.92, false)
	_assert(int(clr1["new_stars"]) >= 2 and str(sm.call("get_current_unit_id")) == "n5-u02", "Clearing n5-u01 at 92% grants >=2 stars and advances to n5-u02")
	_assert(bool(sm.call("is_unit_unlocked", "n5-u02")) and not bool(sm.call("is_unit_unlocked", "n5-u03")), "Sequential unlock chain strictly enforced")
	rl.call("start_unit_run", "n5-u02", 60002)
	var rev_cnt: int = 0
	for pe in (rl.get("run_pool") as Array):
		if bool((pe as Dictionary).get("is_review", false)):
			rev_cnt += 1
	_assert(rev_cnt >= 2, "n5-u02 spiral pool blends previous-unit review words (rev=%d)" % rev_cnt)

	# Promotion exam gate (N5 needs 21/30)
	_assert(not bool(sm.call("is_promotion_exam_unlocked", "n5")), "N5 promotion exam locked below 70% units")
	var n5_ids: Array = dm.call("get_tier_unit_ids", "n5")
	for ui in range(21):
		sm.call("record_unit_clear", str(n5_ids[ui]), 0.80, false)
	_assert(bool(sm.call("is_promotion_exam_unlocked", "n5")), "N5 promotion exam unlocks at 21/30 units")
	rl.call("start_promotion_exam", "n5", 60003)
	rl.set("total_answered", 20)
	rl.set("total_correct", 17)
	rl.call("finish_run", true)
	_assert(bool(sm.call("is_tier_promoted", "n5")) and bool(sm.call("is_tier_unlocked", "n4")), "Passing N5 promotion exam promotes N5 and unlocks N4")

	# Skip exam (79% fails, 85% succeeds & unlocks N3 + free select)
	sm.set("data", sm.call("default_save"))
	_assert(not bool(sm.call("is_tier_unlocked", "n3")), "N3 locked by default")
	rl.call("start_skip_exam", "n3", 60004)
	rl.set("total_answered", 100)
	rl.set("total_correct", 79)
	rl.call("finish_run", true)
	_assert(not bool(sm.call("is_tier_unlocked", "n3")), "Skip exam fails below 80% accuracy")
	rl.call("start_skip_exam", "n3", 60005)
	rl.set("total_answered", 100)
	rl.set("total_correct", 85)
	rl.call("finish_run", true)
	_assert(bool(sm.call("is_tier_unlocked", "n3")) and bool(sm.call("is_tier_promoted", "n4")) and bool(sm.call("is_unit_unlocked", "n3-u20")), "Passing N3 skip exam >=80% unlocks N3 and prior tiers free-select")

	var preview_src: String = FileAccess.get_file_as_string("res://scripts/ui/UnitPreviewModal.gd")
	_assert(preview_src.contains("本课词汇") and preview_src.contains("本课语法") and preview_src.contains("先学再战") and preview_src.contains("直接战斗") and preview_src.contains("快速一览"), "UnitPreviewModal verified")
	var preview_unit: Dictionary = dm.call("get_unit", "n5-u01")
	var preview_audio_total: int = int((preview_unit.get("vocab_ids", []) as Array).size())
	var preview_audio_covered: int = 0
	for preview_vid in preview_unit.get("vocab_ids", []):
		if bool(root.get_node("VoicePlayer").call("has_clip", str(preview_vid))):
			preview_audio_covered += 1
	_assert(preview_audio_total == 24 and preview_audio_covered == 24 and preview_src.contains("audio_total") and preview_src.contains("VERTICAL_ALIGNMENT_CENTER") and not preview_src.contains("语音 0/0"), "UnitPreviewModal N5-u01 audio badge is real 24/24")
	_assert(battle_src.contains("旧词复温") and battle_src.contains("语法句型") and battle_src.contains("进入下一课"), "DungeonBattleScene V6 curriculum HUD & summary verified")

	# V7.0 atomic save, corruption recovery, migration and throttled answer writes
	var v7_path: String = "user://v7_atomic_test.json"
	var v7_abs: String = ProjectSettings.globalize_path(v7_path)
	var v7_bak_abs: String = ProjectSettings.globalize_path(v7_path + ".bak")
	var v7_corrupt_abs: String = ProjectSettings.globalize_path(v7_path + ".corrupt")
	DirAccess.remove_absolute(v7_abs)
	DirAccess.remove_absolute(v7_bak_abs)
	DirAccess.remove_absolute(v7_corrupt_abs)
	sm.set("data", sm.call("default_save"))
	_assert(bool(sm.call("save", v7_path)) and FileAccess.file_exists(v7_abs), "V7 atomic save writes target JSON")
	sm.set("data", sm.call("default_save"))
	sm.set("data", (sm.get("data") as Dictionary).duplicate(true))
	_assert(bool(sm.call("save", v7_path)) and FileAccess.file_exists(v7_bak_abs), "V7 atomic save keeps .bak on replacement")
	var bad_f: FileAccess = FileAccess.open(v7_path, FileAccess.WRITE)
	bad_f.store_string("{broken-json")
	bad_f.close()
	sm.call("load_save", v7_path)
	_assert(bool(sm.get("recovered_from_backup")) and FileAccess.file_exists(v7_corrupt_abs), "V7 corrupt primary recovers from .bak")
	var future_f: FileAccess = FileAccess.open(v7_path, FileAccess.WRITE)
	future_f.store_string(JSON.stringify({"schema_version": 999, "coins": 999999}))
	future_f.close()
	sm.call("load_save", v7_path)
	_assert(str(sm.get("save_recovery_message")).contains("未来版本"), "V7 rejects future schema without overwrite")
	var before_dirty: bool = bool(sm.get("_dirty"))
	sm.call("record_answer", "v7-fast", "test", "N5", "fast", true, true, "", false, false, 0, 0.8)
	_assert(bool(sm.get("_dirty")) and not before_dirty, "V7 answer record marks dirty without synchronous flush")
	var fast_card: Dictionary = (sm.get("data") as Dictionary).get("fsrs_cards", {}).get("v7-fast", {})
	_assert(float(fast_card.get("stability", 0.0)) > 2.0, "V7 fast flash maps to FSRS Easy rating 4")

	# V7 progression, daily reward idempotency and dynamic route property tests
	sm.set("data", sm.call("default_save"))
	var low_star: Dictionary = sm.call("record_unit_clear", "n5-u01", 0.64, false)
	_assert(int(low_star.get("new_stars", -1)) == 0, "V7 unit below 65% receives no star")
	var d1: bool = bool(sm.call("mark_daily_cleared", "2099-01-01"))
	var d2: bool = bool(sm.call("mark_daily_cleared", "2099-01-01"))
	_assert(d1 and not d2 and int(sm.call("get_daily_seals")) == 1 and bool(sm.call("is_daily_reward_claimed", "2099-01-01")), "V7 daily first-clear reward is idempotent")
	var map_bad_500: int = 0
	var map_fingerprints: Dictionary = {}
	for seed in range(500):
		var mf: Array = rl.call("generate_branch_map", 710000 + seed)
		if mf.size() != 8:
			map_bad_500 += 1
			continue
		var fp: String = ""
		for row_idx in range(mf.size()):
			var row: Array = mf[row_idx]
			for node in row:
				fp += str(node.get("type", "")) + ":" + str(node.get("reward_bias", "")) + ";"
				if row_idx < mf.size() - 1 and (node.get("next", []) as Array).is_empty():
					map_bad_500 += 1
		map_fingerprints[fp] = true
	_assert(map_bad_500 == 0 and map_fingerprints.size() >= 100, "V7 500-seed maps connected with strategy diversity (%d unique)" % map_fingerprints.size())

	# V7 SSOT and mobile lifecycle static/runtime checks
	for b_meta in BlessingCatalog.BLESSINGS:
		for effect_key in (b_meta.get("effect", {}) as Dictionary).keys():
			rl.call("get_blessing_sum", str(effect_key))
	_assert(BlessingCatalog.get_catalog_effect_keys().size() >= 30 and BlessingCatalog.get_runtime_effect_keys().size() > 0, "V7 blessing catalog effect keys are runtime-consumed")
	for _lru_i in range(70):
		var fake_stream := AudioStreamMP3.new()
		root.get_node("VoicePlayer").call("_cache_stream", "res://v7-%03d.mp3" % _lru_i, fake_stream)
	_assert(int(root.get_node("VoicePlayer").call("get_stream_cache_size")) <= 64, "V7 VoicePlayer LRU cache capped at 64")
	var gear_src: String = FileAccess.get_file_as_string("res://scripts/scenes/HeroGearScene.gd")
	var bounty_src: String = FileAccess.get_file_as_string("res://scripts/scenes/BountyTowerScene.gd")
	var notebook_src: String = FileAccess.get_file_as_string("res://scripts/scenes/NotebookModal.gd")
	_assert(gear_src.contains("NOTIFICATION_APPLICATION") and bounty_src.contains("NOTIFICATION_APPLICATION") and notebook_src.contains("ui_cancel"), "V7 Android back and lifecycle handlers present")

	# V10.1 real-device regression checks for the consolidated playtest fixes.
	var battle_v101_src: String = FileAccess.get_file_as_string("res://scripts/scenes/DungeonBattleScene.gd")
	_assert(battle_v101_src.contains("_draw_audio_blind_wave(ctrl: Control)") and battle_v101_src.contains("_disconnect_pulse_wave()") and battle_v101_src.contains("draw.connect(_pulse_wave_draw_callable)"), "V10.1 blind-wave draw is node-bound and disconnected before rebuild")
	_assert(battle_v101_src.contains("_feedback_bar.visible = false") and battle_v101_src.contains("返回塔图") and battle_v101_src.contains("音乐：开"), "V10.1 question feedback and pause copy do not leak stale spoilers")
	var bounty_v101_src: String = FileAccess.get_file_as_string("res://scripts/scenes/BountyTowerScene.gd")
	_assert(bounty_v101_src.contains("not bool(dq_c[\"done\"])") and bounty_v101_src.contains("get(\"cur\", 0)"), "V10.1 bounty summary prefers unfinished quest and uses current progress")
	var notebook_v101_src: String = FileAccess.get_file_as_string("res://scripts/scenes/NotebookModal.gd")
	_assert(notebook_v101_src.contains("_search_row.visible = filters_visible") and notebook_v101_src.contains("_furi_btn.visible = _codex_mode == \"vocab\"") and notebook_v101_src.contains("存档已保存在本机"), "V10.1 notebook hides filters and internal save path on stats tab")
	var n5_surface: String = str((dm.call("get_vocab_by_id", "v-n5-0015") as Dictionary).get("surface", ""))
	_assert(n5_surface == "足", "V10.1 N5 foot vocabulary keeps Japanese surface only")

	# V11.0 0.5 polish regressions
	var run_map_src: String = FileAccess.get_file_as_string("res://scripts/scenes/RunMapScene.gd")
	_assert(run_map_src.contains('"%s 第%d/%d层"'), "V11.0 RunMapScene header includes 第...层")
	var line_icon_src: String = FileAccess.get_file_as_string("res://scripts/ui/LineIcon.gd")
	_assert(line_icon_src.contains("body_sb.bg_color = col") and line_icon_src.contains("shackle_lw"), "V11.0 LineIcon lock renders solid body with open U shackle")
	var g003: Dictionary = dm.call("get_grammar_by_id", "g-n5-003")
	_assert(str(g003.get("example_zh", "")).ends_with("？") and not str(g003.get("example_zh", "")).contains("?"), "V11.0 grammar example_zh uses full-width question mark")
	var morph_src: String = FileAccess.get_file_as_string("res://scripts/core/Morphology.gd")
	_assert(not morph_src.contains("必须用「せ」!") and not battle_v101_src.contains("一闪!"), "V11.0 Chinese UI strings use full-width exclamation marks")

	# V11.0 Hot Update (Scheme 1a + 2b) unit tests in isolated user:// directory
	var hu: Node = root.get_node_or_null("HotUpdateManager")
	_assert(hu != null, "HotUpdateManager autoload registered")
	if hu != null:
		var hu_test_root: String = "user://hotupdate_unit_test"
		var hu_test_abs: String = ProjectSettings.globalize_path(hu_test_root)
		var orig_root: String = str(hu.get("storage_root"))
		var orig_urls: Array = (hu.get("manifest_urls") as Array).duplicate()
		var test_manifest_urls: Array[String] = ["https://tityneko.cn/sentower/manifest.json", "https://github.com/TiTyBakaNeko/SenTower/releases/latest/download/manifest.json"]
		hu.call("configure_for_test", hu_test_root, test_manifest_urls, 16, "1.1.0")

		# Manifest parsing validation
		var bad_json: Dictionary = hu.call("parse_manifest_json", "{not-json")
		_assert(not bool(bad_json["ok"]), "HotUpdate rejects corrupt manifest JSON")
		var bad_schema: Dictionary = hu.call("parse_manifest_json", JSON.stringify({"schema_version": 99, "app_id": "cn.tityneko.sentower"}))
		_assert(not bool(bad_schema["ok"]), "HotUpdate rejects unsupported schema_version")
		var bad_app: Dictionary = hu.call("parse_manifest_json", JSON.stringify({"schema_version": 1, "app_id": "com.evil.other"}))
		_assert(not bool(bad_app["ok"]), "HotUpdate rejects mismatched app_id")

		# Decision engine: up_to_date / pck_patch / apk_update / force / blacklist / cross-base
		var base_manifest: Dictionary = {
			"schema_version": 1,
			"app_id": "cn.tityneko.sentower",
			"engine_version": "4.8",
			"latest_app_version": "1.1.0",
			"latest_version_code": 16,
			"min_supported_version_code": 15,
			"patch": {
				"version": "1.1.0-p1",
				"patch_code": 1,
				"base_app_version": "1.1.0",
				"base_version_code": 16,
				"size_bytes": 1234,
				"sha256": "abc123",
				"notes": "修复若干词条",
				"urls": ["https://tityneko.cn/sentower/patches/p1.pck", "https://github.com/TiTyBakaNeko/SenTower/releases/latest/download/p1.pck"],
			},
			"apk": {
				"version": "1.1.0",
				"version_code": 16,
				"force": false,
				"size_bytes": 0,
				"sha256": "",
				"notes": "",
				"urls": ["https://tityneko.cn/sentower/apk/app.apk"],
			},
		}
		var ev_patch: Dictionary = hu.call("evaluate_manifest", base_manifest, 16, 0, [])
		_assert(str(ev_patch["status"]) == "pck_patch" and int(ev_patch["target_code"]) == 1, "HotUpdate selects pck_patch for matching base version")
		var ev_same: Dictionary = hu.call("evaluate_manifest", base_manifest, 16, 1, [])
		_assert(str(ev_same["status"]) == "up_to_date", "HotUpdate reports up_to_date when patch already installed")
		var ev_bl: Dictionary = hu.call("evaluate_manifest", base_manifest, 16, 0, [1])
		_assert(str(ev_bl["status"]) == "up_to_date" and str(ev_bl["reason"]) == "patch_blacklisted", "HotUpdate skips blacklisted patch")
		var ev_diff_base: Dictionary = hu.call("evaluate_manifest", base_manifest, 17, 0, [])
		_assert(str(ev_diff_base["status"]) == "up_to_date", "HotUpdate refuses cross-base patch")
		var apk_manifest: Dictionary = base_manifest.duplicate(true)
		(apk_manifest["apk"] as Dictionary)["version_code"] = 17
		(apk_manifest["apk"] as Dictionary)["version"] = "1.2.0"
		var ev_apk: Dictionary = hu.call("evaluate_manifest", apk_manifest, 16, 0, [])
		_assert(str(ev_apk["status"]) == "apk_update" and not bool(ev_apk["force"]), "HotUpdate selects apk_update when newer APK exists")
		var force_manifest: Dictionary = base_manifest.duplicate(true)
		force_manifest["min_supported_version_code"] = 17
		var ev_force: Dictionary = hu.call("evaluate_manifest", force_manifest, 16, 0, [])
		_assert(str(ev_force["status"]) == "apk_update" and bool(ev_force["force"]), "HotUpdate enforces force update below min_supported_version_code")

		# Streaming SHA-256 verification
		var probe_file: String = hu_test_root + "/sha_probe.bin"
		var pf := FileAccess.open(probe_file, FileAccess.WRITE)
		pf.store_string("sentower-hotupdate-sha256-test")
		pf.close()
		var got_sha: String = str(hu.call("compute_file_sha256", probe_file))
		var ctx := HashingContext.new()
		ctx.start(HashingContext.HASH_SHA256)
		ctx.update("sentower-hotupdate-sha256-test".to_utf8_buffer())
		var exp_sha: String = ctx.finish().hex_encode().to_lower()
		_assert(got_sha == exp_sha and got_sha.length() == 64, "HotUpdate streaming SHA-256 matches expected digest")

		# Guard 2: Base version mismatch auto-cleans stale patch
		var stale_pck: String = hu_test_root + "/patches/old_p1.pck"
		var spf := FileAccess.open(stale_pck, FileAccess.WRITE)
		spf.store_string("stale-bytes")
		spf.close()
		var stale_state: Dictionary = {
			"base_version_code": 15,
			"installed_patch_code": 1,
			"installed_patch_version": "1.0.0-p1",
			"installed_patch_file": "old_p1.pck",
			"installed_patch_sha256": "deadbeef",
			"blacklisted_patch_codes": [9],
			"last_check_ts": 0,
			"last_rollback_msg": "",
		}
		hu.call("_save_state", stale_state)
		var base_res: Dictionary = hu.call("boot_verify_and_mount")
		_assert(bool(base_res["cleaned_stale_base"]) and not FileAccess.file_exists(stale_pck) and int(hu.call("get_installed_patch_code")) == 0, "HotUpdate Guard 2 auto-purges stale patch on APK upgrade")

		# Guard 3: Crash-loop guard blacklists & rolls back patch
		var bad_pck: String = hu_test_root + "/patches/bad_p2.pck"
		var bpf := FileAccess.open(bad_pck, FileAccess.WRITE)
		bpf.store_string("bad-patch-bytes")
		bpf.close()
		var bad_state: Dictionary = {
			"base_version_code": 16,
			"installed_patch_code": 2,
			"installed_patch_version": "1.1.0-p2",
			"installed_patch_file": "bad_p2.pck",
			"installed_patch_sha256": str(hu.call("compute_file_sha256", bad_pck)),
			"blacklisted_patch_codes": [],
			"last_check_ts": 0,
			"last_rollback_msg": "",
		}
		hu.call("_save_state", bad_state)
		hu.call("_write_pending_flag", 2, "1.1.0-p2", 1)
		var rb_res: Dictionary = hu.call("boot_verify_and_mount")
		_assert(bool(rb_res["rolled_back"]) and not FileAccess.file_exists(bad_pck) and str(hu.call("get_rollback_notice")).contains("已自动回滚"), "HotUpdate Guard 3 rolls back and blacklists crash-looping patch")
		_assert(bool(hu.call("_is_patch_blacklisted", 2)), "HotUpdate Guard 3 records bad patch in blacklist")

		# Guard 1: Tampered local patch intercepted on boot
		var tamp_pck: String = hu_test_root + "/patches/tamp_p3.pck"
		var tpf := FileAccess.open(tamp_pck, FileAccess.WRITE)
		tpf.store_string("tampered-data")
		tpf.close()
		var tamp_state: Dictionary = {
			"base_version_code": 16,
			"installed_patch_code": 3,
			"installed_patch_version": "1.1.0-p3",
			"installed_patch_file": "tamp_p3.pck",
			"installed_patch_sha256": "0000000000000000000000000000000000000000000000000000000000000000",
			"blacklisted_patch_codes": [],
			"last_check_ts": 0,
			"last_rollback_msg": "",
		}
		hu.call("_save_state", tamp_state)
		var tamp_res: Dictionary = hu.call("boot_verify_and_mount")
		_assert(bool(tamp_res["rolled_back"]) and str(tamp_res["reason"]) == "sha256_mismatch_rollback" and not FileAccess.file_exists(tamp_pck), "HotUpdate Guard 1 intercepts tampered local PCK")

		# Non-Android graceful fallback (never throws FileUriExposedException / never calls file://)
		var fb_res: Dictionary = hu.call("install_downloaded_apk", probe_file, "https://tityneko.cn/sentower/apk/SenTower-v1.2.0.apk")
		_assert(not bool(fb_res["ok"]) and str(fb_res["code"]) == "fallback_browser", "HotUpdate gracefully falls back to browser on non-Android host")

		# V11.1 clean starter save & safe one-time demo save migration tests
		var clean_def: Dictionary = sm.call("default_save")
		_assert(int(clean_def["coins"]) == 50 and int(clean_def["shards"]) == 0, "V11.1 default save has 50 coins and 0 shards")
		_assert((clean_def["wordbook_ids"] as Array).is_empty() and (clean_def["fsrs_cards"] as Dictionary).is_empty(), "V11.1 default save has empty wordbook and empty FSRS cards")
		var clean_inv: Array = clean_def["inventory"] as Array
		_assert(clean_inv.size() == 3, "V11.1 default save has exactly 3 starter items")
		var all_zero_plus: bool = true
		for item in clean_inv:
			var it_d: Dictionary = item as Dictionary
			if int(it_d.get("plus", 0)) != 0 or str(it_d.get("uid", "")) in ["bonus_wp", "bonus_ch"]:
				all_zero_plus = false
		_assert(all_zero_plus, "V11.1 starter gear is strictly +0 basic kit without bonus items")

		sm.set("data", clean_def.duplicate(true))
		sm.call("_ensure_starter_content")
		_assert((sm.get("data") as Dictionary).get("fsrs_cards", {}).is_empty(), "V11.1 _ensure_starter_content no longer seeds demo FSRS cards")

		# Legacy untouched demo save MUST be cleaned automatically while preserving user audio prefs
		var legacy_demo: Dictionary = sm.call("default_save")
		legacy_demo["coins"] = 260
		legacy_demo["shards"] = 120
		legacy_demo["wordbook_ids"] = ["v-n5-0002", "v-n5-0004"]
		legacy_demo["bgm_enabled"] = false
		legacy_demo["inventory"] = (legacy_demo["inventory"] as Array).duplicate(true)
		(legacy_demo["inventory"] as Array).append({"uid": "bonus_wp", "id": "wp_dawn", "slot": "weapon", "name": "朝露太刀·澄", "plus": 1})
		legacy_demo["fsrs_cards"] = {"p01": {"reps": 0, "stability": 1.0, "difficulty": 5.0, "mastery_tier": 1}}
		var cleaned_ok: bool = bool(sm.call("clean_legacy_demo_save_if_needed", legacy_demo))
		_assert(cleaned_ok and int(legacy_demo["coins"]) == 50 and int(legacy_demo["shards"]) == 0 and (legacy_demo["wordbook_ids"] as Array).is_empty() and (legacy_demo["fsrs_cards"] as Dictionary).is_empty() and (legacy_demo["inventory"] as Array).size() == 3 and not bool(legacy_demo["bgm_enabled"]), "V11.1 untouched legacy demo save auto-cleans while preserving preferences")

		# Played save (even 1 answered question) MUST NOT be touched!
		var played_save: Dictionary = sm.call("default_save")
		played_save["coins"] = 260
		played_save["shards"] = 120
		played_save["total_correct"] = 1
		played_save["wordbook_ids"] = ["v-n5-0002", "v-n5-0004"]
		var touched_played: bool = bool(sm.call("clean_legacy_demo_save_if_needed", played_save))
		_assert(not touched_played and int(played_save["coins"]) == 260 and int(played_save["shards"]) == 120 and (played_save["wordbook_ids"] as Array).size() == 2, "V11.1 active save with >=1 answer is strictly protected")

		var played_unit: Dictionary = sm.call("default_save")
		played_unit["coins"] = 260
		played_unit["shards"] = 120
		played_unit["unit_progress"] = {"n5-u01": {"stars": 1, "cleared": true}}
		_assert(not bool(sm.call("clean_legacy_demo_save_if_needed", played_unit)), "V11.1 active save with cleared unit is strictly protected")

		# Static UI / plugin contract checks
		_assert(FileAccess.file_exists(ProjectSettings.globalize_path("res://scripts/ui/HotUpdateModal.gd")), "HotUpdateModal.gd exists")
		_assert(FileAccess.file_exists(ProjectSettings.globalize_path("res://tools/build_patch.py")), "tools/build_patch.py exists")
		_assert(FileAccess.file_exists(ProjectSettings.globalize_path("res://tools/inject_android_installer.py")), "tools/inject_android_installer.py exists")
		_assert(FileAccess.file_exists(ProjectSettings.globalize_path("res://android/plugins/sentower_apk_installer/src/cn/tityneko/sentower/ApkInstallerPlugin.java")), "ApkInstallerPlugin.java exists")

		# V1.1.2 Mobile Performance Anti-Regression Assertions
		_assert(str(ProjectSettings.get_setting("rendering/renderer/rendering_method.mobile")) == "gl_compatibility", "V11.2 mobile renderer is gl_compatibility")
		_assert(str(ProjectSettings.get_setting("rendering/renderer/rendering_method")) == "gl_compatibility", "V11.2 default renderer is gl_compatibility")
		_assert(int(ProjectSettings.get_setting("rendering/textures/canvas_textures/default_texture_filter")) == 1, "V11.2 default texture filter is Linear (no Mipmap overhead)")
		var perf_host := Control.new()
		var ov_test := ThemeFactory.make_paper_grain_overlay(perf_host, 0.025)
		_assert(ov_test is TextureRect and not (ov_test.material is ShaderMaterial) and ov_test.texture != null, "V11.2 paper grain overlay uses cached static ImageTexture with zero ShaderMaterial")
		var bd_test := ThemeFactory.make_tactical_backdrop(perf_host, Color.TRANSPARENT, Color.TRANSPARENT, 0.9)
		_assert(not (bd_test.material is ShaderMaterial), "V11.2 tactical backdrop uses zero ShaderMaterial")
		var ch_host := PanelContainer.new()
		var ch_bg := ThemeFactory.attach_chamfer_bg(ch_host, {"bg": ThemeFactory.CARD_WHITE, "border": ThemeFactory.CARD_BORDER, "chamfer": 24.0})
		_assert(ch_bg is Panel and not (ch_bg.material is ShaderMaterial), "V11.2 attach_chamfer_bg uses native Panel with zero ShaderMaterial")
		ch_host.free()
		perf_host.free()
		var card_sb_p: StyleBoxFlat = ThemeFactory.make_paper_card_style()
		var opt_sb_p: StyleBoxFlat = ThemeFactory.make_paper_option_style()
		_assert(card_sb_p.shadow_size <= 6 and opt_sb_p.shadow_size <= 4, "V11.2 card/option shadow sizes are capped for low mobile overdraw")
		var grain_tex_1: ImageTexture = ThemeFactory.get_paper_grain_texture()
		var grain_tex_2: ImageTexture = ThemeFactory.get_paper_grain_texture()
		_assert(grain_tex_1 != null and grain_tex_1 == grain_tex_2 and grain_tex_1.get_width() == 128, "V11.2 paper grain texture is 128x128 singleton cached")
		var ms_p_script: GDScript = load("res://scripts/ui/MobileShell.gd") as GDScript
		var petal_1: ImageTexture = ms_p_script.call("get_petal_texture") as ImageTexture
		var petal_2: ImageTexture = ms_p_script.call("get_petal_texture") as ImageTexture
		_assert(petal_1 != null and petal_1 == petal_2, "V11.2 sakura petal texture is singleton cached")
		var sa_node: Node = root.get_node("SynthAudio")
		var wav_ok_1: AudioStreamWAV = sa_node.call("get_or_build_wav", "combo_0_f") as AudioStreamWAV
		var wav_ok_2: AudioStreamWAV = sa_node.call("get_or_build_wav", "combo_0_f") as AudioStreamWAV
		_assert(wav_ok_1 != null and wav_ok_1 == wav_ok_2 and wav_ok_1.format == AudioStreamWAV.FORMAT_16_BITS, "V11.2 SynthAudio caches pre-synthesized 16-bit AudioStreamWAV")
		var sa_src_p: String = FileAccess.get_file_as_string("res://scripts/core/SynthAudio.gd")
		_assert(not sa_src_p.contains("AudioStreamGenerator.new()"), "V11.2 SynthAudio no longer uses real-time AudioStreamGenerator")
		var t_src_p: String = FileAccess.get_file_as_string("res://scripts/scenes/TitleScene.gd")
		_assert(not t_src_p.contains("_title_box.offset_top = _title_base_y + sin"), "V11.2 TitleScene _process mutates position.y instead of layout offsets")
		var bt_src_p: String = FileAccess.get_file_as_string("res://scripts/scenes/DungeonBattleScene.gd")
		_assert(bt_src_p.contains("_last_voice_playing_state") and bt_src_p.contains("_atb_redraw_acc") and bt_src_p.contains("_fx_redraw_acc"), "V11.2 DungeonBattleScene caches label states and throttles redraws")
		var rm_src_p: String = FileAccess.get_file_as_string("res://scripts/scenes/RunMapScene.gd")
		_assert(rm_src_p.contains("_redraw_acc") and rm_src_p.contains("not overlay_open"), "V11.2 RunMapScene throttles redraws and skips when overlay is visible")
		var nb_src_p: String = FileAccess.get_file_as_string("res://scripts/scenes/NotebookModal.gd")
		_assert(nb_src_p.contains("PAGE_SIZE") and nb_src_p.contains("_append_pager"), "V11.2 NotebookModal paginates long lists")

		# V1.1.3 Touch Scroll + Font Rasterization + Bounty Card + Texture Size + FPS Toggle Assertions
		var tmp_card_v113 := ThemeFactory.make_paper_card()
		_assert(tmp_card_v113.mouse_filter == Control.MOUSE_FILTER_PASS, "V11.3 make_paper_card defaults to MOUSE_FILTER_PASS")
		tmp_card_v113.free()

		# All 13 ScrollContainers (12 existing + CampaignMapScene cards_scroll) must wire setup_touch_scroll
		var scroll_files: Array[String] = [
			"res://scripts/scenes/BountyTowerScene.gd",
			"res://scripts/scenes/CampaignMapScene.gd",
			"res://scripts/scenes/HeroGearScene.gd",
			"res://scripts/scenes/NotebookModal.gd",
			"res://scripts/scenes/RunMapScene.gd",
			"res://scripts/scenes/SyntaxStage.gd",
			"res://scripts/scenes/WorldMapScene.gd",
			"res://scripts/ui/HotUpdateModal.gd",
			"res://scripts/ui/UnitPreviewModal.gd",
		]
		var total_scrolls: int = 0
		var total_wired: int = 0
		for sf in scroll_files:
			var s_txt: String = FileAccess.get_file_as_string(sf)
			var n_sc: int = s_txt.count("ScrollContainer.new()")
			var n_wire: int = s_txt.count("setup_touch_scroll(")
			total_scrolls += n_sc
			total_wired += n_wire
			_assert(n_sc > 0 and n_wire >= n_sc, "V11.3 %s wires all ScrollContainers (%d/%d)" % [sf.get_file(), n_wire, n_sc])
		_assert(total_scrolls == 13 and total_wired == 13, "V11.3 all 13 ScrollContainers wired with setup_touch_scroll (got %d/%d)" % [total_wired, total_scrolls])

		# All 5 fonts must disable subpixel positioning and use light hinting
		for fimp in [
			"res://assets/fonts/NotoSansSC-Bold.otf.import",
			"res://assets/fonts/NotoSansSC-Medium.otf.import",
			"res://assets/fonts/BIZ-UDGothicB.ttc.import",
			"res://assets/fonts/BIZ-UDGothicR.ttc.import",
			"res://assets/fonts/YouSheBiaoTiHei.ttf.import",
		]:
			var fi_txt: String = FileAccess.get_file_as_string(fimp)
			_assert(fi_txt.contains("subpixel_positioning=0") and fi_txt.contains("hinting=1"), "V11.3 font import disables subpixel rasterization: " + fimp.get_file())

		# BountyTowerScene must have zero CLIP_CHILDREN_AND_DRAW and no large shadow
		var bts_txt: String = FileAccess.get_file_as_string("res://scripts/scenes/BountyTowerScene.gd")
		_assert(not bts_txt.contains("CLIP_CHILDREN_AND_DRAW"), "V11.3 BountyTowerScene removes CLIP_CHILDREN_AND_DRAW offscreen pass")
		_assert(not bts_txt.contains(", 20, 8.0") and bts_txt.contains("_RoundedCornerMask"), "V11.3 BountyTowerScene uses zero-pass rounded corner mask with compact shadow")

		# v9 background & cutout resolutions capped properly; bg VRAM compression preserved
		for bg_nm in ["bg_battle_paper", "bg_bounty_daily_paper", "bg_bounty_endless_paper", "bg_hub_paper", "bg_run_map_paper", "bg_title_paper"]:
			var bg_p: String = ProjectSettings.globalize_path("res://assets/v9/%s.png" % bg_nm)
			var bg_img := Image.load_from_file(bg_p)
			_assert(bg_img != null and bg_img.get_width() <= 1080 and bg_img.get_height() <= 1920, "V11.3 bg <= 1080x1920: %s (%dx%d)" % [bg_nm, bg_img.get_width() if bg_img != null else -1, bg_img.get_height() if bg_img != null else -1])
			var bg_imp: String = FileAccess.get_file_as_string("res://assets/v9/%s.png.import" % bg_nm)
			_assert(bg_imp.contains("compress/mode=2"), "V11.3 bg preserves VRAM compress/mode=2: " + bg_nm)
		for sp_rel in [
			"characters/hero_flash_paper", "characters/hero_frost_paper", "characters/hero_revenge_paper", "characters/hero_sakura_paper",
			"enemies/enemy_fox_paper", "enemies/enemy_samurai_paper", "enemies/enemy_syntax_paper", "enemies/enemy_wisp_paper",
		]:
			var sp_p: String = ProjectSettings.globalize_path("res://assets/v9/%s.png" % sp_rel)
			var sp_img := Image.load_from_file(sp_p)
			_assert(sp_img != null and sp_img.get_width() <= 768 and sp_img.get_height() <= 768 and sp_img.get_pixel(0, 0).a < 0.05, "V11.3 cutout <= 768x768 with clean alpha: " + sp_rel)

		# TouchScrollHelper unit tests (recursive sanitize, dynamic child hook, deadzone, drag, kinetic fling, sleep)
		var ts_sc := ScrollContainer.new()
		ts_sc.position = Vector2.ZERO
		ts_sc.size = Vector2(540, 400)
		var ts_vb := VBoxContainer.new()
		ts_vb.custom_minimum_size = Vector2(540, 1800)
		var ts_card := PanelContainer.new()
		ts_card.mouse_filter = Control.MOUSE_FILTER_STOP
		var ts_btn := Button.new()
		ts_btn.mouse_filter = Control.MOUSE_FILTER_STOP
		var ts_lbl := Label.new()
		ts_lbl.mouse_filter = Control.MOUSE_FILTER_STOP
		var ts_ign_panel := PanelContainer.new()
		ts_ign_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ts_card.add_child(ts_btn)
		ts_card.add_child(ts_lbl)
		ts_vb.add_child(ts_card)
		ts_vb.add_child(ts_ign_panel)
		ts_sc.add_child(ts_vb)
		root.add_child(ts_sc)
		var ts_helper: TouchScrollHelper = ThemeFactory.setup_touch_scroll(ts_sc)
		_assert(ts_helper != null, "V11.3 setup_touch_scroll attaches TouchScrollHelper")
		_assert(ts_sc.scroll_deadzone == 18 and not ts_sc.follow_focus, "V11.3 ScrollContainer sets scroll_deadzone=18 and follow_focus=false")
		_assert(ts_card.mouse_filter == Control.MOUSE_FILTER_PASS and ts_btn.mouse_filter == Control.MOUSE_FILTER_PASS, "V11.3 sanitize sets STOP PanelContainer/Button to MOUSE_FILTER_PASS")
		_assert(ts_lbl.mouse_filter == Control.MOUSE_FILTER_IGNORE, "V11.3 sanitize sets display Label to MOUSE_FILTER_IGNORE")
		_assert(ts_ign_panel.mouse_filter == Control.MOUSE_FILTER_IGNORE, "V11.3 sanitize preserves explicit MOUSE_FILTER_IGNORE")
		_assert(not ts_helper.is_processing(), "V11.3 TouchScrollHelper sleeps (set_process(false)) when idle")

		# Dynamic child_entered_tree test
		var dyn_btn := Button.new()
		dyn_btn.mouse_filter = Control.MOUSE_FILTER_STOP
		var dyn_tex := TextureRect.new()
		dyn_tex.mouse_filter = Control.MOUSE_FILTER_STOP
		var dyn_wrap := PanelContainer.new()
		dyn_wrap.mouse_filter = Control.MOUSE_FILTER_STOP
		dyn_wrap.add_child(dyn_btn)
		dyn_wrap.add_child(dyn_tex)
		ts_vb.add_child(dyn_wrap)
		_assert(dyn_wrap.mouse_filter == Control.MOUSE_FILTER_PASS and dyn_btn.mouse_filter == Control.MOUSE_FILTER_PASS and dyn_tex.mouse_filter == Control.MOUSE_FILTER_IGNORE, "V11.3 dynamic child_entered_tree auto-sanitizes newly added nodes")

		# Force scrollbar range so drag & fling execute deterministically in headless mode
		var ts_vbar: VScrollBar = ts_sc.get_v_scroll_bar()
		ts_vbar.min_value = 0.0
		ts_vbar.max_value = 1800.0
		ts_vbar.page = 400.0

		var ev_down := InputEventScreenTouch.new()
		ev_down.index = 0
		ev_down.pressed = true
		ev_down.position = Vector2(200, 300)
		ts_helper.handle_touch_event(ev_down, 100000, true)

		var ev_small := InputEventScreenDrag.new()
		ev_small.index = 0
		ev_small.position = Vector2(200, 290) # only 10px < 18px deadzone
		var small_consumed: bool = ts_helper.handle_touch_event(ev_small, 116000, true)
		_assert(not small_consumed and not ts_helper.is_dragging() and ts_sc.scroll_vertical == 0, "V11.3 drag under 18px deadzone does not enter scroll")

		var ev_start_drag := InputEventScreenDrag.new()
		ev_start_drag.index = 0
		ev_start_drag.position = Vector2(200, 275) # 25px >= 18px deadzone
		var start_consumed: bool = ts_helper.handle_touch_event(ev_start_drag, 132000, true)
		_assert(start_consumed and ts_helper.is_dragging(), "V11.3 drag beyond 18px enters scroll mode")

		var ev_drag_1 := InputEventScreenDrag.new()
		ev_drag_1.index = 0
		ev_drag_1.position = Vector2(200, 195) # dy = +80px over 16ms -> fast upward flick
		ts_helper.handle_touch_event(ev_drag_1, 148000, true)
		_assert(ts_sc.scroll_vertical > 0, "V11.3 touch drag drives scroll_vertical (%d)" % ts_sc.scroll_vertical)

		var ev_up := InputEventScreenTouch.new()
		ev_up.index = 0
		ev_up.pressed = false
		ev_up.position = Vector2(200, 195)
		var up_consumed: bool = ts_helper.handle_touch_event(ev_up, 152000, true)
		_assert(up_consumed and ts_helper.is_fling_active(), "V11.3 lifting after fast drag suppresses tap and starts kinetic fling")
		var v_before: float = absf(ts_helper.get_velocity())
		var sc_before: int = ts_sc.scroll_vertical
		ts_helper.step_fling(0.016)
		var v_after: float = absf(ts_helper.get_velocity())
		_assert(v_after < v_before and ts_sc.scroll_vertical >= sc_before, "V11.3 fling decays exponentially and advances scroll_vertical")
		for _fi in range(120):
			ts_helper.step_fling(0.016)
		_assert(not ts_helper.is_fling_active() and not ts_helper.is_processing(), "V11.3 fling sleeps back to set_process(false) once stopped")
		root.remove_child(ts_sc)
		ts_sc.free()

		# FPS diagnostic toggle defaults OFF and syncs with SceneTransition
		var fps_def: Dictionary = sm.call("default_save")
		_assert(not bool(fps_def.get("show_fps", true)), "V11.3 show_fps defaults to false")
		var st_node: Node = root.get_node("SceneTransition")
		sm.call("set_show_fps", false)
		_assert(not bool(st_node.call("is_fps_overlay_enabled")) and not st_node.is_processing(), "V11.3 FPS overlay sleeps when disabled")
		sm.call("set_show_fps", true)
		_assert(bool(st_node.call("is_fps_overlay_enabled")) and st_node.is_processing(), "V11.3 FPS overlay enables when toggled ON")
		sm.call("set_show_fps", false)
		_assert(not bool(st_node.call("is_fps_overlay_enabled")), "V11.3 FPS overlay toggles back OFF")
		var ep_txt: String = FileAccess.get_file_as_string("res://export_presets.cfg")
		_assert(ep_txt.contains("version/code=22") and ep_txt.contains('version/name="1.2.0"') and ep_txt.contains("build/SenTower-v1.2.0.apk"), "V12.0 export_presets.cfg configured for v1.2.0 / 22")
		_assert(int(hu.get("APP_VERSION_CODE")) == 22 and str(hu.get("APP_VERSION_NAME")) == "1.2.0", "V12.0 HotUpdateManager bumped to 1.2.0 / 22")

		# V11.3 idle perf pass: LineIcon bounded SDF cache, VoicePlayer zero idle TTS poll, idle autoload sleep
		LineIcon.clear_cache()
		var all_icons: Array[String] = [
			"home", "campaign", "tower", "swords", "challenge", "gear", "bag",
			"settings", "codex", "book", "gem", "shard", "shield", "heart",
			"speaker", "audio", "star", "pause", "bolt", "spark", "lock",
			"check", "back", "close", "chevron_down", "campfire", "shop",
			"hanko", "skull", "boss", "event", "question", "map", "compass",
		]
		var all_non_empty: bool = true
		var has_transparent_bg: bool = true
		for ic_name in all_icons:
			var canon: String = LineIcon.canonical_icon_name(ic_name)
			var img_t: Image = LineIcon._rasterize_icon(canon, 64, 0.08, true, 32.0)
			if img_t == null or img_t.get_width() != 64 or img_t.get_height() != 64:
				all_non_empty = false
			else:
				if img_t.get_pixel(0, 0).a > 0.01:
					has_transparent_bg = false
				var any_opaque: bool = false
				for py in range(0, 64, 2):
					for px in range(0, 64, 2):
						if img_t.get_pixel(px, py).a > 0.1:
							any_opaque = true
							break
					if any_opaque:
						break
				if not any_opaque:
					all_non_empty = false
		_assert(all_non_empty and has_transparent_bg, "V11.3 LineIcon SDF rasterizes all icons with transparent corners")
		var ic_t1: ImageTexture = LineIcon._get_or_build_texture("campaign|42|30|0", "campaign", 42, 0.075, false)
		var ic_t2: ImageTexture = LineIcon._get_or_build_texture("campaign|42|30|0", "campaign", 42, 0.075, false)
		_assert(ic_t1 != null and ic_t1 == ic_t2 and LineIcon.get_cache_hits() >= 1 and LineIcon.get_cache_misses() == 1, "V11.3 LineIcon reuses cached ImageTexture on identical key")
		for _li in range(80):
			LineIcon._get_or_build_texture("star|%d|30|0" % (16 + _li), "star", mini(128, 16 + _li), 0.075, false)
		_assert(LineIcon.get_cache_size() <= LineIcon.MAX_CACHE_ENTRIES, "V11.3 LineIcon cache bounded to MAX_CACHE_ENTRIES (%d <= %d)" % [LineIcon.get_cache_size(), LineIcon.MAX_CACHE_ENTRIES])
		LineIcon.clear_cache()

		var vp_idle: Node = root.get_node("VoicePlayer")
		vp_idle.call("stop")
		vp_idle.call("reset_tts_query_count")
		_assert(not vp_idle.is_processing(), "V11.3 VoicePlayer sleeps when idle")
		_assert(not bool(vp_idle.call("is_playing")) and int(vp_idle.call("get_tts_query_count")) == 0, "V11.3 VoicePlayer makes zero TTS queries while idle")
		vp_idle.set("_tts_active", true)
		vp_idle.set("_tts_active_utterance_id", 42)
		vp_idle.set("_tts_start_grace", 0.35)
		vp_idle.set("_tts_timeout_left", 5.0)
		vp_idle.set_process(true)
		vp_idle.call("_finish_tts_for_id", 41)
		_assert(bool(vp_idle.call("is_tts_active")), "V11.3 VoicePlayer ignores stale TTS utterance callback")
		vp_idle.call("_finish_tts_for_id", 42)
		_assert(not bool(vp_idle.call("is_tts_active")) and not vp_idle.is_processing(), "V11.3 VoicePlayer sleeps after matching TTS end callback")
		vp_idle.set("_tts_active", true)
		vp_idle.set("_tts_active_utterance_id", 43)
		vp_idle.set("_tts_timeout_left", 0.05)
		vp_idle.set_process(true)
		vp_idle.call("_process", 0.1)
		_assert(not bool(vp_idle.call("is_tts_active")) and not vp_idle.is_processing(), "V11.3 VoicePlayer timeout guard recovers and sleeps")

		var hu_idle: Node = root.get_node("HotUpdateManager")
		var mp_idle: Node = root.get_node("MusicPlayer")
		hu_idle.call("cancel_download")
		_assert(not hu_idle.is_processing(), "V11.3 HotUpdateManager sleeps when not downloading")
		mp_idle.call("unduck_for_voice", 0.05)
		_assert(not mp_idle.is_processing(), "V11.3 MusicPlayer sleeps when not ducked")
		mp_idle.call("duck_for_voice", 0.3)
		_assert(mp_idle.is_processing(), "V11.3 MusicPlayer wakes on duck_for_voice")
		mp_idle.call("unduck_for_voice", 0.05)
		_assert(not mp_idle.is_processing(), "V11.3 MusicPlayer sleeps again after unduck_for_voice")
		sm.call("_mark_dirty")
		_assert(sm.is_processing(), "V11.3 SaveManager wakes when marked dirty")
		sm.call("flush_save")
		_assert(not sm.is_processing(), "V11.3 SaveManager sleeps after flush_save")

		# Clean up test directory and restore original config
		for sub in ["/patches", "/apk", ""]:
			var sdir: String = hu_test_abs + sub
			var da := DirAccess.open(sdir)
			if da != null:
				da.list_dir_begin()
				var fn := da.get_next()
				while fn != "":
					if not da.current_is_dir():
						DirAccess.remove_absolute(sdir.path_join(fn))
					fn = da.get_next()
				da.list_dir_end()
			DirAccess.remove_absolute(sdir)
		var restore_urls: Array[String] = []
		for u in orig_urls:
			restore_urls.append(str(u))
		hu.call("configure_for_test", orig_root, restore_urls, -1, "")

	DirAccess.remove_absolute(v7_abs)
	DirAccess.remove_absolute(v7_bak_abs)
	DirAccess.remove_absolute(v7_corrupt_abs)

	# Restore original save data untouched
	sm.set("data", orig_save_data)
	sm.call("save")

	print("TEST SUMMARY: %d passed, %d failed" % [_passed, _failed])
	if _failed == 0:
		print("ALL TESTS PASSED")
		quit(0)
	else:
		quit(1)
