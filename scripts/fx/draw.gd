class_name Draw
extends RefCounted
## Tiny helpers for drawing shaded, outlined shapes out of Polygon2D nodes.


static var _additive: CanvasItemMaterial


static func poly(parent: Node, pts: Array, top: Color, bottom: Color = Color(0, 0, 0, 0), outline: Color = Color(0.03, 0.05, 0.07, 0.95),
		ow: float = 1.8, pos: Vector2 = Vector2.ZERO) -> Polygon2D:
	if bottom.a == 0.0:
		bottom = top
	var p := Polygon2D.new()
	var packed := PackedVector2Array(pts)
	p.polygon = packed
	var miny := INF
	var maxy := -INF
	for v: Vector2 in packed:
		miny = minf(miny, v.y)
		maxy = maxf(maxy, v.y)
	var cols := PackedColorArray()
	for v: Vector2 in packed:
		cols.append(top.lerp(bottom, clampf((v.y - miny) / maxf(1.0, maxy - miny), 0.0, 1.0)))
	p.vertex_colors = cols
	p.position = pos
	parent.add_child(p)
	if outline.a > 0.0 and ow > 0.0:
		var ln := Line2D.new()
		ln.points = packed
		ln.closed = true
		ln.width = ow
		ln.default_color = outline
		ln.joint_mode = Line2D.LINE_JOINT_ROUND
		ln.add_to_group("outline")
		ln.visible = GameState.quality == 0
		p.add_child(ln)
	return p


static func ellipse_pts(rx: float, ry: float, n: int = 18, center: Vector2 = Vector2.ZERO) -> Array:
	var pts: Array = []
	for i in n:
		var a := TAU * float(i) / float(n)
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


static func dome_pts(rx: float, ry: float, n: int = 12) -> Array:
	var pts: Array = []
	for i in range(n + 1):
		var a := PI * float(i) / float(n)
		pts.append(Vector2(-cos(a) * rx, -sin(a) * ry))
	return pts


static func glow(parent: Node, radius: float, color: Color, pos: Vector2 = Vector2.ZERO) -> Polygon2D:
	## Soft additive glow: a triangle fan whose centre is bright and rim is transparent.
	var p := Polygon2D.new()
	var pts := PackedVector2Array([Vector2.ZERO])
	var cols := PackedColorArray([color])
	var tris: Array = []
	var n := 20
	for i in n:
		var a := TAU * float(i) / float(n)
		pts.append(Vector2(cos(a), sin(a)) * radius)
		cols.append(Color(color.r, color.g, color.b, 0.0))
	for i in n:
		tris.append(PackedInt32Array([0, 1 + i, 1 + (i + 1) % n]))
	p.polygon = pts
	p.polygons = tris
	p.vertex_colors = cols
	p.position = pos
	if _additive == null:
		_additive = CanvasItemMaterial.new()
		_additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = _additive
	p.add_to_group("glow")
	p.visible = GameState.quality == 0
	parent.add_child(p)
	return p


static func rect_pts(x: float, y: float, w: float, h: float) -> Array:
	return [Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)]
