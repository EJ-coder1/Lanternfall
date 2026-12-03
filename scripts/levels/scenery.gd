class_name Scenery
extends RefCounted
## Builds the look of a region: sky, stars, parallax layers, textured ground and props.
## Used by levels, the main menu and the world map.

const REPEAT_W := 1800.0


static func sky(parent: Node, biome: Dictionary, moon_pos: Vector2 = Vector2(1000, 170)) -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.layer = -20
	parent.add_child(layer)
	var top: Color = biome["sky_top"]
	var bottom: Color = biome["sky_bottom"]
	var p := Polygon2D.new()
	p.polygon = PackedVector2Array([Vector2(-400, -400), Vector2(2800, -400), Vector2(2800, 1400), Vector2(-400, 1400)])
	p.vertex_colors = PackedColorArray([top, top, bottom, bottom])
	layer.add_child(p)
	var region := String(biome["tex"]).trim_prefix("ground_")
	var path := backdrop_path(region, GameState.quality)
	if ResourceLoader.exists(path):
		var painting := TextureRect.new()
		painting.name = "RegionalPainting"
		painting.add_to_group("region_backdrop")
		painting.set_meta("region", region)
		painting.texture = load(path) as Texture2D
		painting.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		painting.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		painting.mouse_filter = Control.MOUSE_FILTER_IGNORE
		painting.modulate = Color(0.84, 0.87, 0.9, 0.90)
		layer.add_child(painting)
		painting.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	if String(biome["particles"]) in ["stars", "motes"] or bool(biome["moon"]):
		var star_polys: Array[PackedVector2Array] = []
		var star_cols := PackedColorArray()
		for i in 70:
			var sz := rng.randf_range(1.2, 2.6)
			var o := Vector2(rng.randf_range(0, 1500), rng.randf_range(0, 380))
			star_polys.append(PackedVector2Array([o, o + Vector2(sz, 0), o + Vector2(sz, sz), o + Vector2(0, sz)]))
			star_cols.append(Color(1, 1, 1, rng.randf_range(0.25, 0.8)))
		var stars := MeshInstance2D.new()
		stars.mesh = mesh_from(star_polys, star_cols)
		layer.add_child(stars)
	if bool(biome["moon"]):
		Draw.glow(layer, 220.0, Color(0.7, 0.95, 0.9, 0.16), moon_pos)
		Draw.poly(layer, Draw.ellipse_pts(62, 62, 32), Color("f4fcf8"), Color("cfe8e0"), Color(0, 0, 0, 0), 0.0, moon_pos)
		Draw.poly(layer, Draw.ellipse_pts(14, 14, 14, Vector2(-18, -10)), Color(0.8, 0.9, 0.88, 0.5), Color(0.8, 0.9, 0.88, 0.5), Color(0, 0, 0, 0), 0.0, moon_pos)
		Draw.poly(layer, Draw.ellipse_pts(9, 9, 12, Vector2(20, 16)), Color(0.8, 0.9, 0.88, 0.45), Color(0.8, 0.9, 0.88, 0.45), Color(0, 0, 0, 0), 0.0, moon_pos)
	return layer


static func backdrop_path(region: String, quality: int) -> String:
	var variant := "_low" if quality == 1 else ""
	return "res://assets/backdrops/%s%s.webp" % [region, variant]


static func apply_quality(tree: SceneTree, quality: int) -> void:
	for painting: TextureRect in tree.get_nodes_in_group("region_backdrop"):
		var path := backdrop_path(String(painting.get_meta("region")), quality)
		if painting.texture.resource_path != path:
			painting.texture = load(path) as Texture2D
	for particles: CPUParticles2D in tree.get_nodes_in_group("ambient_particles"):
		particles.amount = ambient_count(quality)
	for light: Light2D in tree.get_nodes_in_group("dyn_light"):
		light.enabled = quality == 0
	for group in ["outline", "glow"]:
		for item: CanvasItem in tree.get_nodes_in_group(group):
			item.visible = quality == 0


static func parallax(parent: Node, biome: Dictionary, autoscroll: bool = false) -> void:
	var idx := 0
	for L: Dictionary in biome["layers"]:
		var p := Parallax2D.new()
		p.scroll_scale = Vector2(float(L["scroll"]), 1.0)
		p.repeat_size = Vector2(REPEAT_W, 0)
		p.repeat_times = 3
		p.z_index = -30 + idx * 2
		if autoscroll:
			p.autoscroll = Vector2(-10.0 * float(L["scroll"]), 0.0)
		var polys := layer_polys(String(L["kind"]), float(L["y"]), 31 * (idx + 1))
		var inst := MeshInstance2D.new()
		inst.mesh = mesh_from(polys)
		inst.modulate = L["color"]
		p.add_child(inst)
		parent.add_child(p)
		idx += 1


