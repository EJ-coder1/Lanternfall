class_name StoryDB
extends RefCounted
## Story text, NPCs and dialogue. Keep lines short: they are read on a phone.

const INTRO_SLIDES: Array[String] = [
	"Long ago, four guardian lanterns held the dark beyond the edge of the world.",
	"Then the Sunken Crown fell. The Hollowing spread, and one by one the lights went out.",
	"You wake among the roots of the old forest, holding a blade whose pommel still burns.",
	"Carry the light. Find the four Sun Sigils. Relight the Crown.",
]

const ENDING_SLIDES: Array[String] = [
	"The Hollow King falls, and the dark loosens its grip on the land.",
	"Across the Sunken Crown, four sigils blaze at once. Far away, a lantern flickers back to life.",
	"But lanterns need keepers. Your road is only beginning.",
]

const BOSS_NAMES := {"rootmother": "The Rootmother", "warden": "The Crystal Warden", "regent": "The Ash Regent", "rime": "The Rime Matriarch", "king": "The Hollow King"}

const NPCS := {
	"orla": {"name": "Keeper Orla", "color": Color("ffd27a"), "role": "shop",
		"quest": "s_crawlers",
		"stock": ["leather_vest", "dusk_daggers", "lantern_charm", "vital_charm"],
		"first": [["Orla", "You are awake. Good. The roots were not kind to the last traveler."],
			["Orla", "I keep these lanterns. Light the post ahead and it will remember you."],
			["Orla", "Gloombacks haunt the road. Cull five and I will pay you in leather."]],
		"again": [["Orla", "Spend your shards wisely, Wickbearer."]]},
	"tam": {"name": "Miner Tam", "color": Color("9ad8ff"), "role": "quest",
		"quest": "s_lamps",
		"first": [["Tam", "Careful! The glass bats nest above. They snuff every flame I carry."],
			["Tam", "I dropped three lamps further in. Bring them back and I will make it worth it."]],
		"again": [["Tam", "Any luck with my lamps?"]],
		"quest2": "s_bats"},
	"dorrin": {"name": "Smith Dorrin", "color": Color("ff9a60"), "role": "smith",
		"quest": "s_embers",
		"stock": ["cinder_maul", "ironbark_mail", "cinder_plate", "ember_charm"],
		"first": [["Dorrin", "A living soul in the Keep? Come, my forge still burns."],
			["Dorrin", "Bring me the cores of Cinder Wisps and I will pay in fire."],
			["Dorrin", "I can sharpen your weapons too. For a price."]],
		"again": [["Dorrin", "Steel does not forge itself."]],
		"quest2": "s_guards"},
	"kael": {"name": "Hunter Kael", "color": Color("8faeae"), "role": "quest",
		"quest": "s_wolves",
		"first": [["Kael", "I used to hear the pass bell from my kitchen. Nothing now but wolves."],
			["Kael", "Hear that howl? Wait for the charge, then jump. Four fewer fangs and I can take the sled through."]],
		"again": [["Kael", "Follow the posts to the belfry. The Matriarch keeps watch beneath it."]]},
	"veyra": {"name": "Sage Veyra", "color": Color("d0a8ff"), "role": "shop",
		"stock": ["fortune_charm", "sunlance", "hollowbane"],
		"first": [["Veyra", "You carry the light further than any before you."],
			["Veyra", "The Hollow King waits above. He wears the Crown that fell."],
			["Veyra", "Take what aid you can. The last stair is steep."]],
		"again": [["Veyra", "The Crown is close now."]]},
}

const DIALOGUES := {
	"wilds_intro": [["", "Emerald Wilds"]],
	"rootmother_intro": [["Rootmother", "Little light... you burn so bright."], ["Rootmother", "Let me hold you in the dark."]],
	"rootmother_end": [["", "The Rootmother withers. The first Sun Sigil rises."]],
	"warden_intro": [["Warden", "Turn back. The glass remembers every light that dared."]],
	"warden_end": [["", "The Crystal Warden shatters. The second Sun Sigil rises."]],
	"regent_intro": [["Regent", "I kept this Keep for a king who never came back."], ["Regent", "Burn, or bow."]],
	"regent_end": [["", "The Ash Regent falls. The third Sun Sigil rises."]],
	"rime_intro": [["Rime Matriarch", "The bell woke my young once. Here it stays silent."]],
	"rime_end": [["", "The ice slips off the bell rope. One clear note rolls down the open road to the Crown."]],
	"king_intro": [["Hollow King", "A lantern. How quaint."], ["Hollow King", "I wore the Crown when the light died. Do you think you can take it?"]],
	"king_end": [["Hollow King", "...the light... is warm..."]],
}


static func npc(id: String) -> Dictionary:
	return NPCS.get(id, {})


static func lines(id: String) -> Array:
	return DIALOGUES.get(id, [])
