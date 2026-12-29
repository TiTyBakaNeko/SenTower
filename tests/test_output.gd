extends SceneTree

# Disposable project only. Use --resolution 540x960 -- --shots for touch QA.
const Kana = preload("res://scripts/core/KanaComposer.gd")
var checks := 0
var failures := 0
var shots := false
var output := "res://.ga-tmp/phase-130-d/"


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, context: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(context)


func _run() -> void:
	if OS.get_user_data_dir().get_file() != "SenTower130DQA":
		quit(2)
		return
	print("Save location ", OS.get_user_data_dir())
	shots = OS.get_cmdline_user_args().has("--shots")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	if await exercise() != true:
		failures += 1
	root.get_node("MusicPlayer").stop(0.0)
	for i in 6:
		await process_frame
	print("OUTPUT SUMMARY ", checks, " checks, ", failures, " failed")
	quit(1 if failures else 0)


func capture(file: String) -> void:
	for i in 6:
		await process_frame
	if shots:
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		check(img.get_size() == Vector2i(540, 960), "resolution")
		check(img.save_png(output + file + ".png") == OK, file)


func tap(parent: Node, caption: String) -> void:
	for i in 3:
		await process_frame
	for btn: Button in parent.find_children("*", "Button", true, false):
		if btn.text != caption or not btn.is_visible_in_tree():
			continue
		var center := btn.get_global_rect().get_center()
		check(root.get_visible_rect().has_point(center), "on screen " + caption)
		for down in [true, false]:
			if shots:
				var touch := InputEventScreenTouch.new()
				touch.position = root.get_final_transform() * center
				touch.pressed = down
				Input.parse_input_event(touch)
			else:
				var event := InputEventMouseButton.new()
				event.position = center
				event.button_index = MOUSE_BUTTON_LEFT
				event.pressed = down
				root.push_input(event, true)
			await process_frame
		await process_frame
		return
	check(false, "missing button " + caption)


