extends SceneTree

# Use application/config/custom_user_dir_name=SenTower130CQA in a disposable project.
# Add -- --shots to exercise real MP3 playback and capture the 540x960 UI.
var checks := 0
var failures := 0
var shots := false
var output := "res://.ga-tmp/phase-130-c/"
var sm: Node
var dm: Node
var vp: Node


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, context: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(context)


func _quiz_options(room: Node) -> Array[String]:
	var out: Array[String] = []
	if room == null or not is_instance_valid(room):
		return out
	var body: Node = room.get("body")
	if body == null or not is_instance_valid(body):
		return out
	var qnode: Node = body.find_child("Quiz", true, false)
	if qnode == null or not is_instance_valid(qnode) or qnode.is_queued_for_deletion():
		return out
	for btn: Button in qnode.find_children("*", "Button", true, false):
		if is_instance_valid(btn) and not btn.is_queued_for_deletion() and btn.text != "重新答题":
			out.append(btn.text.replace("  ✓", "").replace("  ✗", ""))
	return out


func capture(file: String) -> void:
	for i in 6:
		await process_frame
	if shots:
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		check(img.get_size() == Vector2i(540, 960), "resolution")
		check(img.save_png(output + file + ".png") == OK, file)


func _run() -> void:
	if OS.get_user_data_dir().get_file() != "SenTower130CQA":
		quit(2)
		return
	print("Save location ", OS.get_user_data_dir())
	shots = OS.get_cmdline_user_args().has("--shots")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	sm = root.get_node("SaveManager")
	dm = root.get_node("DataManager")
	vp = root.get_node("VoicePlayer")
	if await exercise() != true:
		failures += 1
	vp.stop()
	root.get_node("MusicPlayer").stop(0.0)
	for i in 6:
		await process_frame
	print("READING SUMMARY ", checks, " checks, ", failures, " failed")
	quit(1 if failures else 0)


