class_name LevelDB
extends RefCounted
## The regions, described as segments. LevelBuilder turns these into geometry and entities.
##
## Segment types:  flat (ground with optional contents), gap, cache_shaft, stairs, lumen_gap, boss.
## Flat options:   shards (count), enemies [[kind, dx]], ledges [[dx, rise, w]], spikes [[dx, w]],
##                 post (dx), npc [id, dx], sign [[dx, text]], chest [[dx, loot]], lamps [[dx, rise]],
##                 secret [dx, "chest"|"lamp", arg], exit (dx).
## Loot strings:   "shards:60" or "item:sunlance".

const ORDER: Array[String] = ["wilds", "caverns", "keep", "frost", "sanctum", "sky"]

const SIGN_JUMP := "Move with A/D or the arrow buttons. Hold JUMP to leap higher."
const SIGN_FIGHT := "Dodge a Gloomback’s lunge, then SLASH. When a gold diamond appears over a weakened foe, land another SLASH to finish it."
const SIGN_FLARE := "Hidden stones fade in with light. Cast FLARE toward the gap (K, or the FLARE button)."
const SIGN_DASH := "DASH (Shift, or the DASH button) makes you untouchable for a moment. Use it on big attacks."


static func _f(w: float, o: Dictionary = {}) -> Dictionary:
	var d := {"t": "flat", "w": w}
	d.merge(o)
	return d


static func _g(w: float) -> Dictionary:
	return {"t": "gap", "w": w}


static func _s(n: int, dy: float, w: float) -> Dictionary:
	return {"t": "stairs", "n": n, "dy": dy, "w": w}


static func _l(n: int) -> Dictionary:
	return {"t": "lumen_gap", "n": n}


static func _b(boss: String, w: float) -> Dictionary:
	return {"t": "boss", "boss": boss, "w": w}