func exercise() -> bool:
	var drills = load("res://scripts/core/OutputDrills.gd")
	var examples := {"gakkou":"がっこう", "gyuunyuu":"ぎゅうにゅう", "kitte":"きって",
		"JITENSHA":"じてんしゃ", "byouin":"びょういん", "ko-hi-":"こーひー",
		"matcha":"まっちゃ", "konnichiha":"こんにちは", "kan'i":"かんい", "shinbun":"しんぶん",
		"shimbun":"しんぶん", "sempai":"せんぱい", "xtsu":"っ", "zasshi":"ざっし",
		"benkyoushite":"べんきょうして", "kippu":"きっぷ", "yonn":"よん", "nyu":"にゅ",
		"samma":"さんま", "gamma":"がんま", "fa":"ふぁ", "fi":"ふぃ", "fe":"ふぇ", "fo":"ふぉ",
		"wi":"うぃ", "we":"うぇ", "va":"ゔぁ", "vi":"ゔぃ", "ve":"ゔぇ", "vo":"ゔぉ",
		"cya":"ちゃ", "cyu":"ちゅ", "cyo":"ちょ", "dzu":"づ"}
	for raw in examples:
		check(Kana.convert(raw, true) == examples[raw], raw + " => " + Kana.convert(raw, true))
	check(Kana.convert("gin") == "ぎn", "pending n")
	check(Kana.edit("き", "゛") == "ぎ" and Kana.edit("は", "゜") == "ぱ", "marks")
	check(Kana.edit("ば", "゜") == "ぱ" and Kana.edit("ぱ", "゛") == "ば", "P2-4 direct voiced/semi-voiced toggle")
	check(Kana.edit("きゆ", "小") == "きゅ" and Kana.edit("つ", "小") == "っ", "small")
	# P1-2: g-n5-017 rejects unnatural reversed time order while preserving natural alternatives.
	var short_deck: Array = drills.deck(2)
	var by_id := {}
	for c in short_deck + drills.deck(3):
		by_id[c.id] = c
	check(by_id.has("g-n5-017") and "九時から五時まで働きます" in by_id["g-n5-017"].valid, "P1-2 g-n5-017 keeps natural order")
	check(not ("五時まで九時から働きます" in by_id["g-n5-017"].valid), "P1-2 g-n5-017 rejects unnatural reversed order")
	check("パンを毎朝食べます" in by_id["g-n5-014"].valid, "P1-2 keeps g-n5-014 alt")
	check("卵とパンを買いました" in by_id["g-n5-018"].valid, "P1-2 keeps g-n5-018 alt")
	check(by_id["surg-n2-3"].valid.size() == 3, "P1-2 keeps surg-n2-3 alts")
	# P2-2: small ya/yu/yo are grouped on the modifier row.
	var op_script = load("res://scripts/ui/OutputPractice.gd")
	for r_idx in 5:
		var row_s: String = op_script.KANA_ROWS[r_idx]
		check(row_s.length() == 10 and not row_s.contains("ゃ") and not row_s.contains("ゅ") and not row_s.contains("ょ"), "P2-2 kana grid row %d aligned" % r_idx)
	check(op_script.KANA_ROWS[5] == "゛゜小ゃゅょ", "P2-2 ya/yu/yo grouped cleanly")
	# P2-3: CJK kinsoku wrapping avoids orphan tails and forbidden line-start punctuation.
	var tf_script = load("res://scripts/core/ThemeFactory.gd")
	var zh_font: Font = tf_script.get_font(false)
	var jp_font: Font = tf_script.get_jp_font()
	var n1_card: Dictionary = by_id["surg-n1-2"]
	var wrapped_zh: String = op_script.wrap_cjk(n1_card.prompt, zh_font, 32, 840.0)
	var zh_lines := wrapped_zh.split("\n")
	check(zh_lines[-1].length() > 2, "P2-3 no orphan tail on zh review: " + zh_lines[-1])
	for ln_idx in range(1, zh_lines.size()):
		check(not op_script.KINSOKU_HEAD.contains(zh_lines[ln_idx][0]), "P2-3 zh kinsoku head: " + zh_lines[ln_idx])
	var wrapped_jp: String = op_script.wrap_cjk(n1_card.answer, jp_font, 36, 840.0)
	var jp_lines := wrapped_jp.split("\n")
	for ln_idx in range(1, jp_lines.size()):
		check(not op_script.KINSOKU_HEAD.contains(jp_lines[ln_idx][0]), "P2-3 jp kinsoku head: " + jp_lines[ln_idx])
	var verbs := {}
	for mode in 4:
		var deck: Array = drills.deck(mode)
		check(deck.size() == [24, 56, 28, 9][mode], "deck %d size %d" % [mode, deck.size()])
		for c in deck:
			check(c.answer != "" and not c.prompt.contains(c.answer), c.prompt)
			if mode <= 1:
				for letter in c.answer:
					check(letter == "ー" or (letter >= "ぁ" and letter <= "ゔ"), c.answer)
				if mode == 1:
					verbs[c.answer] = true
				continue
			check("".join(c.parts) == drills.clean(c.answer), c.id)
			for order in drills.ALTERNATIVES.get(c.id, []):
				check(order.length() == c.parts.size(), c.id)
				for i in c.parts.size():
					check(str(i) in order, c.id)
			for attempt in 40:
				var tiles: Array = drills.shuffled(c)
				check("".join(tiles) not in c.valid, c.id)
	for word in ["いって", "かって", "およいだ", "よんで", "こない", "します", "たべた"]:
		check(verbs.has(word), word)
	var sm := root.get_node("SaveManager")
	var old: Dictionary = sm.default_save()
	old.erase("listening_questions")
	sm.data = sm.migrate_save_dict(old)
	var notebook = load("res://scenes/NotebookModal.tscn").instantiate()
	root.add_child(notebook)
	await capture("01-notebook")
	var before: Dictionary = sm.data.duplicate(true)
	await tap(notebook, "拼写造句")
	var room = notebook.get_node_or_null("OutputPractice")
	check(room != null, "open from notebook")
	if room == null:
		notebook.queue_free()
		return false
	room.session.deck = drills.deck(0)
	room.select(0)
	await capture("02-kana")
	check(room.submit.disabled, "no empty submission")
	for c in ["か", "浊音 ゛", "つ", "小字", "こ", "う"]:
		await tap(room, c)
	check(room.answer() == "がっこう", "touch kana " + room.answer())
	await tap(room, "撤销")
	check(room.answer() == "がっこ", "undo")
	await tap(room, "清空")
	await tap(room, "罗马音")
	room.type_key("k")
	check(room.submit.disabled, "pending consonant")
	room.undo()
	for c in "gakkou":
		await tap(room, c)
	await capture("03-roman")
	check(room.answer() == "がっこう", "touch roman " + room.answer())
	await tap(room, "核对")
	await capture("04-result")
	check(room.status.text.contains("✓") and room.status.get_theme_color("font_color").g > room.status.get_theme_color("font_color").r, "P2-1 correct semantic color")
	room.grade()
	room.undo()
	check(room.session.score == 1 and room.answer() == "がっこう", "locked grade")
	await tap(room, "活用")
	room.session.deck = drills.deck(1)
	room.select(1)
	await capture("05-verb")
	for c in "katta":
		room.type_key(c)
	room.grade()
	check(room.session.locked and room.session.score == 0, "wrong form")
	check(room.status.text.contains("×") and room.status.get_theme_color("font_color").r > room.status.get_theme_color("font_color").g, "P2-1 wrong semantic color")
	await capture("06-wrong")
	await tap(room, "词语")
	check(room.session.locked and room.session.score == 1, "switch retains grade")
	await tap(room, "下一题")
	check(room.session.cursor == 1 and room.answer() == "", "new prompt")
	await tap(room, "短句")
	room.session.deck = drills.deck(2).filter(func(c): return c.id == "g-n5-014")
	room.session.tiles = []
	room.select(2)
	await capture("07-short")
	await tap(room, "パンを")
	room.pick(room.session.picked[0])
	check(room.session.picked.size() == 1 and room.submit.disabled, "no tile reuse")
	await tap(room, "毎朝")
	await tap(room, "食べます")
	# P2-3: tapping a picked chip removes just that chunk while preserving remaining order.
	var saved_picked: Array = room.session.picked.duplicate()
	check(room.picked_flow.get_child_count() == 3, "P2-3 picked chips rendered")
	room.unpick(1)
	check(room.session.picked.size() == 2 and room.session.picked[0] == saved_picked[0] and room.session.picked[1] == saved_picked[2], "P2-3 single chip removal")
	room.session.picked = saved_picked
	room._sync()
	await capture("08-alternate")
	await tap(room, "核对")
	check(room.session.score == 1, "alternate accepted")
	await capture("09-accepted")
	await tap(room, "查看成绩")
	await capture("10-complete")
	await tap(room, "再练一轮")
	check(room.session.score == 0 and room.session.cursor == 0, "restart")
	await tap(room, "长句")
	room.session.deck = drills.deck(3).filter(func(c): return c.id == "surg-n1-2")
	room.session.tiles = []
	room.select(3)
	await capture("11-long")
	for b in room.keys:
		check(b.get_global_rect().end.y <= room.foot.position.y, "long tile fit")
		await tap(room, b.text)
	await capture("12-long-filled")
	room.grade()
	check(room.session.locked and room.session.score == 0, "wrong order")
	await capture("13-long-feedback")
	check(not room.is_processing(), "event driven")
	check(before == sm.data, "no save or reward mutations")
	if shots:
		var start := Time.get_ticks_usec()
		var nodes := get_node_count()
		for i in 180:
			await process_frame
		print("180 idle frames FPS ", 180000000.0 / (Time.get_ticks_usec() - start),
			" nodes ", nodes, " -> ", get_node_count())
		check(get_node_count() <= nodes, "stable idle nodes")
	await tap(room, "查看成绩")
	await capture("14-review")
	check(room.session.missed.size() == 1, "single mistake recorded")
	await tap(room, "返回")
	check(not notebook.has_node("OutputPractice"), "back")
	notebook.queue_free()
	return true