static func mesh_from(polys: Array[PackedVector2Array], colors: PackedColorArray = PackedColorArray(),
		vertex_colors: Array[PackedColorArray] = []) -> ArrayMesh:
	## Bakes many flat polygons into ONE mesh so they cost a single draw call.
	var verts := PackedVector2Array()
	var idx := PackedInt32Array()
	var cols := PackedColorArray()
	for i in polys.size():
		var poly := polys[i]
		var tri := Geometry2D.triangulate_polygon(poly)
		if tri.is_empty():
			continue
		var base := verts.size()
		verts.append_array(poly)
		if not vertex_colors.is_empty():
			cols.append_array(vertex_colors[i])
		else:
			for j in poly.size():
				cols.append(colors[i] if i < colors.size() else Color.WHITE)
		for t in tri:
			idx.append(base + t)
	var mesh := ArrayMesh.new()
	if verts.is_empty():
		return mesh
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = idx
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh


static func layer_polys(kind: String, base_y: float, seed_value: int) -> Array[PackedVector2Array]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var out: Array[PackedVector2Array] = []
	match kind:
		"peaks":
			var pts := PackedVector2Array([Vector2(0, base_y + 600)])
			var x := 0.0
			while x <= REPEAT_W:
				var h := 150.0 + 90.0 * sin(TAU * 2.0 * x / REPEAT_W) + 50.0 * sin(TAU * 5.0 * x / REPEAT_W + 1.0)
				pts.append(Vector2(x, base_y - h))
				x += 60.0
			pts.append(Vector2(REPEAT_W, base_y + 600))
			out.append(pts)
		"pines", "pines_tall":
			var tall := kind == "pines_tall"
			var x2 := 60.0
			while x2 < REPEAT_W - 120.0:
				var h2 := rng.randf_range(210.0, 300.0) if tall else rng.randf_range(120.0, 200.0)
				var w := h2 * 0.38
				for tier in 3:
					var ty := base_y - h2 * (0.35 + 0.25 * tier)
					var tw := w * (1.0 - 0.28 * tier)
					out.append(PackedVector2Array([Vector2(x2 - tw, ty + h2 * 0.3), Vector2(x2 + tw, ty + h2 * 0.3), Vector2(x2, ty - h2 * 0.12)]))
				out.append(PackedVector2Array([Vector2(x2 - 5, base_y), Vector2(x2 + 5, base_y), Vector2(x2 + 5, base_y - h2 * 0.4), Vector2(x2 - 5, base_y - h2 * 0.4)]))
				x2 += rng.randf_range(90.0, 170.0) if tall else rng.randf_range(60.0, 110.0)
		"spires":
			var x3 := 40.0
			while x3 < REPEAT_W - 100.0:
				var h3 := rng.randf_range(160.0, 380.0)
				var w3 := rng.randf_range(26.0, 54.0)
				out.append(PackedVector2Array([Vector2(x3 - w3, base_y), Vector2(x3 - w3 * 0.3, base_y - h3 * 0.8), Vector2(x3, base_y - h3), Vector2(x3 + w3 * 0.5, base_y - h3 * 0.7), Vector2(x3 + w3, base_y)]))
				x3 += rng.randf_range(70.0, 150.0)
		"stalactites":
			out.append(PackedVector2Array([Vector2(0, base_y - 500), Vector2(REPEAT_W, base_y - 500), Vector2(REPEAT_W, base_y), Vector2(0, base_y)]))
			var x4 := 30.0
			while x4 < REPEAT_W - 60.0:
				var h4 := rng.randf_range(80.0, 260.0)
				var w4 := rng.randf_range(24.0, 50.0)
				out.append(PackedVector2Array([Vector2(x4 - w4, base_y - 2), Vector2(x4, base_y + h4), Vector2(x4 + w4, base_y - 2)]))
				x4 += rng.randf_range(60.0, 140.0)
		"ruins":
			var x5 := 30.0
			while x5 < REPEAT_W - 220.0:
				var w5 := rng.randf_range(90.0, 170.0)
				var h5 := rng.randf_range(160.0, 360.0)
				var pts5 := PackedVector2Array([Vector2(x5, base_y), Vector2(x5, base_y - h5)])
				var cx := x5
				while cx < x5 + w5 - 20.0:
					pts5.append(Vector2(cx, base_y - h5 - 18.0))
					pts5.append(Vector2(cx + 18.0, base_y - h5 - 18.0))
					pts5.append(Vector2(cx + 18.0, base_y - h5))
					pts5.append(Vector2(cx + 36.0, base_y - h5))
					cx += 36.0
				pts5.append(Vector2(x5 + w5, base_y - h5))
				pts5.append(Vector2(x5 + w5, base_y))
				out.append(pts5)
				x5 += w5 + rng.randf_range(60.0, 200.0)
		"pillars":
			var x6 := 60.0
			while x6 < REPEAT_W - 100.0:
				var h6 := rng.randf_range(260.0, 520.0)
				var w6 := rng.randf_range(34.0, 56.0)
				out.append(PackedVector2Array([Vector2(x6 - w6 * 0.5, base_y), Vector2(x6 - w6 * 0.4, base_y - h6), Vector2(x6 - w6 * 0.8, base_y - h6), Vector2(x6 - w6 * 0.8, base_y - h6 - 18.0),
					Vector2(x6 + w6 * 0.8, base_y - h6 - 18.0), Vector2(x6 + w6 * 0.8, base_y - h6), Vector2(x6 + w6 * 0.4, base_y - h6), Vector2(x6 + w6 * 0.5, base_y)]))
				x6 += rng.randf_range(160.0, 320.0)
		"fog":
			for i in 5:
				var fx := rng.randf_range(0.0, REPEAT_W - 420.0)
				var fy := base_y - rng.randf_range(0.0, 120.0)
				out.append(PackedVector2Array([Vector2(fx, fy), Vector2(fx + 400, fy - 12), Vector2(fx + 360, fy + 44), Vector2(fx + 22, fy + 40)]))
	return out


