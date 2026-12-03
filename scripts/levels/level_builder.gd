class_name LevelBuilder
extends RefCounted
## Turns a LevelDB definition into rectangles and entity descriptions, and checks the result is playable.
## Pure data in, pure data out: no nodes are created here, so it is easy to test.

const MAX_GAP := 150.0        # widest jump we ever ask for (the player can clear about 178)
const MAX_STEP_UP := 80.0     # tallest ledge we ask for (a full jump reaches about 98)
const GROUND_DEPTH := 760.0
const START_Y := 600.0
const LUMEN_W := 140.0       # light-bridge stones: wide enough that a full jump lands on them
const SECRET_W := 100.0
const LUMEN_GAP := 60.0
const LUMEN_RISE: Array[float] = [-40.0, -70.0, -40.0, -70.0, -40.0]
const WALKERS: Array[String] = ["crawler", "guard", "husk", "spitter", "frostfang"]


static func build(def: Dictionary) -> Dictionary:
	var lid: String = def["id"]
	var out := {"id": lid, "solids": [], "shelves": [], "lumens": [], "spikes": [], "entities": [], "route": [],
		"arena": {}, "start": Vector2(120, START_Y - 30), "right": 0.0, "kill_y": 0.0, "top": 0.0, "bottom": 0.0}
	var n := {"e": 0, "s": 0, "c": 0, "p": 0, "l": 0}
	var x := 0.0
	var y := START_Y
	var min_y := START_Y
	var max_y := START_Y
	for seg in def["segments"]:
		match String(seg["t"]):
			"flat":
				_flat(out, seg, x, y, lid, n)
				x += float(seg["w"])
			"gap":
				x += float(seg["w"])
			"cache_shaft":
				_cache_shaft(out, seg, x, y, lid)
				x += float(seg["w"])
			"stairs":
				for i in int(seg["n"]):
					y += float(seg["dy"])
					min_y = minf(min_y, y)
					max_y = maxf(max_y, y)
					var r := Rect2(x, y, float(seg["w"]), GROUND_DEPTH)
					out["solids"].append(r)
					out["route"].append(Rect2(r.position, Vector2(r.size.x, 0)))
					x += float(seg["w"])
			"lumen_gap":
				x += _lumen_gap(out, int(seg["n"]), x, y, lid, n)
			"boss":
				_boss_arena(out, seg, x, y, lid, n)
				x += float(seg["w"])
		min_y = minf(min_y, y)
		max_y = maxf(max_y, y)
	out["right"] = x
	out["kill_y"] = max_y + 520.0
	out["top"] = min_y - 800.0
	out["bottom"] = maxf(out["bottom"], max_y + 260.0)
	return out


static func _id(lid: String, key: String, n: Dictionary, prefix: String) -> String:
	n[key] = int(n[key]) + 1
	return "%s:%s%02d" % [lid, prefix, int(n[key])]


static func _flat(out: Dictionary, seg: Dictionary, x: float, y: float, lid: String, n: Dictionary) -> void:
	var w: float = seg["w"]
	var top := Rect2(x, y, w, GROUND_DEPTH)
	out["solids"].append(top)
	out["route"].append(Rect2(x, y, w, 0))
	var ents: Array = out["entities"]
	var spikes: Array = seg.get("spikes", [])
	for sp in spikes:
		out["spikes"].append(Rect2(x + float(sp[0]) - float(sp[1]) * 0.5, y - 22.0, float(sp[1]), 22.0))
	for e in seg.get("enemies", []):
		var kind: String = e[0]
		var ey := y - 2.0
		if kind == "wisp":
			ey = y - 150.0
		elif kind == "bat":
			ey = y - 230.0
		ents.append({"type": "enemy", "kind": kind, "pos": Vector2(x + float(e[1]), ey), "id": _id(lid, "e", n, "e"), "patrol": 110.0})
	for lg in seg.get("ledges", []):
		var lr := Rect2(x + float(lg[0]), y - float(lg[1]), float(lg[2]), 24.0)
		out["solids"].append(Rect2(lr.position, Vector2(lr.size.x, 24.0)))
		for k in 2:
			ents.append({"type": "shard", "id": _id(lid, "s", n, "s"), "pos": Vector2(lr.position.x + lr.size.x * (0.3 + 0.4 * k), lr.position.y - 34.0)})
	var count: int = int(seg.get("shards", 0))
	var sx := x + 90.0
	var placed := 0
	while placed < count and sx < x + w - 60.0:
		if not _near_spike(spikes, sx - x, 40.0):
			ents.append({"type": "shard", "id": _id(lid, "s", n, "s"), "pos": Vector2(sx, y - 34.0)})
			placed += 1
		sx += 60.0
	if seg.has("post"):
		n["p"] = int(n["p"]) + 1
		ents.append({"type": "post", "id": "%s:cp%d" % [lid, int(n["p"])], "pos": Vector2(x + float(seg["post"]), y)})
	if seg.has("npc"):
		ents.append({"type": "npc", "npc": seg["npc"][0], "pos": Vector2(x + float(seg["npc"][1]), y)})
	for sg in seg.get("sign", []):
		ents.append({"type": "sign", "pos": Vector2(x + float(sg[0]), y), "text": sg[1]})
	for ch in seg.get("chest", []):
		ents.append({"type": "chest", "id": _id(lid, "c", n, "c"), "pos": Vector2(x + float(ch[0]), y), "loot": ch[1]})
	for lp in seg.get("lamps", []):
		ents.append({"type": "lamp", "id": _id(lid, "l", n, "l"), "key": "miner_lamp", "pos": Vector2(x + float(lp[0]), y - float(lp[1]) - 30.0)})
	if seg.has("secret"):
		_secret(out, seg["secret"], x, y, lid, n)
	if seg.has("lens"):
		var lens: Array = seg["lens"]
		ents.append({"type": "lens", "order": int(lens[0]), "pos": Vector2(x + float(lens[1]), y - float(lens[2]))})
	if seg.has("arch"):
		ents.append({"type": "wind_arch", "pos": Vector2(x + float(seg["arch"]), y)})
	if seg.has("exit"):
		ents.append({"type": "exit", "pos": Vector2(x + float(seg["exit"]), y), "active": seg.get("exit_active", true)})


