extends Node

## Autoload: Offline JLPT 0->N1 Knowledge Base Loader & Fast Search Index (Stage 2).

var lesson_pitch: Dictionary = {}
var kana: Dictionary = {}
var vocab_by_level: Dictionary = {}
var all_vocab: Array[Dictionary] = []
var grammar_by_level: Dictionary = {}
var all_grammar: Array[Dictionary] = []
var verbs_core: Array[Dictionary] = []
var sentences: Array[Dictionary] = []
var keigo_drills: Array[Dictionary] = []
var kanji_synonym: Array[Dictionary] = []
var chapters: Array[Dictionary] = []
var roguelike_cloze: Array[Dictionary] = []
var roguelike_chunks: Array[Dictionary] = []
var curriculum: Dictionary = {}
var curriculum_tiers: Array[Dictionary] = []
var curriculum_tier_map: Dictionary = {}
var curriculum_unit_map: Dictionary = {}
var curriculum_unit_order: Dictionary = {}
var vocab_by_id: Dictionary = {}
var grammar_by_id: Dictionary = {}
# reader.json stores each token once as [reading, contextual gloss, optional vocabulary ID].
var reader: Dictionary = {}
var loaded: bool = false


func reader_data() -> Dictionary:
	if reader.is_empty():
		reader = _read_json("res://data/reader.json")
	return reader


func reader_word(surface: String) -> Dictionary:
	var spec: Array = reader_data().words.get(surface, [])
	if spec.is_empty():
		return {}
	var id: String = spec[2] if spec[2] != "" else "reader:" + surface
	return {"surface": surface, "reading": spec[0], "meaning": spec[1], "id": id,
		"source": "vocab", "level": get_vocab_by_id(id).get("level", "短文")}


func _ready() -> void:
	load_all()


func load_all() -> void:
	if loaded:
		return
	var accents = _read_json("res://data/lesson_pitch.json")
	if accents is Dictionary:
		lesson_pitch = accents.get("nuclei", {})
	var k_raw = _read_json("res://data/kana.json")
	if k_raw is Dictionary:
		kana = k_raw

	all_vocab.clear()
	vocab_by_level.clear()
	vocab_by_id.clear()
	for lv in ["N5", "N4", "N3", "N2", "N1"]:
		var arr = _read_json("res://data/vocab_%s.json" % lv.to_lower())
		var typed: Array[Dictionary] = []
		if arr is Array:
			for it in arr:
				if it is Dictionary:
					typed.append(it)
					all_vocab.append(it)
					var vid: String = str(it.get("id", ""))
					if vid != "":
						vocab_by_id[vid] = it
		vocab_by_level[lv] = typed

	all_grammar.clear()
	grammar_by_level.clear()
	grammar_by_id.clear()
	for lv in ["N5", "N4", "N3", "N2", "N1"]:
		var arr = _read_json("res://data/grammar_%s.json" % lv.to_lower())
		var typed: Array[Dictionary] = []
		if arr is Array:
			for it in arr:
				if it is Dictionary:
					# Keep player-facing grammar copy consistent even when legacy data
					# contains half-width punctuation or a lone separator.
					it["meaning"] = str(it.get("meaning", "")).replace("?", "？").replace("!", "！").replace(":", "：")
					it["example_zh"] = str(it.get("example_zh", "")).replace("?", "？").replace("!", "！").replace(":", "：")
					if str(it.get("connection", "")).strip_edges() == "—":
						it["connection"] = ""
					typed.append(it)
					all_grammar.append(it)
					var gid: String = str(it.get("id", ""))
					if gid != "":
						grammar_by_id[gid] = it
		grammar_by_level[lv] = typed

	verbs_core.clear()
	var v_raw = _read_json("res://data/verbs_core.json")
	if v_raw is Array:
		for it in v_raw:
			if it is Dictionary:
				verbs_core.append(it)

	sentences.clear()
	var s_raw = _read_json("res://data/sentences.json")
	if s_raw is Array:
		for it in s_raw:
			if it is Dictionary:
				sentences.append(it)

	keigo_drills.clear()
	var kg_raw = _read_json("res://data/keigo_drills.json")
	if kg_raw is Array:
		for it in kg_raw:
			if it is Dictionary:
				keigo_drills.append(it)

	kanji_synonym.clear()
	var ks_raw = _read_json("res://data/kanji_synonym.json")
	if ks_raw is Array:
		for it in ks_raw:
			if it is Dictionary:
				kanji_synonym.append(it)

	chapters.clear()
	var c_raw = _read_json("res://data/chapters.json")
	if c_raw is Array:
		for it in c_raw:
			if it is Dictionary:
				chapters.append(it)

	roguelike_cloze.clear()
	roguelike_chunks.clear()
	var dr_raw = _read_json("res://data/roguelike_drills.json")
	if dr_raw is Dictionary:
		for it in dr_raw.get("cloze", []):
			if it is Dictionary:
				roguelike_cloze.append(it)
		for it in dr_raw.get("chunks", []):
			if it is Dictionary:
				roguelike_chunks.append(it)

	curriculum = {}
	curriculum_tiers.clear()
	curriculum_tier_map.clear()
	curriculum_unit_map.clear()
	curriculum_unit_order.clear()
	var cur_raw = _read_json("res://data/curriculum.json")
	if cur_raw is Dictionary:
		curriculum = cur_raw
		for raw_t in cur_raw.get("tiers", []):
			if not (raw_t is Dictionary):
				continue
			var td: Dictionary = raw_t
			var tid: String = str(td.get("id", ""))
			curriculum_tiers.append(td)
			curriculum_tier_map[tid] = td
			var order_list: Array[String] = []
			for raw_ch in td.get("chapters", []):
				if not (raw_ch is Dictionary):
					continue
				for raw_u in (raw_ch as Dictionary).get("units", []):
					if not (raw_u is Dictionary):
						continue
					var ud: Dictionary = raw_u
					var uid: String = str(ud.get("id", ""))
					if uid != "":
						curriculum_unit_map[uid] = ud
						order_list.append(uid)
			curriculum_unit_order[tid] = order_list

	loaded = true