# ----------------------------------------------------------------- ground

static func timber_shelf(body: Node2D, size: Vector2) -> void:
	var w := size.x
	var h := size.y
	Draw.poly(body, [Vector2(6, h), Vector2(15, h), Vector2(w, 26), Vector2(w, 33)],
		Color("997551"), Color("593e32"))
	Draw.poly(body, [Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(2, h)],
		Color("ebc78c"), Color("81573e"))
	Draw.poly(body, [Vector2(6, 0), Vector2(11, 0), Vector2(11, h), Vector2(6, h)],
		Color("b6cfda"), Color("596c7c"), Color.TRANSPARENT)


static func solid_visual(body: Node2D, r: Rect2, biome: Dictionary, rng: RandomNumberGenerator) -> void:
	var w := r.size.x
	var h := r.size.y
	var fill := Polygon2D.new()
	var pts := PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)])
	fill.polygon = pts
	var tex_path := "res://assets/textures/%s.png" % biome["tex"]
	if ResourceLoader.exists(tex_path):
		fill.texture = load(tex_path) as Texture2D
		fill.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		var uv := PackedVector2Array()
		for v in pts:
			uv.append(v + r.position)
		fill.uv = uv
	else:
		fill.color = Color("26363a")
	var deep := Color(0.22, 0.22, 0.28)
	fill.vertex_colors = PackedColorArray([Color.WHITE, Color.WHITE, deep, deep])
	body.add_child(fill)
	# jagged moss / frost / ash / light trim along the top edge
	var top: Color = biome["top"]
	var hi: Color = biome["top_hi"]
	var edge := PackedVector2Array([Vector2(-1, -3), Vector2(w + 1, -3)])
	var x := w
	var lower: Array[Vector2] = []
	while x > 0.0:
		lower.append(Vector2(x, 11.0 + rng.randf_range(0.0, 11.0)))
		x -= 13.0
	lower.append(Vector2(-1, 14))
	for v in lower:
		edge.append(v)
	var cols := PackedColorArray()
	for v in edge:
		cols.append(hi.lerp(top, clampf((v.y + 3.0) / 24.0, 0.0, 1.0)))
	var highlight := PackedVector2Array([Vector2(0, -3), Vector2(w, -3), Vector2(w, 0), Vector2(0, 0)])
	var underside := PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, 34), Vector2(0, 34)])
	var bright := hi.lightened(0.25)
	var shadow := Color(0, 0, 0, 0.35)
	var clear := Color(0, 0, 0, 0)
	var trim := MeshInstance2D.new()
	trim.mesh = mesh_from([edge, highlight, underside], PackedColorArray(),
			[cols, PackedColorArray([bright, bright, bright, bright]), PackedColorArray([shadow, shadow, clear, clear])])
	body.add_child(trim)