static func _near_spike(spikes: Array, dx: float, margin: float) -> bool:
	for sp in spikes:
		if absf(dx - float(sp[0])) < float(sp[1]) * 0.5 + margin:
			return true
	return false


static func _secret(out: Dictionary, sec: Array, x: float, y: float, lid: String, n: Dictionary) -> void:
	var sx := x + float(sec[0])
	var rises: Array[float] = [76.0, 152.0, 228.0]
	for i in 3:
		var r := Rect2(sx + i * 120.0, y - rises[i], SECRET_W, 20.0)
		out["lumens"].append(r)
	var last := Rect2(sx + 240.0, y - 228.0, SECRET_W, 20.0)
	var top := Vector2(last.position.x + last.size.x * 0.5, last.position.y)
	if String(sec[1]) == "chest":
		out["entities"].append({"type": "chest", "id": _id(lid, "c", n, "c"), "pos": top, "loot": sec[2]})
	else:
		out["entities"].append({"type": "lamp", "id": _id(lid, "l", n, "l"), "key": sec[2], "pos": top + Vector2(0, -30)})


# The rim stays a normal jump on the main route. The near wall is open all
# the way down so walking off the lip leads to the cache without a drop input.
static func _cache_shaft(out: Dictionary, seg: Dictionary, x: float, y: float, lid: String) -> void:
	var w := float(seg["w"])
	var step := 70.0
	var floor_y := y + 3.0 * step
	out["solids"].append(Rect2(x, floor_y, w, GROUND_DEPTH))
	out["shelves"].append(Rect2(x + w - 44.0, y + step, 44.0, 9.0))
	out["shelves"].append(Rect2(x + w - 52.0, y + 2.0 * step, 52.0, 9.0))
	out["bottom"] = maxf(out["bottom"], floor_y + 200.0)
	# Named loot stays independent of the sequential IDs in existing saves.
	var key := "%s:%s" % [lid, seg["key"]]
	out["entities"].append({"type": "chest", "id": key, "pos": Vector2(x + 32.0, floor_y), "loot": seg["loot"]})
	for i in 3:
		out["entities"].append({"type": "shard", "id": "%s:s%d" % [key, i + 1],
			"pos": Vector2(x + 32.0, y + 35.0 + i * step)})


static func _lumen_gap(out: Dictionary, count: int, x: float, y: float, lid: String, n: Dictionary) -> float:
	var cx := x + 90.0
	for i in count:
		var r := Rect2(cx, y + LUMEN_RISE[i % LUMEN_RISE.size()], LUMEN_W, 20.0)
		out["lumens"].append(r)
		out["route"].append(Rect2(r.position, Vector2(r.size.x, 0)))
		out["entities"].append({"type": "shard", "id": _id(lid, "s", n, "s"), "pos": Vector2(r.position.x + r.size.x * 0.5, r.position.y - 40.0)})
		cx += LUMEN_W + LUMEN_GAP
	return (cx - LUMEN_GAP + 90.0) - x


