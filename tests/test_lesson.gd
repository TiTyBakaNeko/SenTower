extends SceneTree

# Run in a disposable project with application/config/custom_user_dir_name
# set to SenTowerLessonQA2934. Pass -- --shots with a graphical renderer.
var failures := 0
var checks := 0
var sm: Node
var dm: Node
var run: Node
var shots := false


func _initialize() -> void:
	call_deferred("start")


func expect(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)


func shot(name: String) -> void:
	for i in 5:
		await process_frame
	if shots:
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		expect(image.get_size() == Vector2i(540, 960), "Screenshot resolution")
		expect(image.save_png("user://" + name + ".png") == OK, name)


func start() -> void:
	if OS.get_user_data_dir().get_file() != "SenTowerLessonQA2934":
		push_error("Refusing to modify a non-test save")
		quit(2)
		return
	print(OS.get_user_data_dir())
	shots = OS.get_cmdline_user_args().has("--shots")
	sm = root.get_node("SaveManager")
	dm = root.get_node("DataManager")
	run = root.get_node("RoguelikeRun")
	var old: Dictionary = sm.default_save()
	old.erase("learning_days")
	old.erase("lesson_steps")
	old.coins = 456
	old.tutorial_seen = true
	old.bgm_enabled = false
	sm.data = sm.migrate_save_dict(old)
	expect(sm.data.coins == 456 and sm.data.learning_days.is_empty() and sm.lesson_step("n5-u01") == 0, "Migration")
	for u in dm.curriculum_unit_map.values():
		var ids := {}
		for id in u.vocab_ids + u.grammar_ids:
			ids[id] = true
			if u.tier == "kana":
				expect(not run.find_entry_by_id(id).is_empty(), id)
		var start_idx := 0
		for end in load("res://scripts/ui/Lesson.gd").groups(ids.size()):
			expect(end - start_idx >= 5 and end - start_idx <= 8, u.id)
			start_idx = end
		expect(start_idx == ids.size(), "Group coverage")
	change_scene_to_file("res://scenes/CampaignMapScene.tscn")
	await shot("01_hub")
	var preview = current_scene.open_unit_preview("n5-u01")
	await shot("02_preview")
	preview.study()
	var page = preview.get_node("Lesson")
	await shot("03_word")
	var id: String = page.deck[0].id
	page.foot.get_child(0).pressed.emit()
	await shot("04_reveal")
	page.foot.get_child(1).get_child(0).pressed.emit()
	page.advance(1, 0)
	expect(page.step == 1 and sm.data.fsrs_cards[id].lapses == 1, "Double input")
	page.toggle_topic()
	await shot("05_verbs")
	page.toggle_topic()
	page.queue_free()
	await process_frame
	preview.study()
	page = preview.get_node("Lesson")
	expect(page.step == 1, "Resume")
	var first: Dictionary = sm.data.fsrs_cards[id].duplicate(true)
	var total: int = page.deck.size()
	for i in range(1, total + 1):
		if i == total or page.deck[i].has("pattern"):
			await shot("07_warmup" if i == total else "06_grammar")
			var hint: Label = page.foot.get_child(0)
			page.check("wrong", i, hint)
			expect(page.step == i and sm.data.total_wrong == 0, "No penalty")
			page.check(page.answer, i, hint)
		else:
			page.reveal()
			page.advance(i % 3 + 1, i)
		await process_frame
	expect(page.step == -1 and sm.lesson_step("n5-u01") == -1, "Earn dawn")
	await shot("08_ready")
	expect(sm.data.fsrs_cards[page.deck[1].id].stability < sm.data.fsrs_cards[page.deck[2].id].stability, "Three ratings")
	expect(sm.data.total_correct == 0 and sm.data.total_wrong == 0, "No combat score")
	sm.advance_lesson("repeat", 0, page.deck[0], 3)
	expect(sm.data.fsrs_cards[id] == first, "Preserve known FSRS")
	sm.record_answer(id, "vocab", "N5", "test", true)
	sm.review_fsrs_card(id, 2)
	var today: Dictionary = sm.data.learning_days[sm._today_key()]
	expect(today.new == total and today.review == 0, "Single daily credit")
	sm.save()
	sm.load_save()
	expect(sm.lesson_step("n5-u01") == -1, "Pending buff saved")
	run.start_daily_run("2026-12-29")
	expect(run.dawn_hits == 0, "Daily exclusion")
	run.start_unit_run("n5-u02", 19)
	expect(run.dawn_hits == 0, "Wrong unit")
	run.start_unit_run("n5-u01", 19)
	expect(run.dawn_hits == 3, "Apply once")
	run.start_unit_run("n5-u01", 19)
	expect(run.dawn_hits == 0, "No stacking")
	preview.queue_free()
	await process_frame
	for unit in ["kana-u01", "kana-u03", "kana-u04", "kana-u06"]:
		preview = current_scene.open_unit_preview(unit)
		preview.study()
		page = preview.get_node("Lesson")
		page.reveal()
		await shot("09_" + unit)
		preview.queue_free()
		await process_frame
	run.start_daily_run("2026-12-29")
	run.current_node_type = "normal"
	change_scene_to_file("res://scenes/DungeonBattleScene.tscn")
	await shot("10_daily")
	var battle = current_scene
	battle.force_load_question_type("vocab_jp2zh")
	battle._question_lock_until_msec = 0
	var q: Dictionary = battle._cur_q
	var wrong: int = (q.answer_idx + 1) % q.options.size()
	battle._on_choice_pressed(wrong)
	expect(battle._wrong_choice == q.options[wrong], "Capture wrong option")
	await shot("11_offer")
	battle._expand_mistake(false)
	await shot("12_detail")
	expect(is_inf(battle._memory_timer), "Pause on expand")
	for b in battle._memory_card.get_node("MistakeDetail").find_children("*", "Button", true, false):
		if b.text == "标星复习":
			b.pressed.emit()
	expect(sm.is_in_wordbook(q.item_id), "Star")
	battle._dismiss_memory_card()
	expect(battle._memory_card == null, "Return to battle")
	change_scene_to_file("res://scenes/CampaignMapScene.tscn")
	await process_frame
	await process_frame
	await trial_checks()
	await review_rounds()
	balance()
	current_scene.queue_free()
	root.get_node("VoicePlayer").stop()
	root.get_node("MusicPlayer").stop(0.0)
	for frame in 10:
		await process_frame
	print("LESSON SUMMARY ", checks, " checks, ", failures, " failures")
	quit(1 if failures else 0)


