extends RefCounted

# Both keyboards edit raw keystrokes. Reparse after undo so "っ" and pending n
# never need a separate cursor or a platform IME.
const VOWELS := "aiueo"
const BASE := {
	"": "あいうえお", "k": "かきくけこ", "s": "さしすせそ", "t": "たちつてと",
	"n": "なにぬねの", "h": "はひふへほ", "m": "まみむめも", "r": "らりるれろ",
	"g": "がぎぐげご", "z": "ざじずぜぞ", "d": "だぢづでど", "b": "ばびぶべぼ",
	"p": "ぱぴぷぺぽ", "x": "ぁぃぅぇぉ", "l": "ぁぃぅぇぉ",
}
const GLIDES := {
	"ky":"き", "gy":"ぎ", "sy":"し", "sh":"し", "zy":"じ", "jy":"じ", "j":"じ",
	"ty":"ち", "ch":"ち", "dy":"ぢ", "ny":"に", "hy":"ひ", "by":"び",
	"py":"ぴ", "my":"み", "ry":"り", "xy":"", "ly":"",
}
const MODIFIERS := {
	"゛": ["かきくけこさしすせそたちつてとはひふへほう", "がぎぐげござじずぜぞだぢづでどばびぶべぼゔ"],
	"゜": ["はひふへほ", "ぱぴぷぺぽ"],
	"小": ["やゆよつあいうえお", "ゃゅょっぁぃぅぇぉ"],
}


static func table() -> Dictionary:
	var result := {
		"shi":"し", "chi":"ち", "tsu":"つ", "fu":"ふ", "ji":"じ", "zu":"ず", "dzu":"づ",
		"ya":"や", "yu":"ゆ", "yo":"よ", "wa":"わ", "wi":"うぃ", "we":"うぇ", "wo":"を",
		"fa":"ふぁ", "fi":"ふぃ", "fe":"ふぇ", "fo":"ふぉ",
		"va":"ゔぁ", "vi":"ゔぃ", "ve":"ゔぇ", "vo":"ゔぉ", "vu":"ゔ",
		"cya":"ちゃ", "cyu":"ちゅ", "cyo":"ちょ",
		"xtsu":"っ", "ltsu":"っ", "xtu":"っ", "ltu":"っ", "-":"ー",
	}
	for row: String in BASE:
		for i in 5:
			result[row + VOWELS[i]] = BASE[row][i]
	for row: String in GLIDES:
		for i in 3:
			result[row + "auo"[i]] = GLIDES[row] + "ゃゅょ"[i]
	return result


static var syllables := table()


static func convert(raw: String, finish := false) -> String:
	var s := raw.to_lower()
	var out := ""
	var i := 0
	while i < s.length():
		var c := s[i]
		var next := s.substr(i + 1, 1)
		if c == "m" and next in ["b", "p", "m"]:
			out += "ん"
			i += 1
			continue
		if c == "n":
			if next == "":
				return out + ("ん" if finish else "n")
			if next == "'" or (next == "n" and (i + 2 == s.length() or s[i + 2] not in "aiueoy")):
				out += "ん"
				i += 2
				continue
			if not "aiueoy".contains(next):
				out += "ん"
				i += 1
				continue
		if (c == next and "kgsztdhbprcfj".contains(c)) or s.substr(i, 3) == "tch":
			out += "っ"
			i += 1
			continue
		var matched := false
		for n in range(mini(4, s.length() - i), 0, -1):
			var key := s.substr(i, n)
			if syllables.has(key):
				out += str(syllables[key])
				i += n
				matched = true
				break
		if not matched:
			out += c
			i += 1
	return out


static func edit(raw: String, key: String) -> String:
	if not MODIFIERS.has(key):
		return raw + key
	if raw.is_empty():
		return raw
	var last := raw[-1]
	# Allow direct voiced <-> semi-voiced toggle on the は row (ば <-> ぱ).
	if key == "゜":
		var d_idx := "ばびぶべぼ".find(last)
		if d_idx >= 0:
			return raw.left(-1) + "ぱぴぷぺぽ"[d_idx]
	elif key == "゛":
		var h_idx := "ぱぴぷぺぽ".find(last)
		if h_idx >= 0:
			return raw.left(-1) + "ばびぶべぼ"[h_idx]
	var pair: Array = MODIFIERS[key]
	for i in 2:
		var index: int = pair[i].find(last)
		if index >= 0:
			return raw.left(-1) + pair[1 - i][index]
	return raw