static func _boss_arena(out: Dictionary, seg: Dictionary, x: float, y: float, lid: String, n: Dictionary) -> void:
	var w: float = seg["w"]
	out["solids"].append(Rect2(x, y, w, GROUND_DEPTH))
	out["route"].append(Rect2(x, y, w, 0))
	out["arena"] = {"x0": x, "x1": x + w, "trigger_x": x + 260.0, "floor_y": y, "boss": seg["boss"],
		"boss_pos": Vector2(x + w - 360.0, y - 4.0)}
	out["entities"].append({"type": "boss", "boss": seg["boss"], "pos": Vector2(x + w - 360.0, y - 4.0)})
	out["entities"].append({"type": "exit", "pos": Vector2(x + w - 130.0, y), "active": false})


# ------------------------------------------------------------------ validation

static func validate(layout: Dictionary, def: Dictionary) -> Array[String]:
	var errs: Array[String] = []
	var route: Array = layout["route"]
	for i in range(1, route.size()):
		var a: Rect2 = route[i - 1]
		var b: Rect2 = route[i]
		var gap := b.position.x - a.end.x
		var up := a.position.y - b.position.y
		if gap < -0.5:
			errs.append("overlap between route pieces %d and %d" % [i - 1, i])
		elif gap <= 0.5:
			if up > MAX_STEP_UP:
				errs.append("step up %.0f too tall at piece %d" % [up, i])
		else:
			var allowed := MAX_GAP - maxf(0.0, up) * 1.0
			if gap > allowed:
				errs.append("gap %.0f too wide (allowed %.0f) at piece %d" % [gap, allowed, i])
	for sp: Rect2 in layout["spikes"]:
		if sp.size.x > 130.0:
			errs.append("spikes %.0f wide, too wide to jump" % sp.size.x)
		var ok := false
		for s: Rect2 in layout["solids"]:
			if absf(s.position.y - (sp.position.y + sp.size.y)) < 1.0 and sp.position.x - 60.0 >= s.position.x and sp.end.x + 60.0 <= s.end.x:
				ok = true
		if not ok:
			errs.append("spikes at x=%.0f are not safely on the ground" % sp.position.x)
	var posts := 0
	var has_exit := false
	var start: Vector2 = layout["start"]
	if not _supported(layout, Vector2(start.x, start.y + 30.0), 3.0):
		errs.append("player start is not on solid ground")
	for e: Dictionary in layout["entities"]:
		var p: Vector2 = e["pos"]
		match String(e["type"]):
			"enemy":
				if WALKERS.has(String(e["kind"])) and not _supported(layout, Vector2(p.x, p.y + 2.0), 3.0):
					errs.append("%s %s is not standing on ground" % [e["kind"], e["id"]])
			"post":
				posts += 1
				if not _supported(layout, p, 3.0):
					errs.append("post %s is not on ground" % e["id"])
			"npc", "sign", "lens", "wind_arch":
				if not _supported(layout, p, 3.0):
					errs.append("%s at x=%.0f is not on ground" % [e["type"], p.x])
			"chest":
				if not _supported(layout, p, 3.0):
					errs.append("chest %s is not on a surface" % e["id"])
			"exit":
				has_exit = true
				if not _supported(layout, p, 3.0):
					errs.append("exit is not on ground")
			"shard", "lamp":
				for s: Rect2 in layout["solids"]:
					if s.grow(-2.0).has_point(p):
						errs.append("%s %s is inside a solid" % [e["type"], e.get("id", "")])
		for sp: Rect2 in layout["spikes"]:
			if String(e["type"]) in ["enemy", "post", "npc", "chest"] and sp.grow(36.0).has_point(p) and p.y > sp.position.y - 80.0:
				errs.append("%s too close to spikes at x=%.0f" % [e["type"], p.x])
	if posts == 0:
		errs.append("level has no checkpoint")
	if not has_exit:
		errs.append("level has no exit")
	if String(def.get("boss", "")) != "":
		var arena: Dictionary = layout["arena"]
		if arena.is_empty():
			errs.append("boss level without an arena")
		else:
			var near := false
			for e: Dictionary in layout["entities"]:
				if String(e["type"]) == "post" and e["pos"].x < float(arena["x0"]) and float(arena["x0"]) - e["pos"].x < 900.0:
					near = true
			if not near:
				errs.append("no checkpoint within 900px before the boss arena")
	return errs


static func _supported(layout: Dictionary, p: Vector2, tol: float) -> bool:
	for s: Rect2 in layout["solids"]:
		if p.x >= s.position.x and p.x <= s.end.x and absf(p.y - s.position.y) <= tol:
			return true
	for s: Rect2 in layout["lumens"]:
		if p.x >= s.position.x and p.x <= s.end.x and absf(p.y - s.position.y) <= tol:
			return true
	return false
