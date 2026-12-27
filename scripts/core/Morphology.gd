class_name Morphology
extends RefCounted

## Pure programmatic Japanese morphology engine (N5 -> N1) with two-step stem/ending assembly.

const FORM_META: Dictionary = {
	"masu": {"label": "ます形（礼貌）", "short": "ます形", "level": "N5"},
	"te": {"label": "て形（连接/请求）", "short": "て形", "level": "N5"},
	"ta": {"label": "た形（过去简体）", "short": "た形", "level": "N5"},
	"nai": {"label": "ない形（否定简体）", "short": "ない形", "level": "N5"},
	"potential": {"label": "可能形（能够…）", "short": "可能形", "level": "N4"},
	"volitional": {"label": "意向形（…吧）", "short": "意向形", "level": "N4"},
	"ba": {"label": "ば形（假定条件）", "short": "ば形", "level": "N4"},
	"imperative": {"label": "命令形", "short": "命令形", "level": "N4"},
	"adverb": {"label": "副词形（く/に）", "short": "副词形", "level": "N5"},
	"passive": {"label": "被动形（被…）", "short": "被动形", "level": "N3"},
	"causative": {"label": "使役形（让…）", "short": "使役形", "level": "N3"},
	"causative_passive": {"label": "使役被动（被迫…）", "short": "使役被动", "level": "N3"},
	"zaru_wo_enai": {"label": "N1 ざるを得ない（不得不）", "short": "ざるを得ない", "level": "N1"},
}

const GROUP_LABEL: Dictionary = {
	"godan": "五段动词",
	"godan_iku": "五段动词（行く例外）",
	"ichidan": "一段动词",
	"kuru": "カ变动词",
	"suru": "サ变动词",
	"suru_compound": "サ变复合动词",
	"i_adj": "い形容词",
	"i_adj_ii": "い形容词（いい例外）",
	"na_adj": "な形容词",
}

const GODAN_ROWS: Dictionary = {
	"う": {"a": "わ", "i": "い", "e": "え", "o": "お", "te_s": "っ", "te_e": "て", "ta_e": "た"},
	"つ": {"a": "た", "i": "ち", "e": "て", "o": "と", "te_s": "っ", "te_e": "て", "ta_e": "た"},
	"る": {"a": "ら", "i": "り", "e": "れ", "o": "ろ", "te_s": "っ", "te_e": "て", "ta_e": "た"},
	"く": {"a": "か", "i": "き", "e": "け", "o": "こ", "te_s": "い", "te_e": "て", "ta_e": "た"},
	"ぐ": {"a": "が", "i": "ぎ", "e": "げ", "o": "ご", "te_s": "い", "te_e": "で", "ta_e": "だ"},
	"む": {"a": "ま", "i": "み", "e": "め", "o": "も", "te_s": "ん", "te_e": "で", "ta_e": "だ"},
	"ぶ": {"a": "ば", "i": "び", "e": "べ", "o": "ぼ", "te_s": "ん", "te_e": "で", "ta_e": "だ"},
	"ぬ": {"a": "な", "i": "に", "e": "ね", "o": "の", "te_s": "ん", "te_e": "で", "ta_e": "だ"},
	"す": {"a": "さ", "i": "し", "e": "せ", "o": "そ", "te_s": "し", "te_e": "て", "ta_e": "た"},
}


static func get_form_label(form: String) -> String:
	var meta: Dictionary = FORM_META.get(form, {})
	return str(meta.get("label", form))


static func get_form_short(form: String) -> String:
	var meta: Dictionary = FORM_META.get(form, {})
	return str(meta.get("short", form))


static func get_group_label(group: String) -> String:
	return str(GROUP_LABEL.get(group, group))


