class_name BiomeDB
extends RefCounted
## Look of each region: sky, ground, lighting, parallax layers and ambient particles.

const BIOMES := {
	"wilds": {"name": "Emerald Wilds", "sky_top": Color("07141c"), "sky_bottom": Color("236a5c"),
		"ambient": Color(0.66, 0.78, 0.84), "tex": "ground_wilds", "top": Color("3f9a62"), "top_hi": Color("a5eab0"),
		"edge": Color("14201f"), "particles": "fireflies", "p_color": Color(1.0, 0.86, 0.5, 0.8), "moon": true,
		"layers": [
			{"kind": "peaks", "scroll": 0.12, "color": Color("1a4455"), "y": 650.0},
			{"kind": "pines", "scroll": 0.30, "color": Color("153a41"), "y": 650.0},
			{"kind": "pines_tall", "scroll": 0.55, "color": Color("0f2a31"), "y": 700.0},
			{"kind": "fog", "scroll": 0.85, "color": Color(0.75, 1.0, 0.95, 0.06), "y": 640.0}]},
	"caverns": {"name": "Glimmerdeep Caverns", "sky_top": Color("060818"), "sky_bottom": Color("1a2a5a"),
		"ambient": Color(0.50, 0.58, 0.82), "tex": "ground_caverns", "top": Color("5a78d8"), "top_hi": Color("a8d8ff"),
		"edge": Color("0e1230"), "particles": "motes", "p_color": Color(0.6, 0.9, 1.0, 0.8), "moon": false,
		"layers": [
			{"kind": "spires", "scroll": 0.14, "color": Color("16224a"), "y": 660.0},
			{"kind": "stalactites", "scroll": 0.30, "color": Color("111a3c"), "y": -120.0},
			{"kind": "spires", "scroll": 0.50, "color": Color("0e1632"), "y": 700.0},
			{"kind": "fog", "scroll": 0.85, "color": Color(0.6, 0.8, 1.0, 0.06), "y": 640.0}]},
	"keep": {"name": "Ashen Keep", "sky_top": Color("120808"), "sky_bottom": Color("6a2418"),
		"ambient": Color(0.82, 0.62, 0.56), "tex": "ground_keep", "top": Color("6a5a58"), "top_hi": Color("ff9a56"),
		"edge": Color("1c1010"), "particles": "embers", "p_color": Color(1.0, 0.55, 0.2, 0.85), "moon": false,
		"layers": [
			{"kind": "ruins", "scroll": 0.14, "color": Color("3a1814"), "y": 660.0},
			{"kind": "ruins", "scroll": 0.32, "color": Color("2a1010"), "y": 690.0},
			{"kind": "pillars", "scroll": 0.55, "color": Color("1a0a0a"), "y": 720.0},
			{"kind": "fog", "scroll": 0.85, "color": Color(1.0, 0.6, 0.4, 0.07), "y": 650.0}]},
	"sky": {"name": "Ancient Sky Temple", "sky_top": Color("384967"), "sky_bottom": Color("c4aa8c"),
		"ambient": Color(0.89, 0.85, 0.79), "tex": "ground_sky", "top": Color("9ca38c"), "top_hi": Color("efdbab"),
		"edge": Color("393d47"), "particles": "motes", "p_color": Color(1, 0.88, 0.56, 0.70), "moon": false,
		"layers": [
			{"kind": "ruins", "scroll": 0.18, "color": Color("77798c"), "y": 830.0},
			{"kind": "pillars", "scroll": 0.46, "color": Color("5a6173"), "y": 815.0},
			{"kind": "fog", "scroll": 0.75, "color": Color(1, 0.92, 0.78, 0.10), "y": 680.0}]},
	"frost": {"name": "Frostbound Mountains", "sky_top": Color("132943"), "sky_bottom": Color("688493"),
		"ambient": Color(0.69, 0.78, 0.91), "tex": "ground_frost", "top": Color("789cb0"), "top_hi": Color("e5f6ef"),
		"edge": Color("1b3140"), "particles": "snow", "p_color": Color(0.88, 0.97, 1.0, 0.82), "moon": false,
		"layers": [
			{"kind": "peaks", "scroll": 0.16, "color": Color("415e76"), "y": 760.0},
			{"kind": "pines", "scroll": 0.38, "color": Color("243e50"), "y": 735.0},
			{"kind": "fog", "scroll": 0.80, "color": Color(0.73, 0.92, 1.0, 0.07), "y": 600.0}]},
	"sanctum": {"name": "The Sunken Crown", "sky_top": Color("0a0618"), "sky_bottom": Color("3a2468"),
		"ambient": Color(0.66, 0.60, 0.86), "tex": "ground_sanctum", "top": Color("8a6ad0"), "top_hi": Color("ffe6a0"),
		"edge": Color("140c26"), "particles": "stars", "p_color": Color(1.0, 0.92, 0.6, 0.9), "moon": true,
		"layers": [
			{"kind": "spires", "scroll": 0.12, "color": Color("2a1c52"), "y": 650.0},
			{"kind": "pillars", "scroll": 0.32, "color": Color("1e1440"), "y": 700.0},
			{"kind": "ruins", "scroll": 0.55, "color": Color("140c2c"), "y": 720.0},
			{"kind": "fog", "scroll": 0.85, "color": Color(0.8, 0.7, 1.0, 0.07), "y": 640.0}]},
}


static func get_biome(id: String) -> Dictionary:
	return BIOMES[id]
