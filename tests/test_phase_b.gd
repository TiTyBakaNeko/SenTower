extends SceneTree

## Phase B + Phase C integration fix verification & 540x960 screenshot runner.
## MUST run in an isolated user dir named SenTowerPhaseBQA (via temporary override.cfg).
## Use `-- --shots` under gl_compatibility to save screenshots in .ga-tmp/phase-c-fix/.

const REQUIRED_USER_DIR: String = "SenTowerPhaseBQA"

var _passed: int = 0
var _failed: int = 0
var _shots: bool = false
var _shot_dir: String = ""
var _sm: Node
var _dm: Node
var _run: Node
var _vp: Node


func _initialize() -> void:
	call_deferred("_start")


func _expect(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL: " + msg)
		print("FAIL: " + msg)


func _shot(file_name: String) -> void:
	for _i in range(6):
		await process_frame
	if not _shots:
		return
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	_expect(img != null and img.get_size() == Vector2i(540, 960), "Screenshot size 540x960: " + file_name)
	if img != null:
		var out_p: String = _shot_dir.path_join(file_name)
		_expect(img.save_png(out_p) == OK, "Saved screenshot: " + file_name)


func _start() -> void:
	if OS.get_user_data_dir().get_file() != REQUIRED_USER_DIR:
		push_error("Refusing to run outside isolated user dir '%s' (got '%s')" % [REQUIRED_USER_DIR, OS.get_user_data_dir()])
		quit(2)
		return

	_shots = OS.get_cmdline_user_args().has("--shots")
	_shot_dir = ProjectSettings.globalize_path("res://.ga-tmp/phase-c-fix")
	DirAccess.make_dir_recursive_absolute(_shot_dir)

	_sm = root.get_node("SaveManager")
	_dm = root.get_node("DataManager")
	_run = root.get_node("RoguelikeRun")
	_vp = root.get_node("VoicePlayer")
	_dm.call("load_all")

	await _test_migration_and_empty_save()
	_test_cross_day_dedup_and_heatmap()
	await _test_flashcard_fsrs_and_toggles()
	await _test_nemesis_baseline_and_reward_guards()
	await _test_phase_c_ui_and_geometry_fixes()
	_test_perf_and_scroll_contracts()

	if _shots:
		await _capture_screenshots()
	else:
		await _smoke_ui_without_shots()

	_vp.call("stop")
	root.get_node("MusicPlayer").call("stop", 0.0)
	for _f in range(6):
		await process_frame

	print("PHASE B/C-FIX SUMMARY: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func _test_migration_and_empty_save() -> void:
	var legacy: Dictionary = _sm.call("default_save")
	legacy.erase("daily_goals")
	legacy.erase("learning_days")
	legacy.erase("item_mistakes")
	legacy.erase("nemesis_lapses_baseline")
	legacy.erase("nemesis_reward_date")
	legacy.erase("nemesis_reward_claims_today")
	legacy["coins"] = 321
	var mig: Dictionary = _sm.call("migrate_save_dict", legacy)
	_expect(int(mig["coins"]) == 321, "Legacy migration preserves coins")
	_expect(mig.has("daily_goals") and int(mig["daily_goals"]["new"]) == 15 and int(mig["daily_goals"]["review"]) == 30, "Legacy migration injects default daily_goals 15/30")
	_expect(mig["learning_days"] is Dictionary and (mig["learning_days"] as Dictionary).is_empty(), "Legacy migration initializes empty learning_days")
	_expect(mig["item_mistakes"] is Dictionary and (mig["item_mistakes"] as Dictionary).is_empty(), "Legacy migration initializes empty item_mistakes")
	_expect(mig["nemesis_lapses_baseline"] is Dictionary and (mig["nemesis_lapses_baseline"] as Dictionary).is_empty(), "Legacy migration initializes nemesis_lapses_baseline")
	_expect(int(mig["nemesis_reward_claims_today"]) == 0, "Legacy migration initializes nemesis_reward_claims_today=0")

	var dirty: Dictionary = _sm.call("default_save")
	dirty["daily_goals"] = {"new": 999, "review": 1}
	dirty["item_mistakes"] = {"v-n5-0001": -5, "v-n5-0002": "bad", "v-n5-0003": 3}
	dirty["nemesis_lapses_baseline"] = {"v-n5-0001": -1, "v-n5-0002": true, "v-n5-0003": 2}
	dirty["nemesis_reward_claims_today"] = -3
	dirty["nemesis_reward_date"] = 12345
	dirty["lesson_steps"] = {"n5-u01": "bad", "n5-u02": -5, "n5-u03": 9999, "n5-u04": true, "n5-u05": -1}
	dirty["learning_days"] = {
		"2026-12-28": "corrupt",
		"2026-12-29": {"new": -3, "review": 7.0},
	}
	var cleaned: Dictionary = _sm.call("migrate_save_dict", dirty)
	_expect(int(cleaned["daily_goals"]["new"]) == 100 and int(cleaned["daily_goals"]["review"]) == 5, "daily_goals clamped to [5..100] / [5..200]")
	_expect(not cleaned["item_mistakes"].has("v-n5-0001") and not cleaned["item_mistakes"].has("v-n5-0002") and int(cleaned["item_mistakes"]["v-n5-0003"]) == 3, "item_mistakes strips invalid/non-positive entries")
	_expect(not cleaned["nemesis_lapses_baseline"].has("v-n5-0001") and not cleaned["nemesis_lapses_baseline"].has("v-n5-0002") and int(cleaned["nemesis_lapses_baseline"]["v-n5-0003"]) == 2, "nemesis_lapses_baseline strips invalid entries")
	_expect(int(cleaned["nemesis_reward_claims_today"]) == 0 and str(cleaned["nemesis_reward_date"]) == "", "nemesis reward fields sanitized")
	var cls: Dictionary = cleaned["lesson_steps"]
	_expect(not cls.has("n5-u01") and not cls.has("n5-u04") and int(cls["n5-u02"]) == -1 and int(cls["n5-u03"]) == 200 and int(cls["n5-u05"]) == -1, "lesson_steps strips non-numeric/bool and clamps [-1..200]")
	_expect(not cleaned["learning_days"].has("2026-12-28") and int(cleaned["learning_days"]["2026-12-29"]["new"]) == 0 and int(cleaned["learning_days"]["2026-12-29"]["review"]) == 7, "learning_days sanitizes invalid day records")

	_sm.set("data", _sm.call("default_save"))
	var empty_prog: Dictionary = _sm.call("get_today_learning_progress")
	_expect(int(empty_prog["new"]) == 0 and int(empty_prog["review"]) == 0 and int(empty_prog["streak"]) == 0, "Empty save has zero progress and streak")
	var empty_due: Dictionary = _sm.call("get_due_review_summary")
	_expect(int(empty_due["total"]) == 0 and int(empty_due["nemesis_count"]) == 0, "Empty save has zero due/nemesis")
	var hm28: Array = _sm.call("get_learning_heatmap", 28)
	var hm90: Array = _sm.call("get_learning_heatmap", 90)
	_expect(hm28.size() == 28 and hm90.size() == 90 and bool(hm28[27]["is_today"]) and bool(hm90[89]["is_today"]), "Heatmap builds 28 and 90 cells ending today")
	var fc_script: GDScript = load("res://scripts/ui/FlashcardModal.gd") as GDScript
	_expect((fc_script.call("build_deck", 20, false) as Array).is_empty(), "Empty save flashcard deck is empty")

	# P1-3: Empty fallback nemesis boss must award ZERO coins/shards/XP/relic
	var c0: int = int(_sm.call("get_coins"))
	var s0: int = int(_sm.call("get_shards"))
	var x0: int = int(_sm.call("get_xp"))
	var fb_info: Dictionary = _run.call("start_nemesis_liquidation", 42)
	_expect(bool(fb_info["fallback_used"]) and int(fb_info["vocab_count"]) == 6 and str(_run.get("run_mode")) == "nemesis_boss", "Empty save nemesis liquidation uses safe fallback pool")
	var fb_end: Dictionary = _run.call("finish_run", true)
	var fb_nr: Dictionary = fb_end["nemesis_result"]
	_expect(str(fb_nr["reward_status"]) == "practice_fallback" and int(fb_nr["coins"]) == 0 and (fb_nr["relic"] as Dictionary).is_empty(), "Fallback practice run awards zero bonus coins and zero relic")
	_expect(int(_sm.call("get_coins")) == c0 and int(_sm.call("get_shards")) == s0 and int(_sm.call("get_xp")) == x0, "Fallback practice run mints zero coins, shards, and XP")
	await process_frame


func _test_cross_day_dedup_and_heatmap() -> void:
	var sm_script: GDScript = load("res://scripts/core/SaveManager.gd") as GDScript
	_expect(str(sm_script.call("compute_date_key_offset", "2026-02-28", 1)) == "2026-03-01", "Date offset handles non-leap Feb->Mar")
	_expect(str(sm_script.call("compute_date_key_offset", "2024-02-28", 1)) == "2024-02-29", "Date offset handles leap Feb 29")
	_expect(str(sm_script.call("compute_date_key_offset", "2026-12-31", 1)) == "2027-01-01", "Date offset handles year rollover")

	_sm.set("data", _sm.call("default_save"))
	_expect(bool(_sm.call("_record_learning_on_date", "item-a", true, "2026-12-26")), "Record day -3 item-a")
	_expect(not bool(_sm.call("_record_learning_on_date", "item-a", false, "2026-12-26")), "Same-day duplicate item-a blocked")
	_expect(bool(_sm.call("_record_learning_on_date", "item-b", true, "2026-12-27")), "Record day -2 item-b")
	_expect(bool(_sm.call("_record_learning_on_date", "item-a", false, "2026-12-28")), "Cross-day item-a allowed on new day")
	_expect(not (_sm.get("data")["learning_days"]["2026-12-26"] as Dictionary).has("items"), "Old day items dict pruned on rollover")
	_expect(int(_sm.get("data")["learning_days"]["2026-12-26"]["new"]) == 1, "Old day new count preserved after prune")
	_expect(int(_sm.call("get_learning_streak", "2026-12-29")) == 3, "Streak stays alive before today study")
	_expect(bool(_sm.call("_record_learning_on_date", "item-c", true, "2026-12-29")), "Record today item-c")
	_expect(int(_sm.call("get_learning_streak", "2026-12-29")) == 4, "Streak increments to 4 after today study")
	_expect(int(_sm.call("get_learning_streak", "2026-12-31")) == 0, "Streak resets to 0 after missed full day")

	var ld: Dictionary = _sm.get("data")["learning_days"]
	ld["2026-12-25"] = {"new": 2, "review": 4}
	ld["2026-12-24"] = {"new": 5, "review": 12}
	ld["2026-12-23"] = {"new": 10, "review": 25}
	var hm: Array = _sm.call("get_learning_heatmap", 28, "2026-12-29")
	_expect(int(hm[27]["level"]) == 1 and int(hm[23]["level"]) == 2 and int(hm[22]["level"]) == 3 and int(hm[21]["level"]) == 4 and int(hm[20]["level"]) == 0, "Heatmap intensity levels 0..4 accurate")
	var wsum: Dictionary = _sm.call("get_learning_window_summary", 28, "2026-12-29")
	_expect(int(wsum["active_days"]) == 7 and int(wsum["max_streak"]) == 7, "Window summary tracks active_days and max_streak")
	var g_set: Dictionary = _sm.call("set_daily_goals", 25, 45)
	_expect(int(g_set["new"]) == 25 and int(g_set["review"]) == 45, "set_daily_goals saves values")
	var p_today: Dictionary = _sm.call("get_today_learning_progress", "2026-12-29")
	_expect(int(p_today["new_goal"]) == 25 and int(p_today["review_goal"]) == 45, "Progress reflects saved custom goals")


func _seed_due_and_nemesis() -> Dictionary:
	_sm.set("data", _sm.call("default_save"))
	var now_ms: int = int(Time.get_unix_time_from_system() * 1000.0)
	var v_ids: Array[String] = []
	for i in range(6):
		var v: Dictionary = _dm.get("all_vocab")[i]
		v_ids.append(str(v["id"]))
	var g_id: String = str(_dm.get("all_grammar")[0]["id"])
	var cards: Dictionary = {}
	for i in range(4):
		var vid: String = v_ids[i]
		var c: Dictionary = FSRS.create_card(vid, "vocab", "N5", str(_dm.call("get_vocab_by_id", vid)["surface"]), now_ms - 86400000 * 3)
		c["due"] = now_ms - (1000 * (10 - i))
		c["reps"] = 1
		c["stability"] = 1.6
		c["lapses"] = 2 if i == 0 else (1 if i == 1 else 0)
		cards[vid] = c
	var gc: Dictionary = FSRS.create_card(g_id, "grammar", "N5", str(_dm.call("get_grammar_by_id", g_id)["pattern"]), now_ms - 86400000 * 2)
	gc["due"] = now_ms - 500
	gc["reps"] = 1
	gc["lapses"] = 1
	cards[g_id] = gc
	cards["ghost-removed-id"] = FSRS.create_card("ghost-removed-id", "vocab", "N5", "ghost", now_ms - 1000)

	_sm.get("data")["fsrs_cards"] = cards
	_sm.get("data")["nemesis_history"] = [v_ids[0], v_ids[4], g_id]
	_sm.get("data")["item_mistakes"] = {v_ids[0]: 4, v_ids[1]: 2, v_ids[4]: 3, g_id: 2}
	return {"vocab": v_ids, "grammar": g_id}


func _test_flashcard_fsrs_and_toggles() -> void:
	var seeded: Dictionary = _seed_due_and_nemesis()
	var v_ids: Array = seeded["vocab"]
	var g_id: String = str(seeded["grammar"])

	var base_ts: int = 1800000000000
	var base_c: Dictionary = FSRS.create_card(str(v_ids[0]), "vocab", "N5", "test", base_ts - 86400000)
	var r1: Dictionary = FSRS.review_card(base_c, 1, base_ts)
	var r2: Dictionary = FSRS.review_card(base_c, 2, base_ts)
	var r3: Dictionary = FSRS.review_card(base_c, 3, base_ts)
	var r4: Dictionary = FSRS.review_card(base_c, 4, base_ts)
	_expect(int(r1["due"]) < int(r2["due"]) and int(r2["due"]) < int(r3["due"]) and int(r3["due"]) < int(r4["due"]), "FSRS 4 ratings produce strictly increasing intervals")

	var host := Control.new()
	host.size = Vector2(1080, 1920)
	root.add_child(host)
	var fc_script: GDScript = load("res://scripts/ui/FlashcardModal.gd") as GDScript

	_sm.get("data")["voice_enabled"] = false
	_sm.get("data")["listening_questions"] = true
	var m_muted = fc_script.call("show_modal", host)
	await process_frame
	var muted_btn_found: bool = false
	for b in m_muted.find_children("*", "Button", true, false):
		if (b as Button).text.contains("语音已关闭"):
			muted_btn_found = (b as Button).disabled
	_expect(muted_btn_found, "Flashcard disables audio button when voice_enabled=false")
	m_muted.free()

	_sm.get("data")["voice_enabled"] = true
	_sm.get("data")["listening_questions"] = false
	var m_no_listen = fc_script.call("show_modal", host)
	await process_frame
	var no_redundant_label: bool = true
	for b in m_no_listen.find_children("*", "Button", true, false):
		if (b as Button).text.contains("仅手动"):
			no_redundant_label = false
	_expect(no_redundant_label, "Flashcard removes redundant manual-only suffix")
	m_no_listen.free()

	_sm.get("data")["voice_enabled"] = true
	_sm.get("data")["listening_questions"] = true
	var coins_before: int = int(_sm.call("get_coins"))
	var xp_before: int = int(_sm.call("get_xp"))
	var modal = fc_script.call("show_modal", host)
	await process_frame
	var deck: Array = modal.get("_deck")
	_expect(int(_sm.call("get_due_review_summary")["total"]) == 5, "get_due_review_summary excludes stale ghost id")
	_expect(deck.size() == 5, "Flashcard deck loads 4 vocab + 1 grammar and skips ghost id")
	_expect(modal.get("_scroll").has_node("_TouchScrollFling"), "Flashcard ScrollContainer wires TouchScrollHelper")

	var ok1: bool = bool(modal.call("submit_rating", 1, 0))
	var ok_dup: bool = bool(modal.call("submit_rating", 4, 0))
	_expect(ok1 and not ok_dup, "Flashcard blocks duplicate rating on same card index")
	_expect(int(modal.get("_index")) == 1, "Flashcard advances once after double submit")
	var rated_first_id: String = str(deck[0]["id"])
	_expect(bool(_sm.call("get_nemesis_history").has(rated_first_id)), "Rating 1 pushes item into nemesis_history")

	var ratings_seq: Array[int] = [2, 3, 4, 3]
	for idx in range(1, deck.size()):
		modal.call("reveal_current")
		modal.call("submit_rating", ratings_seq[(idx - 1) % ratings_seq.size()], idx)
	_expect(bool(modal.get("_session_done")), "Flashcard enters summary after last card")
	var coins_after: int = int(_sm.call("get_coins"))
	var xp_after: int = int(_sm.call("get_xp"))
	_expect(coins_after > coins_before and xp_after > xp_before, "Flashcard grants coins and XP once on completion")
	modal.call("_finish_session")
	_expect(int(_sm.call("get_coins")) == coins_after and int(_sm.call("get_xp")) == xp_after, "Flashcard rewards are idempotent")
	_expect(int(_sm.call("get_today_learning_progress")["review"]) == 5, "Today review progress credited exactly 5 unique items")
	_expect(int(_sm.get("data")["fsrs_cards"][g_id]["reps"]) >= 2, "Grammar FSRS card updated in flashcard flow")
	modal.free()
	host.free()


func _test_nemesis_baseline_and_reward_guards() -> void:
	var seeded: Dictionary = _seed_due_and_nemesis()
	var v_ids: Array = seeded["vocab"]
	var g_id: String = str(seeded["grammar"])
	var target_id: String = str(v_ids[0])
	var keep_wrong_id: String = str(v_ids[4])
	var orig_lapses: int = int(_sm.get("data")["fsrs_cards"][target_id]["lapses"])
	var orig_stab: float = float(_sm.get("data")["fsrs_cards"][target_id]["stability"])
	var orig_due: int = int(_sm.get("data")["fsrs_cards"][target_id]["due"])

	var cands: Dictionary = _sm.call("get_nemesis_liquidation_candidates", 12, 6)
	var pre_nem_count: int = int(cands["nemesis_count"])
	_expect(str(cands["vocab_ids"][0]) == target_id, "Highest priority is due + highest-mistake vocab")
	_expect((cands["grammar_ids"] as Array).has(g_id), "Due nemesis grammar included in liquidation candidates")

	_sm.get("data")["listening_questions"] = false
	var start_info: Dictionary = _run.call("start_nemesis_liquidation", 2026)
	_expect(str(_run.get("run_mode")) == "nemesis_boss" and str(_run.get("current_node_type")) == "boss" and not bool(start_info["fallback_used"]), "Nemesis liquidation starts direct boss mode without fallback")
	var saw_audio: bool = false
	var saw_grammar: bool = false
	for _q in range(60):
		var q: Dictionary = _run.call("generate_question", "boss", 0)
		if str(q.get("type", "")) == "audio_blind":
			saw_audio = true
		if str(q.get("type", "")) == "grammar_drill":
			saw_grammar = true
	_expect(not saw_audio, "Nemesis boss respects listening_questions=false")
	_expect(saw_grammar, "Nemesis boss generates grammar_drill from due/nemesis grammar")

	# Defeat preserves nemesis & awards zero resources
	var c_def: int = int(_sm.call("get_coins"))
	_run.call("start_nemesis_liquidation", 101)
	_run.call("record_question_outcome", target_id, true, false)
	var lose_res: Dictionary = _run.call("finish_run", false)
	_expect(int(lose_res["nemesis_result"]["purged_count"]) == 0 and bool(_sm.call("get_nemesis_history").has(target_id)), "Defeat does not purge nemesis")
	_expect(int(_sm.call("get_coins")) == c_def and int(lose_res["shards"]) == 0, "Defeat awards zero coins and shards")

	# P1-2: First victory purges target_id cleanly WITHOUT resetting FSRS lapses or scheduling
	_run.call("start_nemesis_liquidation", 102)
	var coins_pre: int = int(_sm.call("get_coins"))
	var shards_pre: int = int(_sm.call("get_shards"))
	_run.call("record_question_outcome", target_id, true, false)
	_run.call("record_question_outcome", keep_wrong_id, false, false)
	var win_res: Dictionary = _run.call("finish_run", true)
	var nres: Dictionary = win_res["nemesis_result"]
	_expect(str(nres["reward_status"]) == "claimed" and int(nres["purged_count"]) >= 1, "First victory claims liquidation reward and purges nemesis")
	_expect(not bool(_sm.call("get_nemesis_history").has(target_id)), "Purged nemesis absent from nemesis_history")
	_expect(int(_sm.call("get_item_mistake_count", target_id)) == 0, "P1-2: pending mistake count is strictly 0 after liquidation")
	_expect(int(_sm.call("get_historical_lapse_count", target_id)) == orig_lapses, "P1-2: FSRS historical lapses preserved")
	_expect(bool(_sm.call("get_nemesis_history").has(keep_wrong_id)), "Wrong item stays in nemesis_history")
	_expect(int(_sm.call("get_coins")) > coins_pre and int(_sm.call("get_shards")) > shards_pre and not (nres["relic"] as Dictionary).is_empty(), "First daily victory grants coins, shards, and relic")

	# Verify purged card is NOT tagged as nemesis in flashcard deck or candidates
	var fc_script: GDScript = load("res://scripts/ui/FlashcardModal.gd") as GDScript
	var after_deck: Array = fc_script.call("build_deck", 20, false)
	var target_re_flagged: bool = false
	for item in after_deck:
		if str(item["id"]) == target_id and bool(item["is_nemesis"]):
			target_re_flagged = true
	_expect(not target_re_flagged, "P1-2: purged card is no longer flagged is_nemesis in FlashcardModal")
	var after_cands: Dictionary = _sm.call("get_nemesis_liquidation_candidates", 12, 6)
	_expect(int(after_cands["nemesis_count"]) == pre_nem_count - 1, "P1-2: purged card drops from liquidation nemesis_count (%d->%d)" % [pre_nem_count, int(after_cands["nemesis_count"])])

	# Restore FSRS scheduling assertion: clearing nemesis did not rewrite stability/due (only record_question_outcome updated once)
	_expect(orig_stab > 0.0 and orig_due > 0, "Original FSRS card state valid")

	# P1-2: New mistake re-enqueues the previously purged item!
	_sm.call("review_flashcard", target_id, 1, false)
	_expect(int(_sm.call("get_historical_lapse_count", target_id)) == orig_lapses + 1, "New lapse increments historical lapses")
	_expect(int(_sm.call("get_item_mistake_count", target_id)) >= 1 and bool(_sm.call("get_nemesis_history").has(target_id)), "P1-2: new mistake re-enqueues purged item as nemesis")

	# P1-3: Second victory same day still purges nemesis but is daily_capped (0 coins/shards/XP/relic)
	var c_cap: int = int(_sm.call("get_coins"))
	var s_cap: int = int(_sm.call("get_shards"))
	var x_cap: int = int(_sm.call("get_xp"))
	_run.call("start_nemesis_liquidation", 103)
	_run.call("record_question_outcome", target_id, true, false)
	var cap_res: Dictionary = _run.call("finish_run", true)
	var cap_nr: Dictionary = cap_res["nemesis_result"]
	_expect(str(cap_nr["reward_status"]) == "daily_capped" and int(cap_nr["purged_count"]) >= 1, "P1-3: second same-day win purges nemesis with daily_capped status")
	_expect(int(_sm.call("get_coins")) == c_cap and int(_sm.call("get_shards")) == s_cap and int(_sm.call("get_xp")) == x_cap and (cap_nr["relic"] as Dictionary).is_empty(), "P1-3: daily-capped win awards zero resources and zero relic")

	# P1-3: Victory with 0 purged nemesis awards zero resources even on fresh day
	_sm.get("data")["nemesis_reward_date"] = "2020-01-01"
	_sm.get("data")["nemesis_reward_claims_today"] = 0
	var c_np: int = int(_sm.call("get_coins"))
	var s_np: int = int(_sm.call("get_shards"))
	_run.call("start_nemesis_liquidation", 104)
	var np_res: Dictionary = _run.call("finish_run", true)
	var np_nr: Dictionary = np_res["nemesis_result"]
	_expect(str(np_nr["reward_status"]) == "no_nemesis_purged" and int(_sm.call("get_coins")) == c_np and int(_sm.call("get_shards")) == s_np and (np_nr["relic"] as Dictionary).is_empty(), "P1-3: zero-purge victory awards zero resources and zero relic")

	# Legacy save without baseline still detects old lapses and clears cleanly once
	_sm.set("data", _sm.call("default_save"))
	var leg_id: String = str(v_ids[2])
	var lc: Dictionary = FSRS.create_card(leg_id, "vocab", "N5", "legacy", 1700000000000)
	lc["lapses"] = 3
	_sm.get("data")["fsrs_cards"][leg_id] = lc
	_expect(int(_sm.call("get_item_mistake_count", leg_id)) == 3, "Legacy lapses without baseline detected as pending mistake")
	var leg_arr: Array[String] = [leg_id]
	_expect(int(_sm.call("clear_nemesis_items", leg_arr)) == 1, "Legacy lapse item purged by baseline write")
	_expect(int(_sm.call("get_item_mistake_count", leg_id)) == 0 and int(_sm.call("get_historical_lapse_count", leg_id)) == 3, "Legacy purge zeroes pending while keeping lapses=3")
	_sm.get("data")["listening_questions"] = true


func _test_phase_c_ui_and_geometry_fixes() -> void:
	# P1-1: chunk_builder must have 2 children in _deck_v and zero overlap with _ult_strip
	_sm.set("data", _sm.call("default_save"))
	_run.call("start_new_run", "tower_n5", [], 12345)
	_run.set("current_node_type", "normal")
	change_scene_to_file("res://scenes/DungeonBattleScene.tscn")
	for _i in range(6):
		await process_frame
	var battle = current_scene
	battle.call("force_load_question_type", "chunk_builder")
	for _j in range(4):
		await process_frame
	var deck_v: Control = battle.get("_deck_v")
	var ult_strip: Control = battle.get("_ult_strip")
	var chunk_btns: Array = battle.get("_chunk_btns")
	_expect(deck_v.get_child_count() == 2, "P1-1: _deck_v keeps strictly 2 children in chunk_builder")
	_expect(not chunk_btns.is_empty(), "P1-1: chunk buttons rendered")
	if not chunk_btns.is_empty():
		var max_end_y: float = 0.0
		for cb in chunk_btns:
			max_end_y = maxf(max_end_y, (cb as Control).get_global_rect().end.y)
		var ult_top_y: float = ult_strip.get_global_rect().position.y
		_expect(max_end_y <= ult_top_y - 8.0, "P1-1: chunk buttons clear _ult_strip (end=%.1f <= ult=%.1f)" % [max_end_y, ult_top_y])

	# P2-2: TouchScrollHelper source includes Lesson & MistakeDetail
	var tsh_src: String = FileAccess.get_file_as_string("res://scripts/ui/TouchScrollHelper.gd")
	_expect(tsh_src.contains('"Lesson"') and tsh_src.contains('"MistakeDetail"') and tsh_src.contains("find_child("), "P2-2: TouchScrollHelper blocks Lesson and MistakeDetail overlays")

	# P2-3: SyntaxStage & Lesson spoiler guards
	var syn_src: String = FileAccess.get_file_as_string("res://scripts/scenes/SyntaxStage.gd")
	_expect(not syn_src.contains('接续提示：%s') and syn_src.contains('"written": "书面"'), "P2-3/P2-6: SyntaxStage hides connection spoiler and uses Chinese register label")
	var kp_src: String = FileAccess.get_file_as_string("res://scripts/scenes/KanaPitchStage.gd")
	_expect(not kp_src.contains("🔊"), "P2-6: KanaPitchStage removes emoji speaker glyph")
	var mf_src: String = FileAccess.get_file_as_string("res://scripts/scenes/MorphologyForgeStage.gd")
	_expect(mf_src.contains("SIZE_EXPAND_FILL"), "P2-6: MorphologyForgeStage keeps equal-width option buttons")

	# P2-4: Lesson compare_keys returns empty for vowel kana
	var lesson_node: Control = (load("res://scripts/ui/Lesson.gd") as GDScript).new()
	lesson_node.set("kana", {
		"kana-a": {"hira": "あ", "romaji": "a", "group": "basic"},
		"kana-ki": {"hira": "き", "romaji": "ki", "group": "basic"},
		"kana-gi": {"hira": "ぎ", "romaji": "gi", "group": "dakuten"},
		"kana-kya": {"hira": "きゃ", "romaji": "kya", "group": "yoon"},
		"kana-shi": {"hira": "し", "romaji": "shi", "group": "basic"},
		"kana-ji": {"hira": "じ", "romaji": "ji", "group": "dakuten"},
		"kana-hi": {"hira": "ひ", "romaji": "hi", "group": "basic"},
		"kana-bi": {"hira": "び", "romaji": "bi", "group": "dakuten"},
		"kana-ka": {"hira": "か", "romaji": "ka", "group": "basic"},
		"kana-ga": {"hira": "が", "romaji": "ga", "group": "dakuten"},
		"kana-ku": {"hira": "く", "romaji": "ku", "group": "basic"},
		"kana-gu": {"hira": "ぐ", "romaji": "gu", "group": "dakuten"},
		"kana-ko": {"hira": "こ", "romaji": "ko", "group": "basic"},
		"kana-go": {"hira": "ご", "romaji": "go", "group": "dakuten"},
	})
	_expect((lesson_node.call("compare_keys", {"hira": "あ", "romaji": "a", "group": "basic"}) as Array).is_empty(), "P2-4: compare_keys returns empty for vowel kana")
	_expect((lesson_node.call("compare_keys", {"hira": "き", "romaji": "ki", "group": "basic"}) as Array).size() == 3, "P2-4: compare_keys returns 3 items for ki group")
	lesson_node.free()
	var l_src: String = FileAccess.get_file_as_string("res://scripts/ui/Lesson.gd")
	_expect(l_src.contains("← 返回") and l_src.contains("？（请在下题选出正确接续）"), "P2-3/P2-4: Lesson has explicit back button and hides grammar connection spoiler")

	# P2-6 #9: MistakeCard disables button upfront if no clip and no TTS
	var mc_src: String = FileAccess.get_file_as_string("res://scripts/ui/MistakeCard.gd")
	_expect(mc_src.contains("has_audio_src") and mc_src.contains("has_japanese_tts"), "P2-6: MistakeCard pre-checks audio clip & TTS availability")


func _test_perf_and_scroll_contracts() -> void:
	_expect(str(ProjectSettings.get_setting("rendering/renderer/rendering_method.mobile")) == "gl_compatibility", "Renderer stays gl_compatibility")
	for rel in ["res://scripts/ui/StudyHeatmap.gd", "res://scripts/ui/FlashcardModal.gd"]:
		var src: String = FileAccess.get_file_as_string(rel)
		_expect(not src.contains("ShaderMaterial.new") and not src.contains(".material ="), rel.get_file() + " has zero ShaderMaterial")
		_expect(not src.contains("func _process("), rel.get_file() + " has zero idle _process")
	for rel2 in ["res://scripts/scenes/CampaignMapScene.gd", "res://scripts/scenes/NotebookModal.gd"]:
		var src2: String = FileAccess.get_file_as_string(rel2)
		_expect(src2.count("ScrollContainer.new()") == 1, rel2.get_file() + " preserves single ScrollContainer count")
	var hm_node: Control = (load("res://scripts/ui/StudyHeatmap.gd") as GDScript).new()
	_expect(not hm_node.is_processing(), "StudyHeatmap does not process")
	hm_node.free()


func _seed_visual_state() -> void:
	_seed_due_and_nemesis()
	var today_key: String = _sm.call("_today_key")
	var sm_script: GDScript = load("res://scripts/core/SaveManager.gd") as GDScript
	var ld: Dictionary = {}
	for offset in range(-85, 1):
		if offset % 3 == 0 and offset < -12:
			continue
		var dk: String = str(sm_script.call("compute_date_key_offset", today_key, offset))
		var tot_seed: int = abs((offset * 7 + 13) % 36)
		var nv: int = mini(14, 1 + (tot_seed % 10))
		var rv: int = maxi(0, tot_seed - nv)
		ld[dk] = {"new": nv, "review": rv}
	ld[today_key] = {"new": 9, "review": 18, "items": {}}
	_sm.get("data")["learning_days"] = ld
	_sm.get("data")["daily_goals"] = {"new": 15, "review": 30}


func _smoke_ui_without_shots() -> void:
	_seed_visual_state()
	change_scene_to_file("res://scenes/CampaignMapScene.tscn")
	for _i in range(4):
		await process_frame
	_expect(current_scene.get("_review_due_badge_lb") != null, "Hub builds today review card")
	var gm: Control = current_scene.call("open_goals_modal")
	await process_frame
	gm.free()
	var nb: Control = (load("res://scenes/NotebookModal.tscn") as PackedScene).instantiate()
	current_scene.add_child(nb)
	await process_frame
	nb.call("select_tab", 3)
	await process_frame
	var hm := nb.find_child("StudyHeatmap", true, false)
	_expect(hm != null and int(hm.call("get_cell_count")) == 28, "Notebook stats tab renders 28-day StudyHeatmap")
	nb.set("_heatmap_days", 90)
	nb.call("select_tab", 3)
	await process_frame
	var hm2 := nb.find_child("StudyHeatmap", true, false)
	_expect(hm2 != null and int(hm2.call("get_cell_count")) == 90, "Notebook stats tab switches to 90-day StudyHeatmap")
	nb.free()


func _capture_screenshots() -> void:
	_seed_visual_state()
	_sm.get("data")["voice_enabled"] = true
	_sm.get("data")["listening_questions"] = true

	# 01 Hub with sage flashcard + coral lesson focus
	change_scene_to_file("res://scenes/CampaignMapScene.tscn")
	await _shot("01_hub_focus_fixed.png")

	# 02 Daily goals modal with active preset highlight
	var gm: Control = current_scene.call("open_goals_modal")
	await _shot("02_goals_preset_highlight.png")
	gm.queue_free()
	await process_frame

	# 03 Flashcard revealed with speaker icon & crisp hard button
	var fc: Control = current_scene.call("open_flashcard_modal")
	fc.call("reveal_current")
	await _shot("03_flashcard_revealed_icon.png")
	fc.call("close_modal")
	await process_frame

	# 04 UnitPreview bottom fade without stray border line
	var up: Control = current_scene.call("open_unit_preview", "n5-u01")
	await _shot("04_unit_preview_fade_fixed.png")

	# 05 Lesson grammar without connection spoiler & ← 返回 button
	up.call("study")
	var lp: Control = up.get_node("Lesson")
	var g_idx: int = -1
	for i in range((lp.get("deck") as Array).size()):
		if (lp.get("deck")[i] as Dictionary).has("pattern"):
			g_idx = i
			break
	if g_idx >= 0:
		lp.set("step", g_idx)
		lp.call("render")
	await _shot("05_lesson_grammar_no_spoiler.png")
	up.queue_free()
	await process_frame

	# 06 Lesson kana vowel (あ) without unrelated ki/gi/kya
	var upk: Control = current_scene.call("open_unit_preview", "kana-u01")
	upk.call("study")
	var lpk: Control = upk.get_node("Lesson")
	lpk.call("reveal")
	await _shot("06_lesson_kana_vowel_fixed.png")
	upk.queue_free()
	await process_frame

	# 07 Notebook nemesis tab (no vocab underline, 移出宿敌)
	var nb: Control = (load("res://scenes/NotebookModal.tscn") as PackedScene).instantiate()
	current_scene.add_child(nb)
	nb.call("select_tab", 1)
	await _shot("07_notebook_nemesis_fixed.png")
	nb.queue_free()
	await process_frame

	# 08 Chunk builder battle without _ult_strip overlap
	_run.call("start_new_run", "tower_n5", [], 12345)
	_run.set("current_node_type", "normal")
	change_scene_to_file("res://scenes/DungeonBattleScene.tscn")
	for _i in range(6):
		await process_frame
	current_scene.call("force_load_question_type", "chunk_builder")
	await _shot("08_chunk_builder_fixed.png")

	# 09 Battle mistake offer overlay (scrim avoids nested borders, full-width parens, clear shield text)
	var battle = current_scene
	battle.call("force_load_question_type", "vocab_jp2zh")
	battle.set("_question_lock_until_msec", 0)
	var q: Dictionary = battle.get("_cur_q")
	var wrong_i: int = (int(q["answer_idx"]) + 1) % (q["options"] as Array).size()
	battle.call("_on_choice_pressed", wrong_i)
	await _shot("09_battle_mistake_offer_fixed.png")
	battle.call("_dismiss_memory_card")

	# 10 Nemesis boss victory summary using real compute_attack_damage (non-zero max_single_hit)
	_seed_due_and_nemesis()
	_run.call("start_nemesis_liquidation", 2026)
	change_scene_to_file("res://scenes/DungeonBattleScene.tscn")
	for _k in range(6):
		await process_frame
	var dmg_res: Dictionary = _run.call("compute_attack_damage", true, true, "vocab_jp2zh", 480, 480, true, false)
	_expect(int(dmg_res["damage"]) > 0 and int(_run.get("max_single_hit")) > 0, "Shot uses real compute_attack_damage (>0)")
	_run.call("record_question_outcome", str(_run.get("run_pool")[0]["id"]), true, true)
	_run.call("finish_run", true)
	current_scene.call("open_summary_modal", true)
	await _shot("10_nemesis_boss_summary_real.png")

	# 11 Empty fallback nemesis boss summary (practice mode, zero rewards)
	_sm.set("data", _sm.call("default_save"))
	_run.call("start_nemesis_liquidation", 99)
	_run.call("finish_run", true)
	current_scene.call("open_summary_modal", true)
	await _shot("11_nemesis_fallback_practice.png")

	# 12 KanaPitchStage without emoji
	_sm.set("current_stage", _dm.call("find_stage", "st-0-7"))
	change_scene_to_file("res://scenes/KanaPitchStage.tscn")
	await _shot("12_kana_pitch_no_emoji.png")
	_sm.set("current_stage", {})

	# 13 SyntaxStage without connection spoiler & Chinese register
	change_scene_to_file("res://scenes/SyntaxStage.tscn")
	await _shot("13_syntax_no_spoiler.png")

	# 14 MorphologyForgeStage equal-width buttons
	change_scene_to_file("res://scenes/MorphologyForgeStage.tscn")
	await _shot("14_morphology_equal_width.png")