static func conjugate_parts(lexeme: Dictionary, form: String) -> Dictionary:
	var s: String = str(lexeme.get("surface", ""))
	var r: String = str(lexeme.get("reading", s))
	var grp: String = str(lexeme.get("group", "godan"))
	var s_stem: String = s.substr(0, maxi(0, s.length() - 1))
	var r_stem: String = r.substr(0, maxi(0, r.length() - 1))
	var last: String = s.right(1)

	var out_stem: String = s
	var out_end: String = ""
	var out_read: String = r
	var rule_note: String = ""

	if grp == "ichidan":
		out_stem = s_stem
		match form:
			"masu":
				out_end = "ます"; out_read = r_stem + "ます"; rule_note = "一段动词去「る」直接接「ます」。"
			"te":
				out_end = "て"; out_read = r_stem + "て"; rule_note = "一段动词无音便，去「る」直接接「て」。"
			"ta":
				out_end = "た"; out_read = r_stem + "た"; rule_note = "一段动词去「る」直接接「た」。"
			"nai":
				out_end = "ない"; out_read = r_stem + "ない"; rule_note = "一段动词去「る」直接接「ない」。"
			"potential":
				out_end = "られる"; out_read = r_stem + "られる"; rule_note = "一段动词规范可能形：去「る」加「られる」。"
			"volitional":
				out_end = "よう"; out_read = r_stem + "よう"; rule_note = "一段动词意向形：去「る」加「よう」。"
			"ba":
				out_end = "れば"; out_read = r_stem + "れば"; rule_note = "一段动词假定形：去「る」加「れば」。"
			"imperative":
				out_end = "ろ"; out_read = r_stem + "ろ"; rule_note = "一段动词命令形：去「る」加「ろ」。"
			"passive":
				out_end = "られる"; out_read = r_stem + "られる"; rule_note = "一段动词被动形：去「る」加「られる」。"
			"causative":
				out_end = "させる"; out_read = r_stem + "させる"; rule_note = "一段动词使役形：去「る」加「させる」。"
			"causative_passive":
				out_end = "させられる"; out_read = r_stem + "させられる"; rule_note = "一段动词使役被动：去「る」加「させられる」。"
			"zaru_wo_enai":
				out_end = "ざるを得ない"; out_read = r_stem + "ざるをえない"; rule_note = "一段动词未然形同词干，直接接「ざるを得ない」。"

	elif grp == "godan" or grp == "godan_iku":
		var row: Dictionary = GODAN_ROWS.get(last, {})
		if not row.is_empty():
			var te_s: String = "っ" if grp == "godan_iku" else str(row["te_s"])
			var te_e: String = "て" if grp == "godan_iku" else str(row["te_e"])
			var ta_e: String = "た" if grp == "godan_iku" else str(row["ta_e"])
			match form:
				"masu":
					out_stem = s_stem + str(row["i"]); out_end = "ます"; out_read = r_stem + str(row["i"]) + "ます"
					rule_note = "五段「%s」行连用形变为「%s」段，再接「ます」。" % [last, str(row["i"])]
				"te":
					out_stem = s_stem + te_s; out_end = te_e; out_read = r_stem + te_s + te_e
					if grp == "godan_iku":
						rule_note = "特例！「行く」不走い音便，必须促音变为「行っ＋て → 行って」。"
					else:
						rule_note = "五段「%s」行接て形：%s音便 → 「%s」＋「%s」。" % [last, _onbin_name(te_s), te_s, te_e]
				"ta":
					out_stem = s_stem + te_s; out_end = ta_e; out_read = r_stem + te_s + ta_e
					if grp == "godan_iku":
						rule_note = "特例！「行く」过去形必须促音变为「行っ＋た → 行った」。"
					else:
						rule_note = "五段「%s」行接た形：%s音便 → 「%s」＋「%s」。" % [last, _onbin_name(te_s), te_s, ta_e]
				"nai":
					out_stem = s_stem + str(row["a"]); out_end = "ない"; out_read = r_stem + str(row["a"]) + "ない"
					rule_note = "五段「%s」行未然形变为「%s」段（注意う→わ），再接「ない」。" % [last, str(row["a"])]
				"potential":
					out_stem = s_stem + str(row["e"]); out_end = "る"; out_read = r_stem + str(row["e"]) + "る"
					rule_note = "五段「%s」行变为「%s」段加「る」。" % [last, str(row["e"])]
				"volitional":
					out_stem = s_stem + str(row["o"]); out_end = "う"; out_read = r_stem + str(row["o"]) + "う"
					rule_note = "五段「%s」行变为「%s」段加长音「う」。" % [last, str(row["o"])]
				"ba":
					out_stem = s_stem + str(row["e"]); out_end = "ば"; out_read = r_stem + str(row["e"]) + "ば"
					rule_note = "五段「%s」行变为「%s」段加「ば」。" % [last, str(row["e"])]
				"imperative":
					out_stem = s_stem + str(row["e"]); out_end = ""; out_read = r_stem + str(row["e"])
					rule_note = "五段「%s」行直接变为「%s」段构成命令形。" % [last, str(row["e"])]
				"passive":
					out_stem = s_stem + str(row["a"]); out_end = "れる"; out_read = r_stem + str(row["a"]) + "れる"
					rule_note = "五段「%s」行未然形「%s」段加「れる」。" % [last, str(row["a"])]
				"causative":
					out_stem = s_stem + str(row["a"]); out_end = "せる"; out_read = r_stem + str(row["a"]) + "せる"
					rule_note = "五段「%s」行未然形「%s」段加「せる」。" % [last, str(row["a"])]
				"causative_passive":
					if last == "す":
						out_stem = s_stem + "さ"; out_end = "せられる"; out_read = r_stem + "させられる"
						rule_note = "「す」行五段使役被动不能约音，必须写作「させられる」。"
					else:
						out_stem = s_stem + str(row["a"]); out_end = "せられる"; out_read = r_stem + str(row["a"]) + "せられる"
						rule_note = "五段未然形「%s」段＋「せられる」（口语亦常见约音）。" % str(row["a"])
				"zaru_wo_enai":
					out_stem = s_stem + str(row["a"]); out_end = "ざるを得ない"; out_read = r_stem + str(row["a"]) + "ざるをえない"
					rule_note = "五段未然形「%s」段＋「ざるを得ない」。" % str(row["a"])

	elif grp == "kuru":
		var ps: String = s.substr(0, maxi(0, s.length() - 2))
		var pr: String = r.substr(0, maxi(0, r.length() - 2))
		match form:
			"masu":
				out_stem = ps + "来(き)"; out_end = "ます"; out_read = pr + "きます"; rule_note = "カ变「来る」ます形读「きます」。"
			"te":
				out_stem = ps + "来(き)"; out_end = "て"; out_read = pr + "きて"; rule_note = "カ变「来る」て形读「きて」。"
			"ta":
				out_stem = ps + "来(き)"; out_end = "た"; out_read = pr + "きた"; rule_note = "カ变「来る」た形读「きた」。"
			"nai":
				out_stem = ps + "来(こ)"; out_end = "ない"; out_read = pr + "こない"; rule_note = "カ变「来る」ない形切换为「こない」！不是きない。"
			"potential":
				out_stem = ps + "来(こ)"; out_end = "られる"; out_read = pr + "こられる"; rule_note = "カ变可能形读作「こられる」。"
			"volitional":
				out_stem = ps + "来(こ)"; out_end = "よう"; out_read = pr + "こよう"; rule_note = "カ变意向形读作「こよう」。"
			"ba":
				out_stem = ps + "来(く)"; out_end = "れば"; out_read = pr + "くれば"; rule_note = "カ变假定形读作「くれば」。"
			"passive":
				out_stem = ps + "来(こ)"; out_end = "られる"; out_read = pr + "こられる"; rule_note = "カ变被动形读作「こられる」。"
			"causative":
				out_stem = ps + "来(こ)"; out_end = "させる"; out_read = pr + "こさせる"; rule_note = "カ变使役形读作「こさせる」。"
			"causative_passive":
				out_stem = ps + "来(こ)"; out_end = "させられる"; out_read = pr + "こさせられる"; rule_note = "カ变使役被动读作「こさせられる」。"
			"zaru_wo_enai":
				out_stem = ps + "来(こ)"; out_end = "ざるを得ない"; out_read = pr + "こざるをえない"; rule_note = "カ变接ざるを得ない读作「こざるをえない」。"

	elif grp == "suru" or grp == "suru_compound":
		var bs: String = s.substr(0, maxi(0, s.length() - 2))
		var br: String = r.substr(0, maxi(0, r.length() - 2))
		match form:
			"masu":
				out_stem = bs + "し"; out_end = "ます"; out_read = br + "します"; rule_note = "サ变动词变为「し＋ます」。"
			"te":
				out_stem = bs + "し"; out_end = "て"; out_read = br + "して"; rule_note = "サ变动词变为「し＋て」。"
			"ta":
				out_stem = bs + "し"; out_end = "た"; out_read = br + "した"; rule_note = "サ变动词变为「し＋た」。"
			"nai":
				out_stem = bs + "し"; out_end = "ない"; out_read = br + "しない"; rule_note = "サ变动词变为「し＋ない」。"
			"potential":
				out_stem = bs + "でき"; out_end = "る"; out_read = br + "できる"; rule_note = "サ变动词可能形直接变为「できる」。"
			"volitional":
				out_stem = bs + "し"; out_end = "よう"; out_read = br + "しよう"; rule_note = "サ变动词意向形：「しよう」。"
			"ba":
				out_stem = bs + "す"; out_end = "れば"; out_read = br + "すれば"; rule_note = "サ变动词假定形：「すれば」。"
			"passive":
				out_stem = bs + "さ"; out_end = "れる"; out_read = br + "される"; rule_note = "サ变动词被动形：「される」。"
			"causative":
				out_stem = bs + "さ"; out_end = "せる"; out_read = br + "させる"; rule_note = "サ变动词使役形：「させる」。"
			"causative_passive":
				out_stem = bs + "さ"; out_end = "せられる"; out_read = br + "させられる"; rule_note = "サ变动词使役被动：「させられる」。"
			"zaru_wo_enai":
				out_stem = bs + "せ"; out_end = "ざるを得ない"; out_read = br + "せざるをえない"; rule_note = "N1必考！サ变接「ざるを得ない」必须用古语未然形「せ」。"

	elif grp == "i_adj" or grp == "i_adj_ii":
		var base_s: String = "よ" if grp == "i_adj_ii" else s_stem
		var base_r: String = "よ" if grp == "i_adj_ii" else r_stem
		var ii_note: String = "「いい」变形必须先还原原型「よい」！" if grp == "i_adj_ii" else "い形容词去「い」变形。"
		match form:
			"nai":
				out_stem = base_s + "く"; out_end = "ない"; out_read = base_r + "くない"; rule_note = ii_note + " 加「くない」。"
			"ta":
				out_stem = base_s + "か"; out_end = "った"; out_read = base_r + "かった"; rule_note = ii_note + " 加「かった」。"
			"te":
				out_stem = base_s + "く"; out_end = "て"; out_read = base_r + "くて"; rule_note = ii_note + " 加「くて」。"
			"adverb":
				out_stem = base_s; out_end = "く"; out_read = base_r + "く"; rule_note = ii_note + " 加「く」修饰动词。"
			"ba":
				out_stem = base_s + "け"; out_end = "れば"; out_read = base_r + "ければ"; rule_note = ii_note + " 加「ければ」。"

	elif grp == "na_adj":
		out_stem = s
		match form:
			"nai":
				out_end = "じゃない"; out_read = r + "じゃない"; rule_note = "な形容词否定：词干直接加「じゃない」。"
			"ta":
				out_end = "だった"; out_read = r + "だった"; rule_note = "な形容词过去：词干直接加「だった」。"
			"te":
				out_end = "で"; out_read = r + "で"; rule_note = "な形容词连接：词干直接加「で」。"
			"adverb":
				out_end = "に"; out_read = r + "に"; rule_note = "な形容词副词化：词干加「に」修饰动词。"

	# Clean surface without furigana helper parentheses
	var clean_stem: String = out_stem.replace("(き)", "").replace("(こ)", "").replace("(く)", "")
	return {
		"stem": out_stem,
		"clean_stem": clean_stem,
		"ending": out_end,
		"surface": clean_stem + out_end,
		"reading": out_read,
		"form": form,
		"rule_note": rule_note,
	}


