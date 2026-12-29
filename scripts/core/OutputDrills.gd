extends RefCounted

const WORD_IDS := [
	168, 198, 199, 203, 205, 214, 283, 302, 311, 318, 327, 355,
	374, 440, 460, 562, 570, 701, 702, 88, 95, 139, 165, 251,
]
const VERBS := [1, 7, 13, 22, 29, 30, 33, 38, 42, 49, 50, 65, 66, 67]
const FORMS := ["te", "ta", "nai", "masu"]
# Cut after each listed prefix. Skip stale annotations if source text changes.
const PREFIXES := {
	"g-n5-001":["私は", "学生"], "g-n5-003":["あなたは", "学生"],
	"g-n5-005":["これは", "私の", "本"], "g-n5-009":["机の上に", "本が"],
	"g-n5-010":["本は", "机の上に"], "g-n5-013":["私は", "日本の", "音楽が"],
	"g-n5-014":["毎朝", "パンを"], "g-n5-017":["九時から", "五時まで"],
	"g-n5-018":["パン", "と", "卵", "を"], "g-n5-020":["明日", "東京へ"],
	"g-n5-024":["ここで", "写真を", "撮って"],
	"g-n4-002":["会議の前に", "資料を", "読んで"], "g-n4-003":["宿題を", "忘れて"],
	"g-n4-004":["この料理を", "食べて", "みて"], "g-n4-005":["これからも", "日本語を", "勉強して"],
	"g-n4-006":["日本語が", "だんだん", "上手に"],
	"g-n3-001":["明るい", "うちに"], "g-n3-002":["寝ている間に", "電話が"],
	"g-n3-003":["この写真を", "見るたびに", "故郷を"], "g-n3-007":["もう少しで", "遅刻する"],
	"g-n2-001":["経済の発展に", "伴って", "生活も"], "g-n2-002":["経験に応じて", "給料を"],
	"g-n2-004":["新しい法律を", "めぐって", "議論が"], "g-n2-005":["心をこめて", "手紙を"],
	"g-n1-001":["この公演を", "皮切りに", "全国ツアーが"], "g-n1-002":["三十歳を", "境に", "考え方が"],
	"g-n1-004":["調査結果を", "踏まえて", "方針を"], "g-n1-007":["他社に先駆けて", "新製品を"],
}
# Only reviewed alternatives, with particles kept on their own noun phrases.
const ALTERNATIVES := {
	"g-n5-018":["21034"],
	"g-n5-009":["102"], "g-n5-010":["102"], "g-n5-014":["102"],
	"g-n5-020":["102"], "g-n5-024":["1023"], "g-n4-002":["1023"], "g-n4-005":["1023"],
	"g-n4-006":["1023"], "g-n3-002":["102"], "g-n2-002":["102"], "g-n2-005":["102"],
	"g-n1-007":["102"], "surg-n3-2":["1023"], "surg-n3-3":["2013"],
	"surg-n2-1":["1023"], "surg-n2-2":["1023"], "surg-n2-3":["1023", "0213"],
}
const LONG_IDS := [
	"surg-n3-1", "surg-n3-2", "surg-n3-3", "surg-n3-4",
	"surg-n2-1", "surg-n2-2", "surg-n2-3", "surg-n1-1", "surg-n1-2",
]


static func deck(mode: int) -> Array[Dictionary]:
	var cards: Array[Dictionary] = []
	match mode:
		0:
			for n in WORD_IDS:
				var e := DataManager.get_vocab_by_id("v-n5-%04d" % n)
				if e.is_empty():
					continue
				var loan: bool = n == 251
				cards.append({"prompt":"咖啡（外来语）" if loan else e.surface,
					"hint":"用平假名和长音符拼写" if loan else "写出平假名读音",
					"answer":"こーひー" if loan else e.reading, "note":RoguelikeRun._clean_meaning(e)})
		1:
			for e in DataManager.verbs_core:
				if int(e.id.trim_prefix("vb-")) not in VERBS:
					continue
				for form in FORMS:
					var result := Morphology.conjugate(e, form)
					cards.append({"prompt":e.surface, "hint":"用平假名写出 " + Morphology.get_form_label(form),
						"answer":result.reading, "note":result.rule_note})
		2:
			for id in PREFIXES:
				var g := DataManager.get_grammar_by_id(id)
				if g.is_empty():
					continue
				var parts: Array = PREFIXES[id].duplicate()
				var jp := clean(g.example_jp)
				var prefix := "".join(parts)
				if jp.begins_with(prefix) and jp != prefix:
					parts.append(jp.trim_prefix(prefix))
					cards.append(sentence(g, g.example_zh, g.example_jp, parts))
		3:
			for s in DataManager.sentences:
				if s.id in LONG_IDS:
					var parts := []
					var jp := ""
					for segment in s.segments:
						jp += segment.text
						parts.append(clean(segment.text))
					cards.append(sentence(s, s.translation, jp, parts))
	return cards


static func clean(line: String) -> String:
	return line.replace("、", "").replace("。", "")


static func sentence(source: Dictionary, zh: String, jp: String, parts: Array) -> Dictionary:
	var valid := ["".join(parts)]
	for order in ALTERNATIVES.get(source.id, []):
		var answer := ""
		for digit in order:
			answer += parts[int(digit)]
		valid.append(answer)
	return {"prompt":zh, "hint":source.level + "  ·  按中文意思点选语块", "parts":parts,
		"answer":jp, "valid":valid, "id":source.id}


static func shuffled(card: Dictionary) -> Array:
	var tiles: Array = card.parts.duplicate()
	for attempt in 12:
		tiles.shuffle()
		if "".join(tiles) not in card.valid:
			return tiles
	tiles = card.parts.duplicate()
	tiles.reverse()
	return tiles
