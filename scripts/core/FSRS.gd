class_name FSRS
extends RefCounted

## Enhanced FSRS spaced repetition scheduler with authentic 3-tier mastery tracking:
##   1 = 初见 (New/Learning, hints + furigana on)
##   2 = 熟练 (Familiar, reduced hints)
##   3 = 精通 (Mastered — requires cross-day FSRS review OR blind/no-hint consecutive streak >= 2)

static func create_card(card_id: String, rule_tag: String, level: String, label: String = "", now_ms: int = -1) -> Dictionary:
	var ts: int = now_ms if now_ms >= 0 else int(Time.get_unix_time_from_system() * 1000.0)
	return {
		"id": card_id,
		"ruleTag": rule_tag,
		"level": level,
		"label": label,
		"stability": 1.0,
		"difficulty": 5.0,
		"reps": 0,
		"lapses": 0,
		"blind_streak": 0,
		"cross_day_reps": 0,
		"mastery_tier": 1,
		"lastReview": ts,
		"due": ts,
	}


static func review_card(card: Dictionary, rating: int, now_ms: int = -1, is_blind_or_no_hint: bool = false) -> Dictionary:
	var ts: int = now_ms if now_ms >= 0 else int(Time.get_unix_time_from_system() * 1000.0)
	var next: Dictionary = card.duplicate(true)
	var prev_ts: int = int(next.get("lastReview", ts))
	next["lastReview"] = ts
	var diff: float = float(next.get("difficulty", 5.0))
	var stab: float = float(next.get("stability", 1.0))
	var reps: int = int(next.get("reps", 0))
	var lapses: int = int(next.get("lapses", 0))
	var blind_streak: int = int(next.get("blind_streak", 0))
	var cross_day_reps: int = int(next.get("cross_day_reps", 0))

	if rating <= 1:
		lapses += 1
		blind_streak = 0
		diff = minf(10.0, snappedf(diff + 0.8, 0.01))
		stab = maxf(0.5, snappedf(stab * 0.45, 0.01))
		next["due"] = ts + 5 * 60 * 1000
	elif rating == 2:
		reps += 1
		diff = minf(10.0, snappedf(diff + 0.25, 0.01))
		stab = snappedf(stab * 1.25 + 0.2, 0.01)
		var hard_days: int = maxi(1, int(round(stab)))
		next["due"] = ts + mini(30, hard_days) * 24 * 60 * 60 * 1000
	else:
		reps += 1
		if ts - prev_ts >= 18 * 60 * 60 * 1000:
			cross_day_reps += 1
		if is_blind_or_no_hint:
			blind_streak += 1
		var factor: float = 2.4 if rating >= 4 else 1.85
		var diff_delta: float = 0.35 if rating >= 4 else 0.15
		diff = maxf(1.0, snappedf(diff - diff_delta, 0.01))
		stab = snappedf(stab * factor + 0.5, 0.01)
		var days: int = mini(90, maxi(1, int(round(stab))))
		next["due"] = ts + days * 24 * 60 * 60 * 1000

	next["difficulty"] = diff
	next["stability"] = stab
	next["reps"] = reps
	next["lapses"] = lapses
	next["blind_streak"] = blind_streak
	next["cross_day_reps"] = cross_day_reps
	next["mastery_tier"] = compute_mastery_tier(next)
	return next


static func compute_mastery_tier(card: Dictionary) -> int:
	var reps: int = int(card.get("reps", 0))
	var stab: float = float(card.get("stability", 1.0))
	var cross_day: int = int(card.get("cross_day_reps", 0))
	var blind_s: int = int(card.get("blind_streak", 0))
	# Authentic mastery: requires cross-day review OR >=2 consecutive blind/no-hint passes!
	if (cross_day >= 1 and reps >= 2 and stab >= 2.2) or blind_s >= 2:
		return 3
	if reps >= 1 and stab >= 1.5:
		return 2
	return 1


static func get_tier_label(tier: int) -> String:
	match tier:
		3: return "Lv.3 精通"
		2: return "Lv.2 熟练"
		_: return "Lv.1 初见"


static func get_due_cards(cards_map: Dictionary, now_ms: int = -1) -> Array[Dictionary]:
	var ts: int = now_ms if now_ms >= 0 else int(Time.get_unix_time_from_system() * 1000.0)
	var due_list: Array[Dictionary] = []
	for key in cards_map.keys():
		var c: Dictionary = cards_map[key]
		if int(c.get("due", 0)) <= ts:
			due_list.append(c)
	due_list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("due", 0)) < int(b.get("due", 0))
	)
	return due_list