static func conjugate(lexeme: Dictionary, form: String) -> Dictionary:
	return conjugate_parts(lexeme, form)


static func generate_forge_puzzle(lexeme: Dictionary, form: String) -> Dictionary:
	var target: Dictionary = conjugate_parts(lexeme, form)
	var s: String = str(lexeme.get("surface", ""))
	var grp: String = str(lexeme.get("group", "godan"))
	var s_stem: String = s.substr(0, maxi(0, s.length() - 1))
	var correct_stem: String = str(target["stem"])
	var correct_end: String = str(target["ending"])

	# Build stem candidates (3 options)
	var stem_opts: Array[Dictionary] = [
		{"text": correct_stem, "correct": true, "reason": "词干音便正确！" + str(target["rule_note"])}
	]
	var stem_pool: Array[Array] = []

	if grp == "godan_iku" and (form == "te" or form == "ta"):
		stem_pool.append([s_stem + "い", "「行く」是特例！く行五段本该い音便，但「行く」必须促音变「行っ」。"])
		stem_pool.append([s_stem + "ん", "撥音「ん」只属于 む・ぶ・ぬ 行五段，「行く」是促音「っ」。"])
	elif grp == "godan":
		var last: String = s.right(1)
		var row: Dictionary = GODAN_ROWS.get(last, {})
		if form == "te" or form == "ta":
			stem_pool.append([s_stem + "っ", "促音「っ」只用于 う・つ・る 行五段与例外词「行く」。"])
			stem_pool.append([s_stem + "い", "い音便只用于 く・ぐ 行五段（注意「行く」除外）。"])
			stem_pool.append([s_stem + "ん", "拨音「ん」只用于 む・ぶ・ぬ 行五段。"])
			stem_pool.append([s_stem, "假一段陷阱！「%s」是五段动词，不能直接去掉词尾。" % s])
		else:
			if not row.is_empty():
				for k in ["a", "i", "e", "o"]:
					var cand: String = s_stem + str(row[k])
					if cand != correct_stem:
						stem_pool.append([cand, "段位切换有误！核对「%s」目标活用所需的五十音段。" % get_form_short(form)])
			stem_pool.append([s_stem, "这是五段动词，不能像一段动词那样直接去词尾。"])
	elif grp == "ichidan":
		stem_pool.append([s_stem + "っ", "「%s」是一段动词，不需要五段促音变「っ」。" % s])
		stem_pool.append([s_stem + "ら", "一段动词去「る」即可，不需要再补「ら」。"])
		stem_pool.append([s_stem + "り", "一段动词不是五段る行，直接去掉「る」就好。"])
	elif grp == "kuru":
		var ps: String = s.substr(0, maxi(0, s.length() - 2))
		stem_pool.append([ps + "来(き)", "注意「来る」读音切换：ます/て/た→き，ない/可能/意向/被动→こ，ば→く。"])
		stem_pool.append([ps + "来(こ)", "这里需要核对「来る」在该活用下的正确读音！"])
		stem_pool.append([ps + "来(く)", "「く」读音用于辞书形与ば形（くれば）。"])
	elif grp == "suru" or grp == "suru_compound":
		var bs: String = s.substr(0, maxi(0, s.length() - 2))
		stem_pool.append([bs + "し", "サ变动词「し」用于 ます/て/た/ない/よう；接 ざるを得ない 必须用「せ」!"])
		stem_pool.append([bs + "さ", "「さ」用于被动(される)与使役(させる)。"])
		stem_pool.append([bs + "す", "「す」用于ば形(すれば)。"])
		stem_pool.append([bs + "せ", "古语未然形「せ」专用于「せざるを得ない」等 N1 书面表达。"])
	elif grp == "i_adj_ii":
		stem_pool.append(["い", "「いい」发生活用时必须先还原为原型「よい」！"])
		stem_pool.append(["いく", "不是「いく」，应为原型「よ」→「よく／よか／よけ」。"])
	elif grp == "i_adj":
		stem_pool.append([s_stem + "い", "い形容词活用要先去掉词尾「い」。"])
		stem_pool.append([s_stem + "な", "い形容词不能混用な形容词变化。"])
		stem_pool.append([s_stem + "か", "「か」用于过去形「かった」。"])
	elif grp == "na_adj":
		stem_pool.append([s + "く", "な形容词不是い形容词，不能加「く」。"])
		stem_pool.append([s + "か", "な形容词过去形是「だった」，不是「かった」。"])

	for item in stem_pool:
		if stem_opts.size() >= 3:
			break
		var txt: String = str(item[0])
		if _contains_text(stem_opts, txt):
			continue
		stem_opts.append({"text": txt, "correct": false, "reason": str(item[1])})

	# Build ending candidates (3 options)
	var end_opts: Array[Dictionary] = [
		{"text": correct_end if correct_end != "" else "（无词尾）", "correct": true, "reason": "活用尾装配完美！" + str(target["rule_note"])}
	]
	var end_pool: Array[Array] = []
	match form:
		"te":
			end_pool = [["で", "浊音「で」只配合 ぐ(い) 与 む・ぶ・ぬ(ん) 音便！"], ["た", "那是过去形「た」，本题需要的是「て形」。"], ["くて", "「くて」是い形容词专用て形词尾。"]]
		"ta":
			end_pool = [["だ", "浊音「だ」只配合 ぐ(い) 与 む・ぶ・ぬ(ん) 音便！"], ["て", "本题要求过去形「た形」，不是「て形」。"], ["った", "注意区分是否需要额外促音。"]]
		"masu":
			end_pool = [["ません", "本题要求肯定礼貌ます形。"], ["ました", "本题要求非过去ます形。"]]
		"nai":
			end_pool = [["なく", "那是副词/连接态，本题要求「ない形」。"], ["じゃない", "「じゃない」只用于名词与な形容词。"], ["くない", "「くない」只用于い形容词。"]]
		"potential":
			end_pool = [["れる", "注意区分五段可能形(え段+る)与一段可能形(られる)。"], ["られる", "五段动词通常直接用え段+る，不加られる。"], ["せる", "「せる」是使役形，不是可能形。"]]
		"volitional":
			end_pool = [["う", "一段动词与サ/カ变用「よう」。"], ["よう", "五段动词直接用お段+う。"], ["ろ", "「ろ」是命令形。"]]
		"ba":
			end_pool = [["れば", "五段动词直接用え段+ば，不加「れ」。"], ["ば", "一段/サ/カ变与い形容词需要「れば」。"], ["たら", "那是たら条件形，本题要求ば形。"]]
		"passive":
			end_pool = [["せる", "那是使役形（让…），不是被动形（被…）。"], ["られる", "五段动词被动形用あ段+れる。"], ["れる", "一段/サ/カ变被动形用られる或される。"]]
		"causative":
			end_pool = [["れる", "那是被动形（被…），不是使役形（让…）。"], ["せられる", "那是使役被动（被迫…）。"], ["させる", "五段动词使役形用あ段+せる。"]]
		"causative_passive":
			end_pool = [["れる", "这是单纯被动形，缺少使役要素。"], ["せる", "这是单纯使役形，缺少被动要素。"], ["させる", "这是使役形，本题要求使役被动（被迫…）。"]]
		"zaru_wo_enai":
			end_pool = [["ないを得ない", "「ざる」是古语否定助动词，不能直接写现代「ない」。"], ["ずを得ない", "固定 N1 句型是「ざるを得ない」。"], ["ざるだ", "句型完整形态是「ざるを得ない」。"]]
		"adverb":
			end_pool = [["に", "い形容词副词化加「く」，な形容词才加「に」。"], ["く", "な形容词副词化加「に」，い形容词才加「く」。"], ["で", "「で」是中顿て形，不是副词形。"]]
		"imperative":
			end_pool = [["て", "「て」是请求连接，不是直接命令形。"], ["れ", "五段命令形只需变え段，无须加「れ」。"], ["ろ", "五段动词命令形直接用え段，一段才加「ろ」。"]]

	for item in end_pool:
		if end_opts.size() >= 3:
			break
		var txt: String = str(item[0])
		if _contains_text(end_opts, txt):
			continue
		end_opts.append({"text": txt, "correct": false, "reason": str(item[1])})

	stem_opts.shuffle()
	end_opts.shuffle()

	return {
		"lexeme": lexeme,
		"form": form,
		"form_label": get_form_label(form),
		"form_short": get_form_short(form),
		"group_label": get_group_label(grp),
		"target": target,
		"stem_options": stem_opts,
		"ending_options": end_opts,
	}


static func _contains_text(arr: Array[Dictionary], txt: String) -> bool:
	for d in arr:
		if str(d.get("text", "")) == txt:
			return true
	return false


static func _onbin_name(s: String) -> String:
	match s:
		"っ": return "促"
		"い": return "い"
		"ん": return "拨"
		"し": return "无"
		_: return ""