func _read_json(path: String):
	if not FileAccess.file_exists(path):
		push_error("Missing data file: " + path)
		return null
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var txt: String = f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(txt)
	if parsed == null:
		push_error("Invalid JSON in: " + path)
	return parsed


func get_vocab_count() -> int:
	return all_vocab.size()


func get_grammar_count() -> int:
	return all_grammar.size()


func get_total_stages_count() -> int:
	var n: int = 0
	for ch in chapters:
		n += (ch.get("stages", []) as Array).size()
	return n


func get_pitch_pairs() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for it in kana.get("pitch_pairs", []):
		if it is Dictionary:
			out.append(it)
	return out


func get_basic_kana() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for it in kana.get("basic", []):
		if it is Dictionary:
			out.append(it)
	return out


func get_dakuten_kana() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for it in kana.get("dakuten", []):
		if it is Dictionary:
			out.append(it)
	return out


func get_yoon_kana() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for it in kana.get("yoon", []):
		if it is Dictionary:
			out.append(it)
	return out


func get_verbs_for_level(level: String, forms: Array) -> Array[Dictionary]:
	var need_zaru: bool = forms.has("zaru_wo_enai")
	var need_adv: bool = forms.has("adverb")
	var pool: Array[Dictionary] = []
	for v in verbs_core:
		var grp: String = str(v.get("group", ""))
		var lv: String = str(v.get("level", "N5"))
		if need_adv and (grp == "i_adj" or grp == "i_adj_ii" or grp == "na_adj"):
			pool.append(v)
		elif not need_adv and (grp == "i_adj" or grp == "i_adj_ii" or grp == "na_adj"):
			continue
		elif need_zaru and grp in ["godan", "ichidan", "suru", "suru_compound", "kuru"]:
			if lv in ["N3", "N2", "N1"] or grp in ["suru", "kuru"]:
				pool.append(v)
		elif lv == level:
			pool.append(v)
	if pool.size() < 4:
		for v in verbs_core:
			var grp: String = str(v.get("group", ""))
			if grp in ["godan", "godan_iku", "ichidan", "kuru", "suru", "suru_compound"]:
				pool.append(v)
	return pool


func get_grammar_for_level(level: String) -> Array[Dictionary]:
	var lv: String = level.to_upper()
	if grammar_by_level.has(lv):
		var arr: Array[Dictionary] = grammar_by_level[lv]
		if arr.size() > 0:
			return arr
	return grammar_by_level.get("N5", [])


func get_sentences_for_level(level: String) -> Array[Dictionary]:
	var lv: String = level.to_upper()
	var out: Array[Dictionary] = []
	for s in sentences:
		if str(s.get("level", "")).to_upper() == lv:
			out.append(s)
	return out if not out.is_empty() else sentences


func get_keigo_for_level(level: String) -> Array[Dictionary]:
	var lv: String = level.to_upper()
	var out: Array[Dictionary] = []
	for k in keigo_drills:
		if str(k.get("level", "")).to_upper() == lv:
			out.append(k)
	return out if not out.is_empty() else keigo_drills


func get_kanji_synonym_for_level(level: String) -> Array[Dictionary]:
	var lv: String = level.to_upper()
	var out: Array[Dictionary] = []
	for k in kanji_synonym:
		if str(k.get("level", "")).to_upper() == lv:
			out.append(k)
	return out if not out.is_empty() else kanji_synonym


