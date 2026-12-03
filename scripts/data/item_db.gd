class_name ItemDB
extends RefCounted
## Every weapon, armor piece and charm. Add an item here and it works in shops, chests and the gear screen.

const RARITY_COLORS: Array[Color] = [Color("c9d6d3"), Color("6fd08c"), Color("62a8ff"), Color("c48cff"), Color("ffb347")]
const RARITY_NAMES: Array[String] = ["Common", "Uncommon", "Rare", "Epic", "Legendary"]
const MAX_UPGRADE := 3

# Weapon stats ("w"): dmg, dur (swing seconds), a0/a1 (hit window), size/off (hitbox), kb (knockback),
# move (speed multiplier while swinging), gain (light gained per hit), plus look: type/len/wid/c1/c2/glow.
# Armor ("a"): def (damage reduction 0..1), hp (bonus health), look colors.
# Charm ("c"): effect multipliers.
const ITEMS := {
	"wickblade": {"name": "Wickblade", "slot": "weapon", "rarity": 0, "price": 0,
		"desc": "A blade with a lantern pommel. Balanced and dependable.",
		"w": {"dmg": 12, "dur": 0.30, "a0": 0.07, "a1": 0.20, "size": Vector2(50, 46), "off": 34.0, "kb": 220.0, "move": 0.6,
			"gain": 2.0, "type": "sword", "len": 46.0, "wid": 6.0, "c1": Color("e6faff"), "c2": Color("8fb0c8"), "glow": Color(1.0, 0.82, 0.45)}},
	"dusk_daggers": {"name": "Dusk Daggers", "slot": "weapon", "rarity": 1, "price": 140,
		"desc": "Very fast, short reach. Each hit feeds your lantern.",
		"w": {"dmg": 7, "dur": 0.20, "a0": 0.04, "a1": 0.13, "size": Vector2(40, 38), "off": 26.0, "kb": 110.0, "move": 0.9,
			"gain": 4.0, "type": "dagger", "len": 28.0, "wid": 5.0, "c1": Color("f0d8ff"), "c2": Color("9a70d0"), "glow": Color(0.8, 0.5, 1.0)}},
	"sunlance": {"name": "Sunlance", "slot": "weapon", "rarity": 2, "price": 240,
		"desc": "Long thrusting reach. Keep your distance and poke.",
		"w": {"dmg": 15, "dur": 0.40, "a0": 0.12, "a1": 0.28, "size": Vector2(96, 26), "off": 64.0, "kb": 200.0, "move": 0.55,
			"gain": 2.0, "type": "spear", "len": 84.0, "wid": 5.0, "c1": Color("fff6d0"), "c2": Color("e0b050"), "glow": Color(1.0, 0.9, 0.5)}},
	"cinder_maul": {"name": "Cinder Maul", "slot": "weapon", "rarity": 3, "price": 330,
		"desc": "Slow and heavy. Shatters guards and sends enemies flying.",
		"w": {"dmg": 28, "dur": 0.62, "a0": 0.26, "a1": 0.40, "size": Vector2(72, 66), "off": 44.0, "kb": 470.0, "move": 0.35,
			"gain": 1.0, "type": "maul", "len": 52.0, "wid": 10.0, "c1": Color("ff9a50"), "c2": Color("a0361c"), "glow": Color(1.0, 0.45, 0.2)}},
	"hollowbane": {"name": "Hollowbane", "slot": "weapon", "rarity": 4, "price": 640,
		"desc": "A greatsword that drinks the dark. Wide arcs, heavy hits.",
		"w": {"dmg": 22, "dur": 0.44, "a0": 0.14, "a1": 0.31, "size": Vector2(78, 60), "off": 46.0, "kb": 320.0, "move": 0.5,
			"gain": 3.0, "type": "greatsword", "len": 62.0, "wid": 11.0, "c1": Color("e8d0ff"), "c2": Color("7a48c8"), "glow": Color(0.7, 0.45, 1.0)}},
	"cloak": {"name": "Traveler's Cloak", "slot": "armor", "rarity": 0, "price": 0,
		"desc": "A worn cloak. Better than nothing.",
		"a": {"def": 0.0, "hp": 0, "body": Color("2f8f83"), "dark": Color("1d5a55"), "trim": Color("f2b84b"), "cape": Color("f2b84b"), "pauldron": false, "helm": false}},
	"leather_vest": {"name": "Leather Vest", "slot": "armor", "rarity": 1, "price": 150,
		"desc": "Hardened leather. Takes the edge off.",
		"a": {"def": 0.10, "hp": 15, "body": Color("a8744a"), "dark": Color("6a4428"), "trim": Color("e0b060"), "cape": Color("6a4428"), "pauldron": false, "helm": false}},
	"ironbark_mail": {"name": "Ironbark Mail", "slot": "armor", "rarity": 2, "price": 280,
		"desc": "Plates grown from Rootmother's bark. Tough and light.",
		"a": {"def": 0.20, "hp": 30, "body": Color("7d9d84"), "dark": Color("45614e"), "trim": Color("c8dca8"), "cape": Color("45614e"), "pauldron": true, "helm": false}},
	"cinder_plate": {"name": "Cinder Plate", "slot": "armor", "rarity": 3, "price": 520,
		"desc": "Forged in the Keep's fires. Heavy, hot, hard to hurt.",
		"a": {"def": 0.30, "hp": 45, "body": Color("c4503a"), "dark": Color("6a2220"), "trim": Color("ffaa46"), "cape": Color("5a1c1c"), "pauldron": true, "helm": true}},
	"sunforged": {"name": "Sunforged Armor", "slot": "armor", "rarity": 4, "price": 900,
		"desc": "Armor of the old guardians. It glows when you fight.",
		"a": {"def": 0.40, "hp": 60, "body": Color("f0d070"), "dark": Color("a87a30"), "trim": Color("fffbe6"), "cape": Color("ffffff"), "pauldron": true, "helm": true}},
	"lantern_charm": {"name": "Lantern Charm", "slot": "charm", "rarity": 1, "price": 180,
		"desc": "Your light recovers 60% faster.", "c": {"light_regen": 1.6}},
	"dayglass": {"name": "Dayglass Lens", "slot": "charm", "rarity": 4, "price": 0,
		"desc": "Flare keeps hidden platforms solid for 14 seconds instead of 8.", "c": {"reveal_time": 1.75}},
	"ember_charm": {"name": "Ember Charm", "slot": "charm", "rarity": 2, "price": 300,
		"desc": "Flare hits 50% harder.", "c": {"flare_mult": 1.5}},
	"vital_charm": {"name": "Vital Charm", "slot": "charm", "rarity": 2, "price": 220,
		"desc": "+30 maximum health.", "c": {"hp": 30}},
	"fortune_charm": {"name": "Fortune Charm", "slot": "charm", "rarity": 2, "price": 260,
		"desc": "Enemies drop 50% more shards.", "c": {"shard_mult": 1.5}},
}