func balance() -> void:
	var base := 0
	var bonus := 0
	for round_idx in 40:
		var tower: String = ["tower_kana", "tower_n5", "tower_n4", "tower_n3", "tower_n2", "tower_n1"][round_idx % 6]
		var series: Array[int] = []
		for boosted in [false, true]:
			run.start_new_run(tower, [], 8300 + round_idx, "unit")
			run.dawn_hits = 3 if boosted else 0
			for i in 30:
				var result: Dictionary = run.compute_attack_damage(i % 3 == 0, i % 4 == 0, "vocab_jp2zh", 500, 500, i % 2 == 0, i > 20)
				var dmg := int(result.damage)
				if boosted:
					bonus += dmg
					expect(absf(dmg - series[i] * 1.08) <= 1.1 if i < 3 else dmg == series[i], "Damage bound")
				else:
					base += dmg
					series.append(dmg)
		print("Round ", round_idx + 1, "/40 ", tower, " cumulative ", base, " -> ", bonus)
	expect(bonus > base and bonus < base * 1.015, "Bounded overall increase")


func trial_checks() -> void:
	for scene in ["KanaPitchStage", "MorphologyForgeStage", "SyntaxStage"]:
		sm.current_stage = dm.find_stage("st-0-7") if scene == "KanaPitchStage" else {}
		change_scene_to_file("res://scenes/" + scene + ".tscn")
		for frame in 5:
			await process_frame
		var stage = current_scene
		match scene:
			"KanaPitchStage":
				stage._user_pattern[0] = "L" if stage._questions[0].pitch_pattern[0] == "H" else "H"
				stage._submit_pitch()
			"MorphologyForgeStage":
				var puzzle: Dictionary = stage._puzzles[0]
				for i in puzzle.stem_options.size():
					if not puzzle.stem_options[i].correct:
						stage._op_box.get_child(i + 1).pressed.emit()
						break
			"SyntaxStage":
				var item: Dictionary = stage._items[0]
				if stage._mode == "surgery":
					stage._show_core_question(item)
					await process_frame
					for i in item.options.size():
						if not item.options[i].correct:
							stage._op_box.get_child(i + 1).pressed.emit()
							break
				else:
					for b in stage._op_box.get_children():
						if b is Button and b.text != item.pattern:
							b.pressed.emit()
							break
		await shot("13_" + scene)
		var why = stage._feedback_lb.get_parent().get_node_or_null("Why")
		expect(why != null, scene + " wrong answer")
		if why != null:
			why.pressed.emit()
			expect(stage.has_node("MistakeDetail"), scene + " expanded")
			await shot("14_" + scene)
	sm.current_stage = {}


func review_rounds() -> void:
	change_scene_to_file("res://scenes/CampaignMapScene.tscn")
	for frame in 4:
		await process_frame
	var units: Array = dm.curriculum_unit_map.keys()
	var checkpoint := FileAccess.open("user://lesson-rounds.tsv", FileAccess.WRITE)
	for i in 40:
		var uid: String = units[floori(float(i) * units.size() / 40)]
		sm.data.voice_enabled = bool(i % 2)
		sm.data.listening_questions = bool(i % 4 >= 2)
		var modal = current_scene.open_unit_preview(uid)
		modal.study()
		var page = modal.get_node("Lesson")
		expect(page.scroll.has_node("_TouchScrollFling"), uid + " touch")
		page.reveal()
		var speaker: Button = page.body.find_children("*", "Button", true, false)[0]
		expect(speaker.disabled == (not sm.data.voice_enabled), uid + " independent voice")
		var index := 0
		for item in page.deck:
			if item.has("pattern"):
				page.step = index
				page.render()
				expect(not page.answer.is_empty(), uid + " quiz")
			index += 1
		await process_frame
		await process_frame
		expect(page.foot.get_global_rect().end.y <= page.size.y, uid + " footer")
		checkpoint.store_line("%d\t%s\t%d\t%d" % [i + 1, uid, page.deck.size(), failures])
		checkpoint.flush()
		modal.queue_free()
		await process_frame
	checkpoint.close()