# ------------------------------------------------------------------ props

static func make_prop(biome_id: String, rng: RandomNumberGenerator, lit_allowed: bool) -> Node2D:
	var n := Node2D.new()
	n.z_index = -1
	match biome_id:
		"wilds":
			if rng.randf() < 0.55:
				for i in 4:
					var a := -0.7 + i * 0.45
					var len := rng.randf_range(26.0, 44.0)
					Draw.poly(n, [Vector2(-2, 0), Vector2(sin(a) * len - 4, -cos(a) * len), Vector2(sin(a) * len + 4, -cos(a) * len + 4), Vector2(3, 0)],
						Color("4ab070"), Color("1f6a40"), Color(0.02, 0.1, 0.05, 0.85), 1.2)
			else:
				Draw.poly(n, [Vector2(-3, 0), Vector2(3, 0), Vector2(2, -18), Vector2(-2, -18)], Color("c8d8c8"), Color("7a9a88"), Color(0.05, 0.1, 0.08, 0.85), 1.2)
				Draw.glow(n, 22.0, Color(0.4, 1.0, 0.8, 0.35), Vector2(0, -22))
				Draw.poly(n, Draw.dome_pts(11, 9, 8), Color("7affd0"), Color("2aa890"), Color(0.02, 0.15, 0.12, 0.9), 1.2, Vector2(0, -16))
		"caverns":
			var cols := [Color("a8d8ff"), Color("7a98f0"), Color("c8e8ff")]
			for i in 3:
				var h := rng.randf_range(24.0, 62.0)
				var x := (i - 1) * 14.0
				Draw.poly(n, [Vector2(x - 8, 0), Vector2(x - 3, -h * 0.7), Vector2(x + 1, -h), Vector2(x + 7, -h * 0.6), Vector2(x + 9, 0)], cols[i], Color("3a4ad0"), Color(0.03, 0.05, 0.25, 0.9), 1.6)
			Draw.glow(n, 54.0, Color(0.4, 0.7, 1.0, 0.35), Vector2(0, -24))
			if lit_allowed:
				var l := Fx.make_light(Color(0.5, 0.8, 1.0), 260.0, 0.8)
				l.position = Vector2(0, -26)
				n.add_child(l)
		"keep":
			if rng.randf() < 0.5:
				Draw.poly(n, [Vector2(-3, 0), Vector2(3, 0), Vector2(2.4, -60), Vector2(-2.4, -60)], Color("5a4a40"), Color("2a2018"), Color(0, 0, 0, 0.9), 1.4)
				Draw.poly(n, [Vector2(-9, -58), Vector2(9, -58), Vector2(6, -68), Vector2(-6, -68)], Color("6a5a50"), Color("2a2018"), Color(0, 0, 0, 0.9), 1.4)
				var fl := Draw.poly(n, [Vector2(-6, -66), Vector2(0, -92), Vector2(6, -66)], Color("ffe090"), Color("ff6a20"), Color(0, 0, 0, 0), 0.0)
				fl.set_meta("flicker", true)
				Draw.glow(n, 60.0, Color(1.0, 0.55, 0.2, 0.45), Vector2(0, -74))
				if lit_allowed:
					var tl := Fx.make_light(Color(1.0, 0.6, 0.3), 340.0, 0.95)
					tl.position = Vector2(0, -76)
					n.add_child(tl)
			else:
				for i in 3:
					var rx := (i - 1) * 16.0
					Draw.poly(n, [Vector2(rx - 10, 0), Vector2(rx - 6, -16 - i * 4), Vector2(rx + 6, -14), Vector2(rx + 11, 0)], Color("6a5a58"), Color("2e2220"), Color(0, 0, 0, 0.9), 1.4)
		"sky":
			var h := rng.randf_range(21.0, 44.0)
			Draw.poly(n, [Vector2(-11,0),Vector2(-8,-h),Vector2(5,-h-5),Vector2(12,0)], Color("c4c5af"), Color("676c74"))
			Draw.poly(n, [Vector2(-10,-h+6),Vector2(6,-h+1),Vector2(7,-h+5),Vector2(-10,-h+10)], Color("b49361"))
			if rng.randf() < 0.4:
				Draw.poly(n, [Vector2(-3,-h-4),Vector2(-1,-h-25),Vector2(15,-h-20),Vector2(1,-h-16),Vector2(1,-h-4)], Color("8bbcaf"), Color("4e7c78"))
		"frost":
			if rng.randf() < 0.32:
				# Cloth markers show above the drifts along Kael's supply trail.
				Draw.poly(n, [Vector2(-3, 0), Vector2(2, 0), Vector2(7, -66), Vector2(3, -67)], Color("a07b5b"), Color("473d38"))
				Draw.poly(n, [Vector2(4, -63), Vector2(-14, -61), Vector2(-28, -67), Vector2(-21, -56), Vector2(-28, -54), Vector2(-10, -51), Vector2(5, -56)], Color("cb9375"), Color("815f62"))
			else:
				var height := rng.randf_range(11.0, 33.0)
				Draw.poly(n, [Vector2(-23, 0), Vector2(-12, -height), Vector2(7, -height - 2), Vector2(19, -height * 0.4), Vector2(24, 0)], Color("90a9b5"), Color("40596b"))
				Draw.poly(n, [Vector2(-17, -height * 0.6), Vector2(-12, -height - 2), Vector2(7, -height - 4), Vector2(17, -height * 0.55), Vector2(2, -height * 0.68), Vector2(-6, -height * 0.52)], Color("ecf7ed"), Color("a7c2cc"))
		"sanctum":
			if rng.randf() < 0.5:
				Draw.poly(n, [Vector2(-8, 0), Vector2(8, 0), Vector2(6, -34), Vector2(-6, -34)], Color("8a78b8"), Color("3a2c60"), Color(0.03, 0.01, 0.08, 0.9), 1.4)
				Draw.poly(n, [Vector2(-14, -32), Vector2(14, -32), Vector2(10, -42), Vector2(-10, -42)], Color("a490d0"), Color("4a3a78"), Color(0.03, 0.01, 0.08, 0.9), 1.4)
				Draw.glow(n, 50.0, Color(0.8, 0.55, 1.0, 0.45), Vector2(0, -52))
				Draw.poly(n, [Vector2(-5, -42), Vector2(0, -64), Vector2(5, -42)], Color("f0e0ff"), Color("b070ff"), Color(0, 0, 0, 0), 0.0)
				if lit_allowed:
					var bl := Fx.make_light(Color(0.75, 0.5, 1.0), 320.0, 0.9)
					bl.position = Vector2(0, -52)
					n.add_child(bl)
			else:
				for i in 2:
					var h2 := rng.randf_range(20.0, 42.0)
					Draw.poly(n, [Vector2(i * 16 - 8, 0), Vector2(i * 16 - 2, -h2), Vector2(i * 16 + 8, 0)], Color("d0b0ff"), Color("7a50c8"), Color(0.08, 0.02, 0.2, 0.9), 1.4)
	return n