func exercise() -> bool:
	var old: Dictionary = sm.default_save()
	old.erase("listening_questions")
	sm.data = sm.migrate_save_dict(old)
	var library: Dictionary = dm.reader_data()
	var titles := {}
	for tier in dm.get_curriculum_tiers():
		for c in tier.chapters:
			var book: Dictionary = library.books[c.id]
			check(not titles.has(book.title), c.id)
			titles[book.title] = true
			check(book.lines.size() in [4, 5, 6] and book.quiz.size() == 2, c.id)
			for q in book.quiz:
				check(q.size() == 3 and q[1] != q[2], c.id)
			for line in book.lines:
				for token in line:
					if token in ["、", "。", "？"]:
						continue
					var w: Dictionary = dm.reader_word(token)
					check(w.reading != "" and w.meaning != "", token)
					check(not root.get_node("RoguelikeRun").find_entry_by_id(w.id).is_empty(), w.id)
	check(titles.size() == dm.get_curriculum_chapter_count(), "all chapters")
	if not shots:
		var paths := {}
		var units := 0
		for tier in dm.get_curriculum_tiers():
			sm.data.tier_promoted[tier.id] = true
			for uid in dm.get_tier_unit_ids(tier.id):
				var tracks: Array = load("res://scripts/ui/Walkman.gd").playlist(0, uid)
				check(not tracks.is_empty(), uid)
				units += 1
				for item in tracks:
					if vp.has_clip(item.key):
						paths[vp.get_clip_path(item.key)] = true
		print("Units ", units, " distinct MP3 ", paths.size())
		check(paths.size() == 2689, "full audio coverage")
		for path in paths:
			check(FileAccess.file_exists(path), path)
		sm.data = sm.default_save()
	var notebook = load("res://scenes/NotebookModal.tscn").instantiate()
	root.add_child(notebook)
	await capture("01-notebook")
	# P2-8: study entry buttons live on their own row below the title header.
	var nb_buttons: Array = notebook.find_children("*", "Button", true, false)
	var title_stats_btn: Button = notebook.get("_stats_btn")
	var study_reading_btn: Button = null
	for b: Button in nb_buttons:
		if b.text == "分级阅读":
			study_reading_btn = b
			break
	check(title_stats_btn != null and study_reading_btn != null and title_stats_btn.get_parent() != study_reading_btn.get_parent(), "P2-8 study row separated from title row")
	# P2-5: duplicate _open_study guard.
	notebook._open_study(false)
	notebook._open_study(true)
	var rr_count := 0
	for ch in notebook.get_children():
		if ch.name == "ReadingRoom":
			rr_count += 1
	check(rr_count == 1, "P2-5 single ReadingRoom instance")
	var room = notebook.get_node("ReadingRoom")
	# P2-6: top nav highlights current mode.
	var read_bg: Color = room.tab_read.get_theme_stylebox("normal").bg_color
	var audio_bg: Color = room.tab_audio.get_theme_stylebox("normal").bg_color
	check(read_bg != audio_bg, "P2-6 reading nav highlight differs")
	# P2-7: fixed 規定 gloss in reader.json and vocab_n1.json.
	var kitei_r: Dictionary = dm.reader_word("規定")
	var kitei_v: Dictionary = dm.get_vocab_by_id("v-n1-0967")
	check(not str(kitei_r.get("meaning", "")).contains("特定") and str(kitei_r.get("meaning", "")).contains("规定"), "P2-7 reader 規定 fixed")
	check(not str(kitei_v.get("meaning_zh", "")).contains("特定") and str(kitei_v.get("meaning_zh", "")).contains("规定"), "P2-7 vocab 規定 fixed")
	# P1-4: reader alias consistency (13 single-hiragana particles share audio clip; 2 kanji tokens excluded).
	var particle_aliases := {"は":"わ", "だ":"だ", "よ":"よ", "を":"お", "か":"か", "も":"も", "ね":"ね", "で":"で", "が":"が", "の":"の", "に":"に", "し":"し", "な":"な"}
	for pw in particle_aliases:
		check(vp.resolve_clip_key("reader:" + pw, particle_aliases[pw], pw) == particle_aliases[pw], "P1-4 particle alias " + pw)
	check(vp.resolve_clip_key("reader:時", "じ", "時") == "", "P1-4 kanji 時 excluded from kana alias")
	check(vp.resolve_clip_key("reader:荷", "に", "荷") == "", "P1-4 kanji 荷 excluded from kana alias")
	check(vp.resolve_clip_key("reader:しかねない", "しかねない", "しかねない") == "", "P1-4 missing word stays empty")
	room._select_tier("n5")
	await capture("02-library")
	room.read_book(dm.get_tier("n5").chapters[1])
	check(room.chapter == "", "locked chapter")
	room.read_book(dm.get_tier("n5").chapters[0])
	check(room.chapter == "n5-ch01", "first chapter")
	room.ruby = true
	room._render_book()
	await capture("03-reading")
	# P1-1: quiz options stay in the same order across ruby toggles and answering.
	var initial_opts: Array[String] = _quiz_options(room)
	check(not initial_opts.is_empty() and initial_opts.size() == 4, "P1-1 quiz found 4 options")
	for _t in 6:
		room._toggle_ruby()
		await process_frame
		var cur_opts: Array[String] = _quiz_options(room)
		check(not cur_opts.is_empty() and cur_opts.size() == 4 and cur_opts == initial_opts, "P1-1 ruby toggle preserves quiz order")
	if not room.ruby:
		room._toggle_ruby()
	for _f in 4:
		await process_frame
	var flow = room.find_children("*", "HFlowContainer", true, false)[0]
	var target = flow.get_child(1)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = target.get_global_rect().get_center()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event, true)
		await process_frame
	check(room.selected.get("surface") == "は", "real token tap")
	room._lookup(dm.reader_word("は"))
	room._save_word()
	check(sm.is_in_wordbook("reader:は"), "particle saved")
	sm.flush_save()
	sm.load_save()
	check(sm.is_in_wordbook("reader:は"), "reload saved particle")
	room._lookup(dm.reader_word("学生"))
	room._save_word()
	await capture("04-gloss")
	room._toggle_ruby()
	check(not room.ruby, "toggle ruby")
	await process_frame
	var order_before_ans: Array[String] = _quiz_options(room)
	check(not order_before_ans.is_empty() and order_before_ans.size() == 4 and order_before_ans == initial_opts, "P1-1 quiz options intact before answering")
	room._answer(0, 1)
	room._answer(0, 2)
	await process_frame
	var order_after_q1: Array[String] = _quiz_options(room)
	check(not order_after_q1.is_empty() and order_after_q1.size() == 4 and order_after_q1 == order_before_ans, "P1-1 answering Q1 preserves quiz order")
	room._answer(1, 2)
	await process_frame
	var order_after_q2: Array[String] = _quiz_options(room)
	check(not order_after_q2.is_empty() and order_after_q2.size() == 4 and order_after_q2 == order_before_ans, "P1-1 answering Q2 preserves quiz order")
	await capture("05-quiz")
	check(room.answers == {0: 1, 1: 2}, "two answers locked")
	# P2-1: quiz feedback uses distinct semantic colors and accessible check/cross marks.
	var quiz_node: Node = room.body.find_child("Quiz", true, false)
	check(quiz_node != null and is_instance_valid(quiz_node) and not quiz_node.is_queued_for_deletion(), "P2-1 live quiz node")
	var ok_lbl: Label = null
	var bad_lbl: Label = null
	if quiz_node != null and is_instance_valid(quiz_node):
		for l: Label in quiz_node.find_children("*", "Label", true, false):
			if l.text.contains("答对了"):
				ok_lbl = l
			elif l.text.contains("正确答案"):
				bad_lbl = l
	check(ok_lbl != null and ok_lbl.text.contains("✓"), "P2-1 quiz ok mark")
	check(bad_lbl != null and bad_lbl.text.contains("✗"), "P2-1 quiz wrong mark")
	if ok_lbl != null and bad_lbl != null:
		var ok_col: Color = ok_lbl.get_theme_color("font_color")
		var bad_col: Color = bad_lbl.get_theme_color("font_color")
		check(ok_col.g > ok_col.r and bad_col.r > bad_col.g, "P2-1 quiz semantic colors")
	room._retry()
	check(room.answers.is_empty(), "retry")
	sm.grant_skip_unlock("n1")
	room.read_book(dm.get_tier("n1").chapters[-1])
	check(room.chapter == "n1-ch18", "skip unlock")
	room._toggle_ruby()
	await capture("06-advanced")
	room._lookup(dm.reader_word("しかねない"))
	room._save_word()
	room.switch_mode(true)
	check(room.tab_audio.get_theme_stylebox("normal").bg_color != room.tab_read.get_theme_stylebox("normal").bg_color, "P2-6 audio nav highlight differs")
	check(room.tab_audio.get_theme_stylebox("normal").bg_color == read_bg, "P2-6 active nav color swapped")
	room._pick_source(1)
	var p = room.player
	check(p.tracks.size() == 3 and p.tracks[2].key == "わ", "wordbook")
	# P1-4: Walkman playlist AND actual playback/replay exclude kanji reader tokens from kana MP3 fallback.
	var kanji_pl := load("res://scripts/ui/Walkman.gd")
	var saved_wb: Array = sm.data.wordbook_ids.duplicate()
	sm.data.wordbook_ids = ["reader:時", "reader:荷", "reader:しかねない", "reader:は"]
	var saved_tracks: Array[Dictionary] = p.tracks.duplicate()
	var saved_idx: int = p.index
	var saved_running: bool = p.running
	p.tracks = kanji_pl.playlist(1, "")
	for rid in ["reader:時", "reader:荷"]:
		var r_idx := -1
		for ti in p.tracks.size():
			if p.tracks[ti].id == rid:
				r_idx = ti
				break
		check(r_idx >= 0, "P1-4 %s present in playlist" % rid)
		if r_idx >= 0:
			check(not vp.has_clip(p.tracks[r_idx].key), "P1-4 Walkman excludes %s kana clip" % rid)
			vp.played_keys.clear()
			vp.stop()
			p.index = r_idx
			p.running = true
			p._play(kanji_pl.Phase.ORIGINAL)
			check(not vp.is_mp3_active() and not vp.played_keys.has(rid), "P1-4 %s actual play does not use kana MP3" % rid)
			if not vp.has_japanese_tts():
				check(p.silent_fallback and p.status.contains("默读"), "P1-4 %s enters silent fallback" % rid)
			else:
				check(vp.is_tts_active(), "P1-4 %s uses system JP TTS" % rid)
			vp.played_keys.clear()
			vp.stop()
			var r_replayed: bool = vp.replay_last()
			check(not vp.is_mp3_active() and not vp.played_keys.has(rid), "P1-4 %s replay_last does not use kana MP3" % rid)
			if not vp.has_japanese_tts():
				check(not r_replayed, "P1-4 %s replay_last stays silent without TTS" % rid)
	# Verify all 13 single-hiragana particles still play and replay their kana MP3 clips.
	var play_particles := {"は":"わ", "だ":"だ", "よ":"よ", "を":"お", "か":"か", "も":"も", "ね":"ね", "で":"で", "が":"が", "の":"の", "に":"に", "し":"し", "な":"な"}
	for pw in play_particles:
		var prd: String = play_particles[pw]
		vp.played_keys.clear()
		vp.stop()
		check(vp.play_jp("reader:" + pw, prd, true), "P1-4 particle play reader:" + pw)
		if shots:
			check(vp.is_mp3_active() and vp._player.stream != null and vp._player.stream.data == FileAccess.get_file_as_bytes(vp.get_clip_path(prd)), "P1-4 particle bytes reader:" + pw)
		vp.played_keys.clear()
		vp.stop()
		check(vp.replay_last(), "P1-4 particle replay reader:" + pw)
		if shots:
			check(vp.is_mp3_active(), "P1-4 particle replay MP3 reader:" + pw)
	# Verify non-reader fallback_text manifest lookup and use_system_voice replay preservation.
	vp.played_keys.clear()
	vp.stop()
	check(vp.play_jp("non_reader_alias_miss", "わ", true) and vp.played_keys.has("non_reader_alias_miss"), "P1-4 non-reader fallback_text preserved")
	if shots:
		check(vp.is_mp3_active(), "P1-4 non-reader fallback plays MP3")
	vp.played_keys.clear()
	vp.stop()
	var sys_ok: bool = vp.play_jp("わ", "わ", true, true)
	check(not vp.is_mp3_active() and not vp.played_keys.has("わ"), "P1-4 use_system_voice skips MP3")
	if not vp.has_japanese_tts():
		check(not sys_ok, "P1-4 use_system_voice returns false without TTS")
	vp.played_keys.clear()
	vp.stop()
	var sys_replay: bool = vp.replay_last()
	check(not vp.is_mp3_active() and not vp.played_keys.has("わ"), "P1-4 replay_last preserves use_system_voice")
	if not vp.has_japanese_tts():
		check(not sys_replay, "P1-4 replay_last use_system_voice returns false without TTS")
	p.stop()
	p.tracks = saved_tracks
	p.index = saved_idx
	p.running = saved_running
	sm.data.wordbook_ids = saved_wb
	room._pick_source(2)
	check(p.tracks.is_empty() and room.play.disabled, "empty due")
	var fsrs = load("res://scripts/core/FSRS.gd")
	var card: Dictionary = fsrs.create_card("v-n5-0005", "vocab", "N5", "例", 1000)
	sm.data.fsrs_cards[card.id] = card
	room._pick_source(2)
	check(p.tracks.size() == 1 and p.tracks[0].id == card.id, "due")
	room._pick_source(0)
	room._choose("kana-u01")
	check(p.tracks[0].key == "kana-a", "unit kana")
	await capture("07-player")
	for key in ["voice_enabled", "listening_questions"]:
		sm.data[key] = false
		p.start()
		check(not p.running and not vp.is_playing(), key)
		sm.data[key] = true
	p.speed = 0
	p.rounds = 1
	p.minutes = 1
	p.start()
	check(p.running and p.deadline.time_left > 290, "timer")
	if shots:
		check(vp.is_mp3_active() and is_equal_approx(vp._player.pitch_scale, 0.8), "real mp3")
		await create_timer(1.95).timeout
		check(p.phase == 1, "MP3 completion advances to shadow")
	else:
		p.advance()
	check(p.phase == 1 and not vp.is_playing(), "shadow")
	check(room.meaning.text == "请跟读一遍", "P1-3 shadow prompt updated")
	await capture("08-shadow")
	p.advance()
	check(p.phase == 2 and room.meaning.text != "", "Chinese")
	check(room.meaning.text.contains("清音") and not room.meaning.text.begins_with("罗马音"), "P2-6 kana chinese mnemonic")
	if not shots:
		check(p.status.contains("无中文语音"), "no Chinese TTS")
	await capture("09-chinese")
	p.advance()
	check(p.phase == 3, "repeat")
	p.skip(-1)
	p._play(3)
	p.advance()
	check(p.index == 0 and p.lap == 2, "loop")
	p.skip(-1)
	p._play(3)
	p.advance()
	check(not p.running and p.deadline.is_stopped(), "loop end")
	p.start()
	p.deadline.start(0.05)
	await create_timer(0.2).timeout
	check(not p.running and not vp.is_playing() and p.interval.is_stopped(), "deadline")
	room._pick_source(1)
	p.start()
	if not shots:
		check(p.status.contains("默读"), "missing recording and TTS")
		check(room.meaning.text == "请先默读一遍", "P1-3 silent fallback prompt updated")
	await capture("10-fallback")
	sm.toggle_listening_questions()
	check(not p.running and not vp.is_playing(), "runtime mute")
	sm.toggle_listening_questions()
	room._pick_source(0)
	p.start()
	vp.set_voice_enabled(false)
	check(not p.running and not vp.is_playing(), "voice mute stops the playlist")
	vp.set_voice_enabled(true)
	p.start()
	room.back()
	await process_frame
	check(not vp.is_playing() and not vp.is_processing(), "exit stops voice")
	notebook.select_tab(0)
	await capture("11-wordbook")
	# P1-4: NotebookModal wordbook speaker count matches Walkman offline clip count (2/3: 学生 + は).
	var wb_speaker_count := 0
	for ic in notebook.find_children("*", "Control", true, false):
		if ic.get_script() != null and ic.get_script().resource_path.ends_with("LineIcon.gd") and str(ic.get("icon_name")) == "speaker":
			wb_speaker_count += 1
	check(wb_speaker_count == 2, "P1-4 wordbook speaker icons match Walkman clips (got %d)" % wb_speaker_count)
	notebook.queue_free()
	return true
