class_name QuestDB
extends RefCounted
## Quests and missions. Objective kinds: kill (enemy kind or "any"), boss, post, reach, chest, collect, talk, shards.
## "after" = quest that must be finished first. "auto" = starts by itself, otherwise an NPC hands it out.

const QUESTS := {
	"m_light": {"title": "A Spark in the Hollow", "kind": "main", "auto": true, "after": "",
		"desc": "Speak with Keeper Orla, then light the first lantern post.",
		"obj": [{"k": "talk", "key": "orla", "n": 1, "text": "Speak with Keeper Orla"},
				{"k": "post", "key": "wilds:cp1", "n": 1, "text": "Light the first lantern post"}],
		"reward": {"shards": 30}},
	"m_rootmother": {"title": "Heart of the Hollow", "kind": "main", "auto": true, "after": "m_light",
		"desc": "The Rootmother feeds the Hollowing. Find her at the end of the Emerald Wilds.",
		"obj": [{"k": "boss", "key": "rootmother", "n": 1, "text": "Defeat the Rootmother"}],
		"reward": {"shards": 100, "items": ["ironbark_mail"], "unlock": ["caverns"]}},
	"m_warden": {"title": "Under Glass Hills", "kind": "main", "auto": true, "after": "m_rootmother",
		"desc": "The Crystal Warden guards the second Sun Sigil in the Glimmerdeep Caverns.",
		"obj": [{"k": "boss", "key": "warden", "n": 1, "text": "Defeat the Crystal Warden"}],
		"reward": {"shards": 160, "unlock": ["keep"]}},
	"m_regent": {"title": "Ashes of the Keep", "kind": "main", "auto": true, "after": "m_warden",
		"desc": "The Ash Regent still sits his burning throne. Put out his fire.",
		"obj": [{"k": "boss", "key": "regent", "n": 1, "text": "Defeat the Ash Regent"}],
		"reward": {"shards": 220, "unlock": ["frost"]}},
	"m_rime": {"title": "The Silent Bell", "kind": "main", "auto": true, "after": "m_regent",
		"desc": "The Rime Matriarch has frozen the bell pass. Break her vigil to open the road to the Crown.",
		"obj": [{"k": "boss", "key": "rime", "n": 1, "text": "Defeat the Rime Matriarch"}],
		"reward": {"shards": 240, "unlock": ["sanctum"]}},
	"s_wolves": {"title": "Tracks in the Snow", "kind": "side", "auto": false, "after": "",
		"desc": "Kael needs the bell road clear so he can bring supplies through.",
		"obj": [{"k": "kill", "key": "frostfang", "region": "frost", "n": 4, "text": "Drive off four Frostfangs"}],
		"reward": {"shards": 120}},
	"m_king": {"title": "The Sunken Crown", "kind": "main", "auto": true, "after": "m_rime",
		"desc": "Climb to the Sunken Crown and end the Hollowing.",
		"obj": [{"k": "boss", "key": "king", "n": 1, "text": "Defeat the Hollow King"}],
		"reward": {"shards": 500, "items": ["sunforged"]}},
	"s_crawlers": {"title": "Gloom Cleanup", "kind": "side", "auto": false, "after": "",
		"desc": "Orla wants the Gloombacks gone from the road.",
		"obj": [{"k": "kill", "key": "crawler", "n": 5, "text": "Defeat Gloomback Crawlers"}],
		"reward": {"shards": 40, "items": ["leather_vest"]}},
	"s_lamps": {"title": "Lost Lamps", "kind": "side", "auto": false, "after": "",
		"desc": "Tam dropped his mining lamps in the caves. Bring them back.",
		"obj": [{"k": "collect", "key": "miner_lamp", "n": 3, "text": "Find Tam's lamps"}],
		"reward": {"shards": 90, "items": ["vital_charm"]}},
	"s_bats": {"title": "Bat Hunt", "kind": "side", "auto": false, "after": "",
		"desc": "The glass bats keep snuffing Tam's torches.",
		"obj": [{"k": "kill", "key": "bat", "n": 6, "text": "Defeat Glimmer Bats"}],
		"reward": {"shards": 60, "items": ["lantern_charm"]}},
	"s_embers": {"title": "Ember Cores", "kind": "side", "auto": false, "after": "",
		"desc": "Dorrin needs the cores of Cinder Wisps for his forge.",
		"obj": [{"k": "kill", "key": "wisp", "n": 6, "text": "Defeat Cinder Wisps"}],
		"reward": {"shards": 100, "items": ["ember_charm"]}},
	"s_guards": {"title": "Shield Breaker", "kind": "side", "auto": false, "after": "",
		"desc": "Ashplate Guards block from the front. Hit them from behind, or break them with a heavy weapon.",
		"obj": [{"k": "kill", "key": "guard", "n": 3, "text": "Defeat Ashplate Guards"}],
		"reward": {"shards": 120}},
	"s_hunter": {"title": "Treasure Hunter", "kind": "side", "auto": true, "after": "",
		"desc": "Secrets hide behind light. Open chests wherever you find them.",
		"obj": [{"k": "chest", "key": "any", "n": 4, "text": "Open chests"}],
		"reward": {"shards": 80, "items": ["fortune_charm"]}},
}

const MAIN_ORDER := ["m_light", "m_rootmother", "m_warden", "m_regent", "m_rime", "m_king"]


static func has(id: String) -> bool:
	return QUESTS.has(id)


static func get_quest(id: String) -> Dictionary:
	return QUESTS.get(id, {})


static func objective_count(id: String) -> int:
	return (QUESTS[id]["obj"] as Array).size()