func get_roguelike_cloze_for_level(level: String) -> Array[Dictionary]:
	var lv: String = level.to_upper()
	var out: Array[Dictionary] = []
	for c in roguelike_cloze:
		if str(c.get("level", "")).to_upper() == lv:
			out.append(c)
	return out if not out.is_empty() else roguelike_cloze


func get_roguelike_chunks_for_level(level: String) -> Array[Dictionary]:
	var lv: String = level.to_upper()
	var out: Array[Dictionary] = []
	for c in roguelike_chunks:
		if str(c.get("level", "")).to_upper() == lv:
			out.append(c)
	return out if not out.is_empty() else roguelike_chunks


func search_vocab(query: String, level_filter: String = "ALL", limit: int = 40, offset: int = 0) -> Array[Dictionary]:
	var q: String = query.strip_edges().to_lower()
	var out: Array[Dictionary] = []
	var src: Array[Dictionary] = all_vocab if level_filter == "ALL" else vocab_by_level.get(level_filter, [])
	var skipped: int = 0
	for item in src:
		var matched: bool = false
		if q == "":
			matched = true
		else:
			var s: String = str(item.get("surface", "")).to_lower()
			var r: String = str(item.get("reading", "")).to_lower()
			var m: String = str(item.get("meaning", "")).to_lower()
			if s.contains(q) or r.contains(q) or m.contains(q):
				matched = true
		if matched:
			if skipped < offset:
				skipped += 1
				continue
			out.append(item)
			if out.size() >= limit:
				break
	return out


func search_grammar(query: String, level_filter: String = "ALL", limit: int = 40, offset: int = 0) -> Array[Dictionary]:
	var q: String = query.strip_edges().to_lower()
	var out: Array[Dictionary] = []
	var src: Array[Dictionary] = all_grammar if level_filter == "ALL" else grammar_by_level.get(level_filter, [])
	var skipped: int = 0
	for item in src:
		var matched: bool = false
		if q == "":
			matched = true
		else:
			var p: String = str(item.get("pattern", "")).to_lower()
			var m: String = str(item.get("meaning", "")).to_lower()
			var c: String = str(item.get("connection", "")).to_lower()
			if p.contains(q) or m.contains(q) or c.contains(q):
				matched = true
		if matched:
			if skipped < offset:
				skipped += 1
				continue
			out.append(item)
			if out.size() >= limit:
				break
	return out


func find_stage(stage_id: String) -> Dictionary:
	for ch in chapters:
		for st in ch.get("stages", []):
			if st is Dictionary and str(st.get("id", "")) == stage_id:
				return st
	return {}


func find_chapter_for_stage(stage_id: String) -> Dictionary:
	for ch in chapters:
		for st in ch.get("stages", []):
			if st is Dictionary and str(st.get("id", "")) == stage_id:
				return ch
	return chapters[0] if chapters.size() > 0 else {}


# --- V6.0 Four-Tier Curriculum Lookups ---

func get_curriculum_tiers() -> Array[Dictionary]:
	load_all()
	return curriculum_tiers


func get_tier(tier_id: String) -> Dictionary:
	load_all()
	return curriculum_tier_map.get(tier_id.to_lower(), {})


func get_unit(unit_id: String) -> Dictionary:
	load_all()
	return curriculum_unit_map.get(unit_id, {})


func get_tier_unit_ids(tier_id: String) -> Array[String]:
	load_all()
	var arr = curriculum_unit_order.get(tier_id.to_lower(), [])
	var out: Array[String] = []
	if arr is Array:
		for x in arr:
			out.append(str(x))
	return out


func get_next_unit_id(unit_id: String) -> String:
	var u: Dictionary = get_unit(unit_id)
	if u.is_empty():
		return ""
	var tid: String = str(u.get("tier", ""))
	var ids: Array[String] = get_tier_unit_ids(tid)
	var idx: int = ids.find(unit_id)
	if idx >= 0 and idx + 1 < ids.size():
		return ids[idx + 1]
	return ""


func get_prev_unit_ids(unit_id: String) -> Array[String]:
	var u: Dictionary = get_unit(unit_id)
	if u.is_empty():
		return []
	var tid: String = str(u.get("tier", ""))
	var ids: Array[String] = get_tier_unit_ids(tid)
	var idx: int = ids.find(unit_id)
	var out: Array[String] = []
	for i in range(maxi(0, idx)):
		out.append(ids[i])
	return out


func get_vocab_by_id(vid: String) -> Dictionary:
	load_all()
	return vocab_by_id.get(vid, {})


func get_grammar_by_id(gid: String) -> Dictionary:
	load_all()
	return grammar_by_id.get(gid, {})


func get_curriculum_unit_count() -> int:
	load_all()
	return curriculum_unit_map.size()


func get_curriculum_chapter_count() -> int:
	load_all()
	var total: int = 0
	for t in curriculum_tiers:
		total += (t.get("chapters", []) as Array).size()
	return total