static func get_level(id: String) -> Dictionary:
	match id:
		"wilds":
			return {"id": "wilds", "name": "Emerald Wilds", "sub": "Lanternroot Hollow", "biome": "wilds", "music": "wilds",
				"boss": "rootmother", "intro": "wilds_intro", "unlock": "caverns", "clear_quest": "m_rootmother",
				"segments": [
					_f(900, {"sign": [[220, SIGN_JUMP], [600, SIGN_FIGHT]], "npc": ["orla", 440], "enemies": [["crawler", 780]],
						"shards": 5, "ledges": [[330, 76, 130]]}),
					_g(110),
					_f(800, {"post": 60, "npc": ["orla", 150], "enemies": [["crawler", 360], ["crawler", 640]], "shards": 5,
						"ledges": [[220, 76, 140], [400, 150, 140]], "chest": [[720, "shards:40"]], "sign": [[520, SIGN_DASH]]}),
					_g(120),
					_f(760, {"enemies": [["crawler", 250], ["wisp", 470]], "sign": [[640, SIGN_FLARE]], "shards": 4}),
					_l(3),
					_f(900, {"post": 60, "enemies": [["crawler", 300], ["crawler", 520], ["wisp", 700]], "shards": 6,
						"secret": [560, "chest", "item:sunlance"]}),
					_s(3, -48, 110),
					_f(520, {"enemies": [["crawler", 220]], "shards": 4, "post": 360}),
					_b("rootmother", 1300),
				]}
		"caverns":
			return {"id": "caverns", "name": "Glimmerdeep Caverns", "sub": "Under Glass Hills", "biome": "caverns", "music": "caverns",
				"boss": "warden", "intro": "", "unlock": "keep", "clear_quest": "m_warden",
				"segments": [
					_f(820, {"post": 70, "npc": ["tam", 330], "enemies": [["bat", 560]], "shards": 4,
						"sign": [[200, "Glimmer Bats hang still, then dive. Strike as they swoop."],
							[748, "Tam’s cache lies below. Drop at the near edge. Climb the timber shelves on the far wall."]]}),
					{"t": "cache_shaft", "w": 120, "key": "tam_cache", "loot": "shards:60"},
					_f(760, {"enemies": [["spitter", 480], ["bat", 330]], "shards": 4, "ledges": [[160, 76, 120], [330, 150, 120]],
						"lamps": [[390, 150]]}),
					_g(120),
					_f(700, {"enemies": [["crawler", 300], ["bat", 520]], "shards": 4, "sign": [[560, SIGN_FLARE]]}),
					_l(3),
					_f(920, {"post": 60, "enemies": [["spitter", 320], ["bat", 520], ["crawler", 740]], "shards": 6,
						"secret": [600, "lamp", "miner_lamp"], "chest": [[200, "shards:60"]]}),
					_s(4, -40, 100),
					_f(820, {"enemies": [["bat", 250], ["bat", 430], ["spitter", 660]], "ledges": [[300, 76, 130]],
						"lamps": [[360, 76]], "shards": 5, "chest": [[740, "item:dusk_daggers"]]}),
					_g(130),
					_f(560, {"post": 70, "shards": 3}),
					_b("warden", 1300),
				]}
		"keep":
			return {"id": "keep", "name": "Ashen Keep", "sub": "Ashes of the Keep", "biome": "keep", "music": "keep",
				"boss": "regent", "intro": "", "unlock": "frost", "clear_quest": "m_regent",
				"segments": [
					_f(840, {"post": 70, "npc": ["dorrin", 330], "shards": 4, "enemies": [["guard", 620]],
						"sign": [[200, "Ashplate Guards block from the front. Strike from behind, or break them with a heavy weapon."]]}),
					_g(120),
					_f(920, {"spikes": [[300, 110]], "enemies": [["wisp", 380], ["guard", 720]], "shards": 6, "ledges": [[130, 76, 130]]}),
					_g(110),
					_f(720, {"enemies": [["wisp", 320], ["wisp", 540]], "spikes": [[170, 90]], "shards": 5, "post": 70,
						"chest": [[640, "shards:70"]]}),
					_l(4),
					_f(920, {"post": 60, "enemies": [["guard", 320], ["guard", 640], ["wisp", 480]], "shards": 6,
						"secret": [560, "chest", "shards:120"]}),
					_s(4, -44, 110),
					_f(820, {"enemies": [["wisp", 380], ["guard", 660]], "spikes": [[200, 100]], "shards": 5}),
					_g(120),
					_f(560, {"post": 70, "shards": 3}),
					_b("regent", 1300),
				]}
		"frost":
			return {"id": "frost", "name": "Frostbound Mountains", "sub": "The Bell Pass", "biome": "frost", "music": "frost",
				"boss": "rime", "intro": "", "unlock": "sanctum", "clear_quest": "m_rime",
				"segments": [
					_f(930, {"post": 80, "npc": ["kael", 275], "enemies": [["frostfang", 710]], "shards": 5}),
					_s(3, -44, 120),
					_f(860, {"enemies": [["frostfang", 200], ["bat", 560]], "ledges": [[360, 74, 140]],
						"shards": 4, "chest": [[770, "shards:75"]]}),
					_g(125),
					_f(840, {"post": 80, "enemies": [["frostfang", 350], ["bat", 620]], "shards": 5,
						"sign": [[735, "The old bell road broke here. Cast FLARE to find the buried stones."]]}),
					_l(3),
					_f(980, {"enemies": [["frostfang", 240], ["spitter", 480], ["frostfang", 810]], "shards": 5,
						"secret": [550, "chest", "shards:140"]}),
					_s(2, -50, 125),
					_f(720, {"enemies": [["frostfang", 280]], "post": 590, "shards": 4}),
					_b("rime", 1400),
				]}
		"sanctum":
			return {"id": "sanctum", "name": "The Sunken Crown", "sub": "The Final Ascent", "biome": "sanctum", "music": "sanctum",
				"boss": "king", "intro": "", "unlock": "sky", "clear_quest": "m_king",
				"segments": [
					_f(840, {"post": 70, "npc": ["veyra", 330], "enemies": [["husk", 640]], "shards": 4}),
					_g(120),
					_f(940, {"enemies": [["husk", 320], ["bat", 520], ["spitter", 780]], "spikes": [[540, 100]], "shards": 6,
						"ledges": [[130, 76, 130]], "chest": [[690, "shards:150"]]}),
					_g(120),
					_f(700, {"enemies": [["guard", 360], ["wisp", 520]], "shards": 4, "sign": [[500, SIGN_FLARE]]}),
					_l(4),
					_f(940, {"post": 60, "enemies": [["guard", 320], ["husk", 580], ["wisp", 780]], "shards": 6,
						"secret": [620, "chest", "item:hollowbane"]}),
					_g(130),
					_f(820, {"enemies": [["husk", 260], ["husk", 520], ["spitter", 720]], "spikes": [[390, 100]], "shards": 5}),
					_s(3, -48, 110),
					_f(840, {"post": 70, "enemies": [["guard", 330], ["wisp", 480], ["bat", 640]], "shards": 5}),
					_b("king", 1400),
				]}
		"sky":
			return {"id": "sky", "name": "Ancient Sky Temple", "sub": "The Meridian Walk", "biome": "sky", "music": "sky",
				"boss": "", "intro": "", "unlock": "", "segments": [
					_f(980, {"post": 66, "sign": [[225, "A day in three lights. Cast FLARE through Dawn, Zenith, then Dusk."]],
						"lens": [0, 540, 0], "shards": 5, "enemies": [["wisp", 820]]}),
					_g(115),
					_f(870, {"shards": 5, "enemies": [["husk", 300], ["bat", 640]], "chest": [[765, "shards:90"]]}),
					_s(3, -44, 120),
					_f(1060, {"post": 86, "arch": 250, "lens": [2, 590, 74], "ledges": [[392, 74, 245]],
						"sign": [[325, "Dusk waits on the balcony. Find Zenith beyond the cloud bridge."]],
						"shards": 5, "enemies": [["bat", 830], ["husk", 915]]}),
					_l(3),
					_f(1000, {"shards": 4, "enemies": [["guard", 250], ["spitter", 690]],
						"secret": [410, "chest", "shards:160"]}),
					_g(120),
					_f(920, {"post": 84, "enemies": [["wisp", 315], ["husk", 730]], "shards": 4}),
					_s(2, -46, 125),
					_f(970, {"arch": 200, "lens": [1, 540, 0], "exit": 850, "exit_active": false,
						"sign": [[350, "Light Zenith to wake the wind arches. Stand below an arch and tap USE to cross the pass."]]}),
				]}
	return {}