const SLOT_NAMES := {"weapon": "Weapon", "armor": "Armor", "charm": "Charm"}
const SLOT_PLURAL := {"weapon": "Weapons", "armor": "Armor", "charm": "Charms"}


static func has(id: String) -> bool:
	return ITEMS.has(id)


static func get_item(id: String) -> Dictionary:
	return ITEMS.get(id, {})


static func ids_for_slot(slot: String) -> Array:
	var out: Array = []
	for id in ITEMS:
		if ITEMS[id]["slot"] == slot:
			out.append(id)
	return out


static func upgrade_cost(id: String, level: int) -> int:
	var price: int = int(ITEMS[id]["price"])
	return maxi(100, int(price * 0.4)) * (level + 1)  # 100/200/300 for a cheap weapon, more for rare ones


static func weapon_damage(id: String, level: int) -> int:
	return int(round(float(ITEMS[id]["w"]["dmg"]) * (1.0 + 0.2 * float(level))))


static func rarity_color(id: String) -> Color:
	return RARITY_COLORS[int(ITEMS[id]["rarity"])]


static func icon_path(id: String) -> String:
	return "res://assets/icons/%s.png" % id


static func stat_lines(id: String) -> Array:
	var it: Dictionary = ITEMS[id]
	var lines: Array = []
	if it.has("w"):
		var w: Dictionary = it["w"]
		lines.append("Damage %d" % int(w["dmg"]))
		lines.append("Speed %s" % ("Fast" if float(w["dur"]) < 0.25 else ("Slow" if float(w["dur"]) > 0.5 else "Normal")))
		lines.append("Reach %d" % int(w["size"].x))
	if it.has("a"):
		var a: Dictionary = it["a"]
		lines.append("Defense %d%%" % int(round(float(a["def"]) * 100.0)))
		lines.append("Health +%d" % int(a["hp"]))
	if it.has("c"):
		lines.append(String(it["desc"]))
	return lines