static func ambient_count(quality: int) -> int:
	return 12 if quality == 1 else 36


static func ambient_particles(biome: Dictionary, quality: int) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	var kind := String(biome["particles"])
	p.local_coords = false
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(700, 300)
	p.color = biome["p_color"]
	p.add_to_group("ambient_particles")
	p.amount = ambient_count(quality)
	p.lifetime = 5.0
	p.gravity = Vector2(0, -5)
	p.initial_velocity_min = 4.0
	p.initial_velocity_max = 14.0
	p.scale_amount_min = 1.5
	p.scale_amount_max = 3.5
	match kind:
		"snow":
			p.direction = Vector2(-0.65, 1.0)
			p.spread = 15.0
			p.gravity = Vector2(-5, 10)
			p.initial_velocity_min = 30.0
			p.initial_velocity_max = 48.0
		"embers":
			p.gravity = Vector2(8, -60)
			p.initial_velocity_min = 10.0
			p.initial_velocity_max = 40.0
			p.lifetime = 3.2
			p.scale_amount_max = 4.0
		"motes":
			p.gravity = Vector2(0, -10)
			p.scale_amount_max = 3.0
		"stars":
			p.gravity = Vector2(0, -3)
			p.scale_amount_min = 1.2
			p.scale_amount_max = 2.6
	p.z_index = 8
	return p
