extends SceneTree

## V9.0 Full 10-Screen Vulkan 540x960 QA Screenshot Capture
const OUT_DIR: String = "res://godot_v9_qa/"

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	call_deferred("_run_all")

func _wait_frames(n: int = 12) -> void:
	for _i in range(n):
		await process_frame

func _save_shot(filename: String) -> void:
	await _wait_frames(14)
	var img: Image = root.get_texture().get_image()
	if img == null or img.is_empty():
		push_error("Empty image for " + filename)
		return
	var err := img.save_png(ProjectSettings.globalize_path(OUT_DIR + filename))
	if err == OK:
		print("[V9 QA SHOT OK] %s (%dx%d)" % [filename, img.get_width(), img.get_height()])
	else:
		push_error("Save failed for %s: %s" % [filename, error_string(err)])

func _run_all() -> void:
	var dm: Node = root.get_node("DataManager")
	var sm: Node = root.get_node("SaveManager")
	var rl: Node = root.get_node("RoguelikeRun")
	dm.call("load_all")
	var orig_save: Dictionary = (sm.get("data") as Dictionary).duplicate(true)
	var fake_save: Dictionary = sm.call("default_save")
	fake_save["shards"] = 1280
	fake_save["selected_class_id"] = "flash"
	fake_save["current_tier"] = "n5"
	fake_save["current_unit_id"] = "n5-u01"
	fake_save["tutorial_seen"] = true
	fake_save["wordbook_ids"] = ["v-n5-0001", "v-n5-0002", "v-n5-0003"]
	sm.set("data", fake_save)

	# 01 Title
	change_scene_to_file("res://scenes/TitleScene.tscn")
	await _save_shot("01_v9_title.png")

	# 02 Hub
	change_scene_to_file("res://scenes/CampaignMapScene.tscn")
	await _save_shot("02_v9_hub.png")

	# 03 Curriculum drawer
	if current_scene != null:
		current_scene.call("open_curriculum_drawer", "n5", 0)
	await _save_shot("03_v9_curriculum_drawer.png")

	# 04 Unit preview vocab
	if current_scene != null:
		current_scene.call("open_unit_preview", "n5-u01", 0)
	await _save_shot("04_v9_unit_preview_vocab.png")

	# 05 Unit preview grammar
	if current_scene != null:
		var old_m := current_scene.get_node_or_null("_UnitPreviewModal")
		if old_m != null: old_m.queue_free()
		await _wait_frames(2)
		current_scene.call("open_unit_preview", "n5-u01", 1)
	await _save_shot("05_v9_unit_preview_grammar.png")

	# 06 Skip exam modal
	if current_scene != null:
		var preview := current_scene.get_node_or_null("_UnitPreviewModal")
		if preview != null: preview.queue_free()
		await _wait_frames(3)
		current_scene.call("close_tower_drawer")
		await _wait_frames(2)
		current_scene.call("open_curriculum_drawer", "n3", 0)
		await _wait_frames(4)
		current_scene.call("open_skip_exam_modal", "n3")
	await _save_shot("06_v9_skip_exam.png")

	# 07 Run map
	rl.call("start_unit_run", "n5-u01", 20266005)
	rl.set("current_node_type", "normal")
	rl.set("current_floor", 0)
	rl.set("ultimate_charge", 75.0)
	change_scene_to_file("res://scenes/RunMapScene.tscn")
	await _save_shot("07_v9_run_map.png")

	# 08 Battle (normal vocab card, clean paper-cut showdown)
	rl.set("current_floor", 2)
	rl.set("combo", 5)
	rl.set("ultimate_charge", 75.0)
	change_scene_to_file("res://scenes/DungeonBattleScene.tscn")
	await _wait_frames(10)
	if current_scene != null:
		current_scene.call("force_load_question_type", "vocab_jp2zh")
		current_scene.set("_time_max", 6.8)
		current_scene.set("_time_left", 5.2)
		current_scene.set("_flash_ratio", 0.44)
	await _save_shot("08_v9_battle_normal.png")

	# 09 Bounty tower
	rl.set("active", false)
	change_scene_to_file("res://scenes/BountyTowerScene.tscn")
	await _save_shot("09_v9_bounty_tower.png")

	# 10 Notebook
	var packed: PackedScene = load("res://scenes/NotebookModal.tscn") as PackedScene
	if packed != null and current_scene != null:
		var nb := packed.instantiate() as Control
		current_scene.add_child(nb)
	await _save_shot("10_v9_notebook.png")

	sm.set("data", orig_save)
	sm.call("save")
	print("[V9 QA DONE] 10 Vulkan screenshots saved to " + ProjectSettings.globalize_path(OUT_DIR))
	quit(0)
