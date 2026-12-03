class_name SpellBook
extends RefCounted

const IDS := ["fire", "ice", "lightning", "arcane"]
const DATA := {
	"fire": {"name": "Fire", "color": Color("#ff9c65"), "light": 18, "cooldown": 0.8},
	"ice": {"name": "Ice", "color": Color("#85dded"), "light": 24, "cooldown": 1.6},
	"lightning": {"name": "Lightning", "color": Color("#ffde80"), "light": 32, "cooldown": 2.2},
	"arcane": {"name": "Arcane", "color": Color("#d5a5ff"), "light": 28, "cooldown": 5.0},
}
const MAX_RANK := 3
const UPGRADE_COST := [0, 24, 48]

static func power(id: String, rank: int) -> int:
	match id:
		"fire": return 16 + rank * 6
		"ice": return 8 + rank * 4
		"lightning": return 10 + rank * 4
	return 0

static func freeze_time(rank: int) -> float:
	return 0.7 + 0.4 * rank

static func ward_time(rank: int) -> float:
	return 2.0 + rank

static func effect(id: String, rank: int) -> String:
	match id:
		"fire": return "%d damage in a blast" % power(id, rank)
		"ice": return "%d damage · Freeze lesser foes %.1fs" % [power(id, rank), freeze_time(rank)]
		"lightning": return "%d damage each · Up to %d foes" % [power(id, rank), rank + 1]
	return "Block one hit within %ds" % int(ward_time(rank))
