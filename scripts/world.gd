class_name World
extends Node3D
## Lays out the whole North Pole: places, roads, trees, lights, and the spots where its people do things.

const TREE_AT := Vector2(0, 8)
const LAKE := Vector2(112, 104)
const LAKE_R := 29.0
const MEADOW := Vector2(-100, 48)
const LOOKOUT := Vector2(10, -150)
const GROVE := Vector2(168, 4)
const SNOWMEN := Vector2(-166, -14)
const CANDY := Vector2(18, 114)

var land: Terrain
var nodes := {}              # name -> Vector2
var edges: Array = []        # [a, b, width, channel]
var astar := AStar2D.new()
var node_id := {}
var spots: Array = []        # {kind, pos, look, node, pose}
var homes: Array = []        # {pos, node}
var indoor: Array = []       # {c, hs, rot, y}
var places: Array = []       # {name, c, r, note}
var rail_curve := Curve3D.new()
var tree_grid := {}
var gears: Array = []
var belts: Array = []        # {a, b, items}
var sleigh_at := Vector3.ZERO
var music_spots: Array = []
var _keep: Array = []        # [Vector2, radius] no trees or cottages here
var _rng := RandomNumberGenerator.new()


func build() -> void:
	_rng.seed = 2412
	land = Terrain.new()
	add_child(land)
	_layout()
	land.build(rail_curve)
	land.paint_begin()
	_paint_roads()
	_place_cottages()
	_plaza()
	_workshop()
	_factory()
	_tavern()
	_hangar()
	_cabin()
	_meadow()
	_lake()
	_station()
	_candy_forest()
	_grove()
	_lookout()
	_snowmen()
	_signposts()
	_lamps()
	_trees()
	_rocks()
	land.finish()
	_rail()
	_cull_small()
	_flush_lights()
	_link_nodes()


## Small things stop drawing once the haze would hide them anyway.
func _cull_small() -> void:
	for c in get_children():
		if c is MeshInstance3D and c.mesh != null:
			var s: Vector3 = c.mesh.get_aabb().size
			if maxf(s.x, s.z) < 7.0 and s.y < 9.0:
				c.visibility_range_end = 60.0 + maxf(s.x, maxf(s.y, s.z)) * 14.0
				if maxf(s.x, s.z) < 1.7:
					c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ------------------------------------------------------------------ layout
func _node(n: String, x: float, z: float) -> void:
	nodes[n] = Vector2(x, z)


func _edge(a: String, b: String, w := 4.6, ch := 0) -> void:
	edges.append([a, b, w, ch])


func _layout() -> void:
	for i in 8:
		var a := TAU * i / 8.0
		_node("p%d" % i, TREE_AT.x + sin(a) * 13.5, TREE_AT.y + cos(a) * 13.5)
	for i in 8:
		_edge("p%d" % i, "p%d" % ((i + 1) % 8), 0.0)
	_node("ws_door", 0, -30); _node("ws_in", 0, -42); _node("ws_l", -12, -46); _node("ws_r", 12, -46); _node("ws_back", 0, -56)
	_edge("p4", "ws_door", 9.0, 1); _edge("ws_door", "ws_in", 0.0); _edge("ws_in", "ws_l", 0.0); _edge("ws_in", "ws_r", 0.0); _edge("ws_in", "ws_back", 0.0)
	_node("e1", 34, 10); _node("tav", 45, 12); _node("tav_in", 54, 12); _node("e2", 40, 36); _node("st", 60, 60); _node("lk", 84, 88)
	_edge("p2", "e1", 6.0, 1); _edge("e1", "tav", 5.0, 1); _edge("tav", "tav_in", 0.0); _edge("e1", "e2"); _edge("e2", "st"); _edge("st", "lk")
	_node("f1", 58, -20); _node("f2", 76, -42); _node("fac", 93, -62); _node("fac_in", 104, -62); _node("gx", 112, -14); _node("grove", 160, 3)
	_edge("e1", "f1"); _edge("f1", "f2"); _edge("f2", "fac", 6.0); _edge("fac", "fac_in", 0.0); _edge("f2", "gx", 4.0); _edge("gx", "grove", 3.6)
	_node("n1", 46, -84); _node("n2", 42, -124); _node("n3", 36, -158); _node("n4", 8, -174); _node("n5", -14, -156); _node("top", 3, -146)
	_edge("f2", "n1", 3.8); _edge("n1", "n2", 3.8); _edge("n2", "n3", 3.6); _edge("n3", "n4", 3.4); _edge("n4", "n5", 3.4); _edge("n5", "top", 3.4)
	_node("w1", -34, 5); _node("w2", -58, 22); _node("mead", -80, 38); _node("h1", -60, -28); _node("dock", -92, -58); _node("dock_in", -92, -74); _node("s1w", -116, -30); _node("snowm", -156, -14)
	_edge("p6", "w1", 6.0, 1); _edge("w1", "w2"); _edge("w2", "mead"); _edge("w1", "h1"); _edge("h1", "dock", 6.0); _edge("dock", "dock_in", 0.0); _edge("h1", "s1w", 3.8); _edge("s1w", "snowm", 3.6)
	_node("s1", -3, 46); _node("s2", -28, 82); _node("cab", -56, 109); _node("cab_in", -62, 116); _node("candy", 14, 100)
	_edge("p0", "s1", 5.0, 1); _edge("s1", "s2"); _edge("s2", "cab", 4.0); _edge("cab", "cab_in", 0.0); _edge("s1", "candy", 4.0)

	var pts := [[30, 72], [62, 72], [100, 50], [134, 14], [150, -34], [142, -92], [100, -118], [52, -104], [0, -98], [-50, -112], [-116, -116],
		[-142, -64], [-136, 0], [-138, 54], [-106, 94], [-58, 86], [-20, 72]]
	for i in pts.size() + 1:
		var a: Array = pts[(i - 1 + pts.size()) % pts.size()]
		var b: Array = pts[i % pts.size()]
		var c: Array = pts[(i + 1) % pts.size()]
		var t := Vector3(c[0] - a[0], 0, c[1] - a[1]) / 6.0
		rail_curve.add_point(Vector3(b[0], 0, b[1]), -t, t)

	land.hills = [[LOOKOUT, 48.0, 31.0], [SNOWMEN, 34.0, 9.0], [Vector2(150, 60), 40.0, 13.0], [Vector2(-40, 150), 45.0, 12.0], [Vector2(-150, 110), 50.0, 16.0], [Vector2(70, 150), 38.0, 8.0], [Vector2(150, -140), 44.0, 14.0]]
	land.pads = [
		[Vector2(0, 6), Vector2.ZERO, 26.0, 0.0, 30.0],
		[Vector2(0, -50), Vector2(26, 20), 14.0, 0.0],
		[Vector2(112, -62), Vector2(17, 23), 14.0, NAN],
		[Vector2(56, 12), Vector2(14, 13), 10.0, NAN],
		[Vector2(-92, -80), Vector2(17, 22), 14.0, NAN],
		[Vector2(-92, -40), Vector2(7, 20), 12.0, NAN],
		[Vector2(-64, 118), Vector2.ZERO, 12.0, NAN, 11.0],
		[MEADOW, Vector2.ZERO, 14.0, NAN, 22.0],
		[LAKE, Vector2.ZERO, 16.0, NAN, 37.0],
		[Vector2(62, 65), Vector2(14, 5), 9.0, NAN],
		[GROVE, Vector2.ZERO, 12.0, NAN, 10.0],
		[Vector2(5, -148), Vector2.ZERO, 7.0, NAN, 7.0],
		[SNOWMEN, Vector2.ZERO, 10.0, NAN, 8.0],
	]
	_keep = [[TREE_AT, 25.0], [Vector2(0, -50), 33.0], [Vector2(112, -62), 30.0], [Vector2(57, 12), 17.0], [Vector2(-92, -80), 26.0], [Vector2(-92, -42), 12.0],
		[Vector2(-64, 118), 13.0], [MEADOW, 26.0], [LAKE, 36.0], [Vector2(62, 65), 13.0], [CANDY, 20.0], [GROVE, 17.0], [Vector2(5, -148), 10.0], [SNOWMEN, 13.0]]
	places = [
		{"name": "Village Square", "c": TREE_AT, "r": 26.0, "note": "Where every road at the Pole begins"},
		{"name": "Santa's Workshop", "c": Vector2(0, -50), "r": 24.0, "note": "Real toys, made by real elves"},
		{"name": "The Robot Factory", "c": Vector2(110, -62), "r": 27.0, "note": "A hundred little JEANS?"},
		{"name": "The Elf Tavern", "c": Vector2(56, 12), "r": 14.0, "note": "Cocoa, always hot"},
		{"name": "Sleigh Hangar", "c": Vector2(-92, -72), "r": 24.0, "note": "Ears down. It goes very, very fast"},
		{"name": "Reindeer Meadow", "c": MEADOW, "r": 26.0, "note": "\"Excuse me. I'm on the team.\""},
		{"name": "Joedad's Cabin", "c": Vector2(-64, 116), "r": 17.0, "note": "Home, with a good warm rug"},
		{"name": "Frozen Lake", "c": LAKE, "r": 36.0, "note": "Slippery paws ahead"},
		{"name": "North Pole Station", "c": Vector2(62, 65), "r": 13.0, "note": "The Peppermint Express stops here"},
		{"name": "Candy Cane Forest", "c": CANDY, "r": 22.0, "note": "No licking the trees"},
		{"name": "Crystal Grove", "c": GROVE, "r": 18.0, "note": "It hums if you listen"},
		{"name": "The North Pole", "c": Vector2(5, -148), "r": 14.0, "note": "The very top of the world"},
		{"name": "Snowman Hill", "c": SNOWMEN, "r": 17.0, "note": "They only move when you blink"},
	]


func _paint_roads() -> void:
	land.paint_line(TREE_AT, TREE_AT, 42.0, 1, 1.0, 1.6)
	for e in edges:
		if e[2] > 0.0:
			var a: Vector2 = nodes[e[0]]
			var b: Vector2 = nodes[e[1]]
			land.paint_line(a, b, e[2], e[3], 1.0, 1.5)
	land.paint_rect(Vector2(-92, -42), Vector2(4.5, 20), 0.0, 1, 1.0, 1.5)
	for i in range(0, land.rail.size()):
		var p := land.rail[i]
		var q := land.rail[(i + 1) % land.rail.size()]
		land.paint_line(Vector2(p.x, p.z), Vector2(q.x, q.z), 3.6, 2, 1.0, 0.9)


func _road_dist(p: Vector2, skip := -1) -> float:
	var best := 1e9
	for i in edges.size():
		if i == skip or edges[i][2] <= 0.0:
			continue
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, nodes[edges[i][0]], nodes[edges[i][1]])) - edges[i][2] * 0.5)
	return best


func _rail_dist(p: Vector2) -> float:
	var best := 1e9
	for r in land.rail:
		best = minf(best, Vector2(r.x, r.z).distance_squared_to(p))
	return sqrt(best)


func _blocked(p: Vector2, r: float) -> bool:
	for k in _keep:
		if p.distance_to(k[0]) < k[1] + r:
			return true
	return false


func place(x: float, z: float, rot := 0.0, up := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, rot), land.at(x, z, up))


func spot(kind: String, p: Vector2, look: Vector2, node: String, pose := "idle") -> void:
	spots.append({"kind": kind, "pos": p, "look": look, "node": node, "pose": pose, "by": null})


# ------------------------------------------------------------------ cottages
func _place_cottages() -> void:
	var made := 0
	for ei in edges.size():
		var e: Array = edges[ei]
		if not ("%s-%s" % [e[0], e[1]]) in ["p6-w1", "w1-w2", "w2-mead", "w1-h1", "h1-dock", "p2-e1", "e1-e2", "e2-st", "e1-f1", "p0-s1", "s1-s2", "s1-candy"]:
			continue
		var a: Vector2 = nodes[e[0]]
		var b: Vector2 = nodes[e[1]]
		var l := a.distance_to(b)
		var dir := (b - a) / l
		var t := 6.0
		while t < l - 4.0:
			for side in [-1.0, 1.0]:
				var road := a + dir * (t + (3.0 if side > 0 else 0.0))
				var out: Vector2 = dir.orthogonal() * side
				var off: float = e[2] * 0.5 + 6.2 + _rng.randf() * 1.6
				var p := road + out * off
				if _blocked(p, 5.0) or _road_dist(p, ei) < 5.4 or _rail_dist(p) < 9.0:
					continue
				var rot := atan2(-out.x, -out.y)
				_cottage(p, rot, made)
				var door := p - out * 3.9
				var hn := "home%d" % made
				_node(hn, road.x + out.x * 1.0, road.y + out.y * 1.0)
				edges.append([e[0], hn, 0.0, 0])
				edges.append([hn, e[1], 0.0, 0])
				land.paint_line(road, door, 1.8, 0, 0.9, 0.8)
				homes.append({"pos": door, "node": hn})
				_keep.append([p, 5.6])
				made += 1
			t += 12.5


func _cottage(p: Vector2, rot: float, i: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 77 + i * 13
	land.paint_rect(p, Vector2(3.4, 3.0), rot, 3, 0.7, 2.6)
	var y := minf(land.h(p.x, p.y), minf(land.h(p.x + 3, p.y + 3), land.h(p.x - 3, p.y - 3)))
	var k := Kit.new(Transform3D(Basis(Vector3.UP, rot), Vector3(p.x, y - 0.15, p.y)))
	var w := r.randf_range(5.8, 7.4)
	var d := r.randf_range(5.0, 6.2)
	var h := r.randf_range(2.9, 3.4)
	var rise := r.randf_range(2.5, 3.5)
	var style := i % 6
	var wall: String = ["planks", "brick", "cream", "gingerbread", "planks", "logs"][style]
	var col: Color = [Color(0.92, 0.42, 0.36), Color.WHITE, Color(1, 0.97, 0.9), Color.WHITE, Color(0.42, 0.72, 0.62), Color.WHITE][style]
	k.box("stone", Vector3(0, -1.2, 0), Vector3(w + 0.4, 1.75, d + 0.4))
	k.box(wall, Vector3(0, 0.5, 0), Vector3(w, h - 0.4, d), col)
	k.extrude(wall, PackedVector2Array([Vector2(-w * 0.5, h), Vector2(w * 0.5, h), Vector2(0, h + rise)]), Vector3.ZERO, d, col, true, false)
	k.gable_roof(w, h, rise, d, 0.7, 0.5)
	var f := d * 0.5
	# timber framing
	var trim := "timber" if style != 3 else "snow"
	var tc := Color.WHITE
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			k.box(trim, Vector3(sx * (w * 0.5 - 0.04), 0.5, sz * (f - 0.04)), Vector3(0.28, h - 0.45, 0.28), tc)
	for sz in [-1.0, 1.0]:
		k.box(trim, Vector3(0, h - 0.12, sz * f), Vector3(w + 0.1, 0.22, 0.2), tc)
	if style in [0, 2, 4]:
		for sz in [-1.0, 1.0]:
			k.rod(trim, Vector3(-w * 0.27, h, sz * (f + 0.03)), Vector3(0, h + rise * 0.8, sz * (f + 0.03)), 0.09)
			k.rod(trim, Vector3(w * 0.27, h, sz * (f + 0.03)), Vector3(0, h + rise * 0.8, sz * (f + 0.03)), 0.09)
	# front
	var dx := -w * 0.2 if r.randf() < 0.5 else w * 0.2
	k.box("stone", Vector3(dx, -0.6, f + 0.5), Vector3(1.9, 1.02, 1.3))
	k.panel("door", Vector3(dx, 0.45, f + 0.08), 1.25, 2.2)
	k.gable_porch(dx, f)
	k.window(Vector3(-dx * 1.25, 1.35, f), 1.35, 1.35)
	k.window(Vector3(0, h + 0.35, f), 0.95, 1.25, 0.0, true)
	k.window(Vector3(w * 0.5, 1.35, 0), 1.3, 1.35, PI * 0.5)
	k.window(Vector3(-w * 0.5, 1.35, 0), 1.3, 1.35, -PI * 0.5)
	k.window(Vector3(0, 1.35, -f), 1.5, 1.35, PI)
	k.pool(Vector3(-dx * 1.25, 0.35, f + 2.2), 5.0, Color(0.5, 0.28, 0.1))
	# chimney
	var cx := w * 0.27 * (1.0 if dx < 0 else -1.0)
	k.box("brick", Vector3(cx, h + 0.4, -d * 0.18), Vector3(0.95, rise + 1.1, 0.95))
	k.box("snow", Vector3(cx, h + rise + 1.5, -d * 0.18), Vector3(1.15, 0.24, 1.15), Kit.SNOW)
	k.smoke(Vector3(cx, h + rise + 1.7, -d * 0.18))
	# lights along the eaves and gable
	var ez := f + 0.72
	var ey := h - 0.7 * rise / (w * 0.5) - 0.02
	var ex := w * 0.5 + 0.75
	k.fairy(Vector3(-ex, ey, ez), Vector3(0, h + rise - 0.02, ez), 0.05, 0.36)
	k.fairy(Vector3(0, h + rise - 0.02, ez), Vector3(ex, ey, ez), 0.05, 0.36)
	for s in [-1.0, 1.0]:
		k.fairy(Vector3(s * ex, ey, -f), Vector3(s * ex, ey, f), 0.12)
		k.icicles(Vector3(s * (ex - 0.05), ey + 0.1, -f), Vector3(s * (ex - 0.05), ey + 0.1, f), i * 2 + int(s))
	k.wreath(Vector3(0, h + rise * 0.72, f + 0.14), 0.32)
	# snow banked against the walls
	for s in 5:
		var a := r.randf() * TAU
		k.ball("snow", Vector3(cos(a) * w * 0.55, 0.0, -absf(sin(a)) * d * 0.55), Vector3(r.randf_range(0.8, 1.5), r.randf_range(0.35, 0.7), r.randf_range(0.7, 1.2)), Kit.SNOW, 9, 4, 0.5, 1.0)
	match i % 4:
		0: k.gift_pile(Vector3(-dx * 1.3, 0.12, f + 1.5), 4, 0.8, i)
		1: _snowman(k, Vector3(w * 0.5 + 1.0, 0.1, f + 1.2), 0.75, i)
		2: _yard_tree(k, Vector3(-dx * 1.6, 0.05, f + 1.7), 2.4)
		3: _log_stack(k, Vector3(w * 0.5 + 0.75, 0.1, 0.2))
	k.solid(Vector3(0, h * 0.5, 0), Vector3(w, h + 1.0, d))
	k.solid_points(PackedVector3Array([Vector3(-ex, ey, ez), Vector3(ex, ey, ez), Vector3(0, h + rise + 0.6, ez), Vector3(-ex, ey, -ez), Vector3(ex, ey, -ez), Vector3(0, h + rise + 0.6, -ez)]))
	k.commit(self)


func _snowman(k: Kit, p: Vector3, s: float, i: int) -> void:
	k.ball("snow", p + Vector3(0, 0.5, 0) * s, Vector3(0.75, 0.65, 0.75) * s, Kit.SNOW, 12, 7)
	k.ball("snow", p + Vector3(0, 1.35, 0) * s, Vector3(0.54, 0.5, 0.54) * s, Kit.SNOW, 12, 7)
	k.ball("snow", p + Vector3(0, 2.05, 0) * s, Vector3(0.4, 0.38, 0.4) * s, Kit.SNOW, 12, 7)
	k.cyl("plain", p + Vector3(0, 2.05, 0.34) * s, 0.07 * s, 0.01, 0.5 * s, Color(0.98, 0.52, 0.14), 6, false, Basis(Vector3.RIGHT, PI * 0.5))
	for e in [-1.0, 1.0]:
		k.ball("plain", p + Vector3(0.14 * e, 2.17, 0.35) * s, Vector3.ONE * 0.05 * s, Color(0.08, 0.08, 0.12), 6, 4)
		k.rod("timber", p + Vector3(0.45 * e, 1.45, 0) * s, p + Vector3(1.15 * e, 1.95, 0.1) * s, 0.035 * s)
	for b in 3:
		k.ball("plain", p + Vector3(0, 1.15 + b * 0.18, 0.53 - absf(b - 1) * 0.03) * s, Vector3.ONE * 0.045 * s, Color(0.1, 0.1, 0.14), 6, 4)
	k.cyl("gloss", p + Vector3(0, 1.68, 0) * s, 0.42 * s, 0.38 * s, 0.17 * s, Kit.BULBS[i % 5] * 0.8, 12)
	if i % 2 == 0:
		k.cyl("plain", p + Vector3(0, 2.33, 0) * s, 0.5 * s, 0.5 * s, 0.06 * s, Color(0.12, 0.13, 0.2), 12)
		k.cyl("plain", p + Vector3(0, 2.38, 0) * s, 0.31 * s, 0.33 * s, 0.5 * s, Color(0.14, 0.15, 0.23), 12)
		k.cyl("gloss", p + Vector3(0, 2.4, 0) * s, 0.33 * s, 0.335 * s, 0.1 * s, Kit.RED, 12)
	else:
		k.cyl("gloss", p + Vector3(0, 2.3, 0) * s, 0.38 * s, 0.05 * s, 0.6 * s, Kit.RED, 10)
		k.ball("snow", p + Vector3(0, 2.92, 0) * s, Vector3.ONE * 0.12 * s, Kit.SNOW, 7, 5)
	k.solid(p + Vector3(0, 1.1 * s, 0), Vector3(1.1 * s, 2.2 * s, 1.1 * s))


func _yard_tree(k: Kit, p: Vector3, h: float, star := true) -> void:
	k.cyl("timber", p, 0.06 * h, 0.05 * h, 0.2 * h)
	for t in 4:
		var y := h * (0.12 + t * 0.2)
		var r := h * (0.33 - t * 0.065)
		k.cyl("needles", p + Vector3(0, y, 0), r, r * 0.25, h * 0.29, Kit.WHITE, 11, false)
		k.cyl("snow", p + Vector3(0, y + h * 0.13, 0), r * 0.68, r * 0.24, h * 0.165, Kit.SNOW, 11)
		for b in 9:
			var a := TAU * b / 9.0 + t
			k.bulb(p + Vector3(cos(a) * r, y + 0.03, sin(a) * r), Kit.BULBS[(b + t) % 5], 0.065)
	if star:
		_star(k, p + Vector3(0, h * 1.05, 0), h * 0.07)


func _star(k: Kit, p: Vector3, s: float) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := PI * 0.5 + TAU * i / 10.0
		var r := s * (1.0 if i % 2 == 0 else 0.45)
		pts.append(Vector2(cos(a) * r, sin(a) * r) + Vector2(p.x, p.y))
	k.extrude("glow", pts, Vector3(0, 0, p.z), s * 0.3, Color(1.0, 0.86, 0.4))
	k.halo(p, s * 6.0, Color(1.0, 0.8, 0.4))


func _log_stack(k: Kit, p: Vector3) -> void:
	for j in 3:
		for i in 4 - j:
			k.cyl("timber", p + Vector3(0, 0.17 + j * 0.27, -0.55 + (i + j * 0.5) * 0.33), 0.16, 0.16, 1.3, Color(1.25, 1.1, 0.95), 7, true, Basis(Vector3.BACK, PI * 0.5))
	k.box("snow", p + Vector3(-0.65, 0.86, -0.05), Vector3(1.35, 0.12, 0.6), Kit.SNOW)


# ------------------------------------------------------------------ big enterable halls
## Walls with a doorway, floor, windows and roof. Front faces +Z.
func _hall(k: Kit, w: float, d: float, h: float, rise: float, dw: float, dh: float, wall: String, col: Color, floor_mat: String, win_gap: float, win_h: float, open_back := false) -> void:
	var t := 0.6
	var hw := w * 0.5
	var hd := d * 0.5
	land.paint_rect(Vector2(k.world.origin.x, k.world.origin.z), Vector2(hw, hd), k.world.basis.get_euler().y, 3, 0.75, 3.0)
	k.box("stone", Vector3(0, -1.5, 0), Vector3(w + 0.8, 1.56, d + 0.8))
	k.quad(floor_mat, Vector3(-hw, 0.08, hd), Vector3(hw, 0.08, hd), Vector3(hw, 0.08, -hd), Vector3(-hw, 0.08, -hd), Vector3.UP,
		Color.WHITE, [Vector2(0, d) / 3.4, Vector2(w, d) / 3.4, Vector2(w, 0) / 3.4, Vector2.ZERO])
	for s in [-1.0, 1.0]:
		k.box(wall, Vector3(s * (hw - t * 0.5), 0, 0), Vector3(t, h, d), col)
		k.solid(Vector3(s * (hw - t * 0.5), h * 0.5, 0), Vector3(t, h, d))
		k.box("stone", Vector3(s * (hw + 0.06), 0, 0), Vector3(0.3, 1.0, d + 0.3))
	var faces := [1.0, -1.0]
	for s in faces:
		var z: float = s * (hd - t * 0.5)
		if s > 0.0 or open_back:
			var pw := (w - dw) * 0.5
			for q in [-1.0, 1.0]:
				k.box(wall, Vector3(q * (hw - pw * 0.5), 0, z), Vector3(pw, h, t), col)
				k.solid(Vector3(q * (hw - pw * 0.5), h * 0.5, z), Vector3(pw, h, t))
			k.box(wall, Vector3(0, dh, z), Vector3(dw, h - dh, t), col, 0.0, 0.05)
			k.solid(Vector3(0, (h + dh) * 0.5, z), Vector3(dw, h - dh, t))
			# door frame
			for q in [-1.0, 1.0]:
				k.box("gold", Vector3(q * (dw * 0.5 + 0.12), 0, z), Vector3(0.36, dh + 0.15, t + 0.35), Kit.GOLD)
			k.box("gold", Vector3(0, dh, z), Vector3(dw + 0.6, 0.36, t + 0.35), Kit.GOLD)
		else:
			k.box(wall, Vector3(0, 0, z), Vector3(w, h, t), col)
			k.solid(Vector3(0, h * 0.5, z), Vector3(w, h, t))
			for q in int(w / 6.0):
				k.window(Vector3((q - (int(w / 6.0) - 1) * 0.5) * 6.0, 1.9, -hd), 2.6, win_h * 0.9, PI, true)
			k.window(Vector3(0, h + rise * 0.2, -hd), rise * 0.4, rise * 0.45, PI, true)
		k.extrude(wall, PackedVector2Array([Vector2(-hw, h), Vector2(hw, h), Vector2(0, h + rise)]), Vector3(0, 0, z), t, col, true, false)
	k.gable_roof(w, h, rise, d, 1.0, 0.75)
	var ex := hw + 1.0
	var ey := h - rise / hw
	k.solid_points(PackedVector3Array([Vector3(-ex, ey, hd + 1), Vector3(0, h + rise, hd + 1), Vector3(-ex, ey, -hd - 1), Vector3(0, h + rise, -hd - 1), Vector3(-ex, ey + 1, hd + 1), Vector3(0, h + rise + 1, hd + 1), Vector3(-ex, ey + 1, -hd - 1), Vector3(0, h + rise + 1, -hd - 1)]))
	k.solid_points(PackedVector3Array([Vector3(ex, ey, hd + 1), Vector3(0, h + rise, hd + 1), Vector3(ex, ey, -hd - 1), Vector3(0, h + rise, -hd - 1), Vector3(ex, ey + 1, hd + 1), Vector3(0, h + rise + 1, hd + 1), Vector3(ex, ey + 1, -hd - 1), Vector3(0, h + rise + 1, -hd - 1)]))
	# rafters
	var n := int(d / 5.0)
	for i in n + 1:
		var z := lerpf(-hd + 0.9, hd - 0.9, float(i) / n)
		k.box("timber", Vector3(0, h - 0.4, z), Vector3(w - t * 2, 0.4, 0.4), Color.WHITE, 0.0, 0.0)
		k.rod("timber", Vector3(-hw * 0.5, h, z), Vector3(0, h + rise * 0.9, z), 0.17)
		k.rod("timber", Vector3(hw * 0.5, h, z), Vector3(0, h + rise * 0.9, z), 0.17)
		for s in [-1.0, 1.0]:
			k.box("timber", Vector3(s * (hw - t - 0.15), 0, z), Vector3(0.4, h, 0.4))
	# side windows, seen from both sides
	var m := int(d / win_gap)
	for i in m:
		var z := (i - (m - 1) * 0.5) * win_gap
		for s in [-1.0, 1.0]:
			var ww := win_gap * 0.56
			k.window(Vector3(s * hw, 1.7, z), ww, win_h, s * PI * 0.5, true)
			k.window(Vector3(s * (hw - t), 1.7, z), ww, win_h, -s * PI * 0.5, true, false)
			k.pool(Vector3(s * (hw + 2.6), 0.4, z), 7.0, Color(0.55, 0.3, 0.1))
	for s in [-1.0, 1.0]:
		k.icicles(Vector3(s * (ex - 0.1), ey + 0.1, -hd), Vector3(s * (ex - 0.1), ey + 0.1, hd), int(w) + int(s))
		k.fairy(Vector3(s * (ex + 0.05), ey, -hd), Vector3(s * (ex + 0.05), ey, hd), 0.2, 0.5, 0.1)
	k.fairy(Vector3(-ex, ey, hd + 0.95), Vector3(0, h + rise, hd + 0.95), 0.1, 0.5, 0.1)
	k.fairy(Vector3(0, h + rise, hd + 0.95), Vector3(ex, ey, hd + 0.95), 0.1, 0.5, 0.1)
	indoor.append({"inv": k.world.affine_inverse(), "hs": Vector2(hw - 0.2, hd - 0.2), "h": h})


func _omni(k: Kit, p: Vector3, r: float, e: float, col := Color(1.0, 0.76, 0.48)) -> void:
	var o := OmniLight3D.new()
	o.position = k.world * p
	o.omni_range = r
	o.light_energy = e
	o.light_color = col
	o.omni_attenuation = 0.8
	o.light_cull_mask = 1
	o.distance_fade_enabled = true
	o.distance_fade_begin = 55.0
	o.distance_fade_length = 15.0
	add_child(o)


func _hang_lamp(k: Kit, p: Vector3, drop: float) -> void:
	k.rod("plain", p, p - Vector3(0, drop, 0), 0.04, Color(0.15, 0.13, 0.15))
	k.cyl("gold", p - Vector3(0, drop + 0.35, 0), 0.75, 0.16, 0.45, Kit.GOLD, 12)
	k.ball("glow", p - Vector3(0, drop + 0.4, 0), Vector3(0.3, 0.26, 0.3), Color(1.0, 0.85, 0.52), 8, 5)
	k.halo(p - Vector3(0, drop + 0.45, 0), 3.4, Color(0.5, 0.33, 0.14))


func _picture(k: Kit, art: String, p: Vector3, w: float, rot: float) -> void:
	var h := w * 0.555
	var b := Basis(Vector3.UP, rot)
	k.box("gold", p + b * Vector3(0, -0.16, 0.04), Vector3(w + 0.32, h + 0.32, 0.1), Kit.GOLD, rot, 0.1)
	k.panel("art:" + art, p + b * Vector3(0, 0, 0.11), w, h, rot)


func _tower(k: Kit, p: Vector3, r: float, h: float, onion := true) -> void:
	k.cyl("stone", p + Vector3(0, -1, 0), r * 1.22, r * 1.12, 2.4, Kit.WHITE, 16)
	k.cyl("stripe", p, r, r, h, Kit.WHITE, 18)
	k.cyl("gold", p + Vector3(0, h * 0.62, 0), r * 1.09, r * 1.09, 0.35, Kit.GOLD, 18)
	k.cyl("gold", p + Vector3(0, h - 0.1, 0), r * 1.24, r * 1.34, 0.5, Kit.GOLD, 18)
	for i in 6:
		var a := TAU * i / 6.0
		k.window(p + Vector3(sin(a) * r * 0.985, h * 0.68, cos(a) * r * 0.985), r * 0.55, h * 0.17, a, true, false)
	var y := h + 0.4
	if onion:
		k.ball("gloss", p + Vector3(0, y + r * 0.75, 0), Vector3(r * 1.28, r * 1.05, r * 1.28), Kit.RED, 18, 8)
		k.cyl("gloss", p + Vector3(0, y + r * 1.62, 0), r * 0.66, 0.06, r * 1.15, Kit.RED, 14, false)
		k.ball("snow", p + Vector3(0, y + r * 0.92, 0), Vector3(r * 1.27, r * 0.98, r * 1.27), Kit.SNOW, 18, 5, 0.66, 1.0)
		_star(k, p + Vector3(0, y + r * 3.1, 0), r * 0.5)
	else:
		k.cyl("gloss", p + Vector3(0, y, 0), r * 1.45, 0.05, r * 2.6, Kit.GREEN * 1.25, 16, false)
		k.cyl("snow", p + Vector3(0, y + r * 0.95, 0), r * 0.98, 0.04, r * 1.72, Kit.SNOW, 16, false)
		_star(k, p + Vector3(0, y + r * 2.9, 0), r * 0.45)
	k.solid_cyl(p, r, h)


func _workshop() -> void:
	var k := Kit.new(Transform3D(Basis.IDENTITY, Vector3(0, 0, -50)))
	var w := 44.0
	var d := 30.0
	var h := 12.5
	_hall(k, w, d, h, 7.0, 9.0, 7.6, "cream", Color(1, 0.96, 0.9), "floor", 5.6, 6.2)
	var f := d * 0.5
	# facade: great arched window, clock, columns, swags
	for s in [-1.0, 1.0]:
		k.window(Vector3(s * 9.4, 1.8, f), 4.4, 7.4, 0.0, true)
		k.window(Vector3(s * 16.0, 1.8, f), 4.4, 7.4, 0.0, true)
		k.window(Vector3(s * 9.4, 1.8, f - 0.62), 4.4, 7.4, PI, true, false)
		k.window(Vector3(s * 16.0, 1.8, f - 0.62), 4.4, 7.4, PI, true, false)
		k.candy_pole(Vector3(s * 5.9, 0, f + 0.9), 0.55, 8.6)
		k.candy_pole(Vector3(s * 12.7, 0, f + 0.5), 0.36, 10.4)
		k.solid_cyl(Vector3(s * 5.9, 0, f + 0.9), 0.6, 8)
		k.pool(Vector3(s * 11.0, 0.2, f + 4.0), 13.0, Color(0.6, 0.34, 0.12))
		k.garland(Vector3(s * 5.9, 8.2, f + 0.9), Vector3(s * 12.7, 10.2, f + 0.6), 1.3, 0.22)
		k.garland(Vector3(s * 12.7, 10.2, f + 0.6), Vector3(s * 20.0, 10.2, f + 1.2), 1.3, 0.22)
		_tower(k, Vector3(s * 24.6, 0, f - 1.0), 2.5, 17.0)
		_tower(k, Vector3(s * 24.3, 0, -f + 1.0), 2.2, 13.0, false)
		k.box("gold", Vector3(s * 13.2, h - 0.5, f + 0.15), Vector3(17.8, 0.42, 0.35), Kit.GOLD)
	k.pool(Vector3(0, 0.15, f + 5.0), 18.0, Color(0.75, 0.45, 0.17))
	# porch arch
	k.extrude("gloss", _arch_pts(5.6, 6.8, 7.8, 1.4), Vector3(0, 0, f + 1.0), 1.7, Kit.RED)
	k.extrude("snow", _arch_pts(6.7, 6.8, 7.95, 0.55), Vector3(0, 0, f + 1.0), 2.1, Kit.SNOW)
	for i in 15:
		var a := PI * i / 14.0
		k.bulb(Vector3(cos(a) * 5.6, 6.8 + sin(a) * 4.95, f + 1.95), Color(1.0, 0.8, 0.35), 0.16)
	k.wreath(Vector3(0, 13.9, f + 0.35), 1.25)
	# clock with gear
	k.cyl("gold", Vector3(0, 13.9, f + 0.05), 1.9, 1.9, 0.3, Kit.GOLD, 24, true, Basis(Vector3.RIGHT, PI * 0.5))
	k.cyl("snow", Vector3(0, 13.9, f + 0.1), 0.86, 0.86, 0.32, Color(1, 0.97, 0.88), 20, true, Basis(Vector3.RIGHT, PI * 0.5))
	k.box("plain", Vector3(0, 13.9, f + 0.45), Vector3(0.09, 0.62, 0.04), Color(0.15, 0.1, 0.1))
	k.box("plain", Vector3(0.2, 13.86, f + 0.45), Vector3(0.45, 0.09, 0.04), Color(0.15, 0.1, 0.1))
	# the glass dome on the ridge
	k.cyl("cream", Vector3(0, h + 3.4, 0), 8.4, 8.4, 4.6, Color.WHITE, 28)
	for i in 14:
		var a := TAU * i / 14.0
		k.window(Vector3(sin(a) * 8.36, h + 5.0, cos(a) * 8.36), 2.3, 2.4, a, true, false)
	k.cyl("gold", Vector3(0, h + 7.9, 0), 8.8, 9.0, 0.6, Kit.GOLD, 28)
	k.ball("gloss", Vector3(0, h + 8.4, 0), Vector3(8.5, 7.2, 8.5), Color(0.16, 0.42, 0.52), 28, 8, 0.5, 1.0)
	k.ball("snow", Vector3(0, h + 8.7, 0), Vector3(8.45, 7.15, 8.45), Kit.SNOW, 28, 6, 0.70, 1.0)
	for i in 14:
		var a := TAU * i / 14.0
		var last := Vector3(sin(a) * 8.6, h + 8.4, cos(a) * 8.6)
		for j in range(1, 6):
			var e := j * 0.21
			var q := Vector3(sin(a) * 8.6 * cos(e), h + 8.4 + sin(e) * 7.3, cos(a) * 8.6 * cos(e))
			k.rod("gold", last, q, 0.12, Kit.GOLD, 5)
			last = q
	k.cyl("stripe", Vector3(0, h + 15.6, 0), 0.5, 0.4, 3.0)
	_star(k, Vector3(0, h + 20.0, 0), 1.7)
	k.solid_cyl(Vector3(0, h + 3, 0), 8.4, 9.0)
	# ---- inside ----
	for i in 3:
		for s in [-1.0, 1.0]:
			_hang_lamp(k, Vector3(s * 9.0, h - 0.3, -9.0 + i * 9.0), 3.6)
	_omni(k, Vector3(-10, 6.5, 0), 21, 1.5)
	_omni(k, Vector3(10, 6.5, 0), 21, 1.5)
	_yard_tree(k, Vector3(0, 0.08, -10.5), 9.0)
	k.solid_cyl(Vector3(0, 0, -10.5), 1.6, 8)
	k.gift_pile(Vector3(0, 0.08, -8.2), 14, 3.6, 5)
	k.cyl("gloss", Vector3(0, 0.09, -2), 5.4, 5.4, 0.03, Color(0.62, 0.12, 0.16), 28)
	k.cyl("gloss", Vector3(0, 0.1, -2), 4.7, 4.7, 0.035, Color(0.16, 0.36, 0.27), 28)
	for s in [-1.0, 1.0]:
		for j in 3:
			var p := Vector3(s * 9.5, 0.08, -8.0 + j * 6.5)
			_bench(k, p, j + int(s) * 3)
			for q in [-1.0, 1.0]:
				var a := Vector2(p.x + q * 1.1, p.z + 1.25)
				spot("work", Vector2(a.x, a.y - 50), Vector2(a.x + q, a.y - 50), "ws_l" if s < 0 else "ws_r", "work")
		_belt(k, Vector3(s * 15.8, 0.08, -12.5), Vector3(s * 15.8, 0.08, 11.5), ["item_train", "item_teddy", "item_horse", "item_plane", "item_gift_red", "item_gift_green"])
		_shelves(k, Vector3(s * 5.0, 0.08, -14.0), 0.0)
		_shelves(k, Vector3(s * 11.5, 0.08, -14.0), 0.0)
		_gear(k, Vector3(s * 14.0, 9.6, -14.2), 1.7, s * 0.4)
		_gear(k, Vector3(s * 11.3, 8.6, -14.2), 1.1, -s * 0.62)
	_picture(k, "factory", Vector3(-7.6, 5.8, -14.35), 5.2, 0.0)
	_picture(k, "run", Vector3(7.6, 5.8, -14.35), 5.2, 0.0)
	spot("carry_from", Vector2(-3, -47), Vector2(0, -52), "ws_in", "gift")
	spot("carry_from", Vector2(3, -47), Vector2(0, -52), "ws_in", "gift")
	spot("look", Vector2(-3.4, -55.0), Vector2(0, -60), "ws_back", "clipboard")
	spot("look", Vector2(3.4, -55.0), Vector2(0, -60), "ws_back", "cheer")
	spot("santa", Vector2(1.5, -50), Vector2(-3, -50), "ws_in", "scroll")
	k.commit(self)
	for s in [-1.0, 1.0]:
		var g := Kit.new(place(s * 9.0, -28.0))
		_yard_tree(g, Vector3.ZERO, 4.6)
		g.solid_cyl(Vector3.ZERO, 0.6, 4)
		g.commit(self)


static func _arch_pts(r: float, spring: float, _top: float, t: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 17:
		var a := PI * i / 16.0
		pts.append(Vector2(cos(a) * r, spring + sin(a) * r * 0.88))
	for i in range(16, -1, -1):
		var a := PI * i / 16.0
		pts.append(Vector2(cos(a) * (r - t), spring + sin(a) * (r * 0.88 - t)))
	return pts


func _bench(k: Kit, p: Vector3, i: int) -> void:
	k.box("timber", p + Vector3(0, 0.78, 0), Vector3(4.2, 0.16, 1.5), Color(1.5, 1.35, 1.2))
	for x in [-1.9, 1.9]:
		for z in [-0.6, 0.6]:
			k.box("timber", p + Vector3(x, 0, z), Vector3(0.18, 0.8, 0.18))
	k.box("timber", p + Vector3(0, 0.3, 0), Vector3(3.8, 0.08, 1.2))
	k.solid(p + Vector3(0, 0.45, 0), Vector3(4.2, 0.95, 1.5))
	k.gift(p + Vector3(-1.4, 0.94, -0.2), Vector3(0.45, 0.4, 0.45), Kit.BULBS[absi(i) % 5] * 0.75, Kit.GOLD, 0.4)
	k.cyl("gloss", p + Vector3(0.1, 0.94, -0.3), 0.16, 0.13, 0.34, Color(0.75, 0.16, 0.2), 10)
	for q in 3:
		k.rod("plain", p + Vector3(0.1 + q * 0.05, 1.2, -0.3), p + Vector3(0.0 + q * 0.12, 1.6, -0.34 + q * 0.05), 0.02, Kit.BULBS[q])
	k.ball("gloss", p + Vector3(1.3, 1.14, -0.25), Vector3.ONE * 0.2, Kit.BULBS[(absi(i) + 2) % 5], 10, 6)
	k.box("plain", p + Vector3(0.9, 0.94, 0.25), Vector3(0.7, 0.02, 0.5), Color(0.55, 0.72, 0.95), 0.2)


func _shelves(k: Kit, p: Vector3, rot: float) -> void:
	var keep := k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, rot), p)
	for s in [-1.0, 1.0]:
		k.box("timber", Vector3(s * 2.0, 0, 0), Vector3(0.16, 3.6, 0.7))
	k.box("timber", Vector3(0, 0, -0.3), Vector3(4.0, 3.6, 0.08), Color(0.8, 0.75, 0.75))
	var r := RandomNumberGenerator.new()
	r.seed = int(p.x * 10 + p.z)
	for j in 4:
		k.box("timber", Vector3(0, 0.1 + j * 0.95, 0), Vector3(4.0, 0.1, 0.7), Color(1.3, 1.2, 1.1))
		for i in 5:
			var q := Vector3(-1.55 + i * 0.77, 0.2 + j * 0.95, 0.05)
			var c: Color = Kit.BULBS[r.randi() % 5] * 0.85
			match r.randi() % 4:
				0: k.ball("gloss", q + Vector3(0, 0.22, 0), Vector3.ONE * 0.22, c, 9, 6)
				1: k.gift(q, Vector3(0.45, 0.4, 0.4), c)
				2:
					k.cyl("gloss", q, 0.22, 0.22, 0.32, c, 10)
					k.cyl("gold", q + Vector3(0, 0.28, 0), 0.24, 0.24, 0.05, Kit.GOLD, 10)
				3:
					k.ball("plain", q + Vector3(0, 0.17, 0), Vector3(0.17, 0.18, 0.14), Color(0.55, 0.33, 0.18), 8, 5)
					k.ball("plain", q + Vector3(0, 0.42, 0), Vector3.ONE * 0.13, Color(0.6, 0.37, 0.2), 8, 5)
					for e in [-1.0, 1.0]:
						k.ball("plain", q + Vector3(e * 0.1, 0.53, 0), Vector3.ONE * 0.05, Color(0.5, 0.3, 0.16), 6, 4)
	k.solid(Vector3(0, 1.8, 0), Vector3(4.2, 3.6, 0.8))
	k.xf = keep


func _belt(k: Kit, a: Vector3, b: Vector3, items: Array) -> void:
	var d := b - a
	var l := d.length()
	var mid := (a + b) * 0.5
	var rot := atan2(d.x, d.z)
	var bs := Basis(Vector3.UP, rot)
	k.box("plain", mid + Vector3(0, 0.82, 0), Vector3(1.3, 0.12, l), Color(0.2, 0.2, 0.27), rot)
	for s in [-1.0, 1.0]:
		k.box("gloss", mid + bs * Vector3(s * 0.75, 0.0, 0) + Vector3(0, 0.62, 0), Vector3(0.16, 0.42, l), Kit.RED, rot)
	var n := int(l / 2.0)
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		for s in [-1.0, 1.0]:
			k.box("plain", p + bs * Vector3(s * 0.6, 0, 0), Vector3(0.14, 0.7, 0.14), Color(0.3, 0.33, 0.45), rot)
			k.bulb(p + bs * Vector3(s * 0.86, 0.84, 0), Color(1.0, 0.72, 0.3), 0.07)
		k.cyl("gold", p + bs * Vector3(-0.68, 0.72, 0), 0.13, 0.13, 1.36, Kit.GOLD, 8, true, bs * Basis(Vector3.BACK, -PI * 0.5))
	k.solid(mid + Vector3(0, 0.5, 0), Vector3(1.5, 1.0, l), rot)
	belts.append({"a": k.world * (a + Vector3(0, 0.95, 0)), "b": k.world * (b + Vector3(0, 0.95, 0)), "items": items})


func _gear(k: Kit, p: Vector3, r: float, speed: float) -> void:
	var g := Kit.new(k.world * Transform3D(Basis.IDENTITY, p))
	var pts := PackedVector2Array()
	var teeth := int(r * 9.0)
	for i in teeth * 4:
		var a := TAU * i / (teeth * 4.0)
		var q := r * (1.0 if i % 4 < 2 else 0.82)
		pts.append(Vector2(cos(a), sin(a)) * q)
	g.extrude("gold", pts, Vector3.ZERO, 0.3, Color(0.86, 0.60, 0.24))
	g.cyl("gloss", Vector3(0, 0, 0.1), r * 0.55, r * 0.55, 0.12, Color(0.55, 0.32, 0.14), 18, true, Basis(Vector3.RIGHT, PI * 0.5))
	g.cyl("gold", Vector3(0, 0, 0.1), r * 0.2, r * 0.2, 0.3, Kit.GOLD, 12, true, Basis(Vector3.RIGHT, PI * 0.5))
	for i in 5:
		var a := TAU * i / 5.0
		g.ball("gold", Vector3(cos(a), sin(a), 0) * r * 0.38 + Vector3(0, 0, 0.2), Vector3.ONE * r * 0.07, Kit.GOLD, 6, 4)
	gears.append([g.commit(self, false), speed])


func _factory() -> void:
	var at := place(112, -62, -PI * 0.5)
	var k := Kit.new(at)
	var w := 38.0
	var d := 26.0
	var h := 11.0
	_hall(k, w, d, h, 4.4, 9.0, 7.0, "metal", Color.WHITE, "steel", 6.2, 5.0)
	var f := d * 0.5
	for s in [-1.0, 1.0]:
		k.window(Vector3(s * 9.0, 2.4, f), 4.0, 5.6, 0.0, true)
		k.window(Vector3(s * 14.8, 2.4, f), 4.0, 5.6, 0.0, true)
		k.window(Vector3(s * 9.0, 2.4, f - 0.62), 4.0, 5.6, PI, true, false)
		_gear(k, Vector3(s * 5.6, 9.4, f + 0.5), 2.0, s * 0.5)
		_gear(k, Vector3(s * 8.9, 10.4, f + 0.45), 1.3, -s * 0.77)
		for j in 2:
			var c := Vector3(s * 14.0, h - 1.0, -6.0 + j * 8.0)
			k.cyl("stripe", c, 1.1, 0.95, 11.0, Color.WHITE, 14)
			k.cyl("gold", c + Vector3(0, 10.7, 0), 1.2, 1.35, 0.5, Kit.GOLD, 14)
			k.smoke(c + Vector3(0, 11.3, 0), 2.6)
		k.rod("gold", Vector3(s * 19.6, 0.4, f - 3), Vector3(s * 19.6, 8.5, f - 3), 0.3, Color(0.8, 0.5, 0.25), 10)
		k.rod("gold", Vector3(s * 19.6, 8.5, f - 3), Vector3(s * 19.6, 8.5, -f + 3), 0.3, Color(0.8, 0.5, 0.25), 10)
	k.box("gloss", Vector3(0, 12.0, f + 0.3), Vector3(11.5, 2.2, 0.4), Color(0.12, 0.16, 0.3))
	for i in 28:
		var a := float(i) / 27.0
		k.bulb(Vector3(lerpf(-5.6, 5.6, a), 14.1, f + 0.55), Color(1, 0.8, 0.3), 0.11)
		k.bulb(Vector3(lerpf(-5.6, 5.6, a), 12.1, f + 0.55), Color(1, 0.8, 0.3), 0.11)
	_text(k, "ROBOT FACTORY", Vector3(0, 13.1, f + 0.56), 0.0, 190, Color(1.0, 0.85, 0.5))
	k.pool(Vector3(0, 0.2, f + 5.0), 16.0, Color(0.7, 0.3, 0.14))
	# inside
	for i in 2:
		for s in [-1.0, 1.0]:
			_hang_lamp(k, Vector3(s * 8.5, h - 0.3, -5.0 + i * 10.0), 2.8)
	_omni(k, Vector3(-9, 6, 0), 20, 1.4, Color(1.0, 0.68, 0.5))
	_omni(k, Vector3(9, 6, 0), 20, 1.4, Color(1.0, 0.68, 0.5))
	_belt(k, Vector3(-9, 0.08, -10.5), Vector3(-9, 0.08, 9.0), ["item_gear", "item_gift_blue", "item_gear", "item_sack"])
	_belt(k, Vector3(9, 0.08, 9.0), Vector3(9, 0.08, -10.5), ["item_gift_red", "item_gear", "item_plane", "item_gear"])
	# the jammed toy machine
	k.box("steel", Vector3(0, 0.08, -9.5), Vector3(8.0, 4.6, 4.2))
	k.box("metal", Vector3(0, 4.6, -9.5), Vector3(6.6, 1.4, 3.4))
	k.solid(Vector3(0, 3.0, -9.5), Vector3(8.0, 6.0, 4.2))
	k.cyl("gloss", Vector3(-2.2, 6.0, -9.5), 0.5, 1.5, 1.6, Kit.RED, 14)
	k.cyl("gloss", Vector3(2.2, 6.0, -9.5), 0.6, 0.6, 2.0, Color(0.25, 0.6, 0.55), 12)
	k.ball("glow", Vector3(2.2, 8.2, -9.5), Vector3.ONE * 0.42, Color(1.0, 0.25, 0.2), 10, 6)
	k.cyl("glow", Vector3(-2.4, 2.8, -7.45), 0.62, 0.62, 0.1, Color(1.0, 0.75, 0.3), 16, true, Basis(Vector3.RIGHT, PI * 0.5))
	k.cyl("glow", Vector3(2.4, 2.8, -7.45), 0.62, 0.62, 0.1, Color(1.0, 0.75, 0.3), 16, true, Basis(Vector3.RIGHT, PI * 0.5))
	k.box("plain", Vector3(0, 0.6, -7.4), Vector3(2.6, 1.3, 0.1), Color(0.07, 0.07, 0.1))
	_gear(k, Vector3(0, 3.6, -7.25), 0.95, 1.1)
	_picture(k, "jeans", Vector3(-12.8, 4.6, -12.35), 5.0, 0.0)
	_picture(k, "ham", Vector3(12.8, 4.6, -12.35), 5.0, 0.0)
	for s in [-1.0, 1.0]:
		k.gift_pile(Vector3(s * 15.0, 0.08, 7.0), 8, 1.8, 40 + int(s))
	k.commit(self)
	for s in [-1.0, 1.0]:
		for j in 3:
			var p := at * Vector3(s * 7.3, 0, -7.0 + j * 5.5)
			var l := at * Vector3(s * 9.0, 0, -7.0 + j * 5.5)
			spot("robot", Vector2(p.x, p.z), Vector2(l.x, l.z), "fac_in", "work")


func _text(k: Kit, s: String, p: Vector3, rot: float, size: int, col: Color, px := 0.008) -> void:
	var l := Label3D.new()
	l.text = s
	l.font_size = size
	l.pixel_size = px
	l.modulate = col
	l.outline_size = 0
	l.outline_modulate = Color(0, 0, 0, 0)
	l.shaded = false
	l.double_sided = false
	l.transform = k.world * Transform3D(Basis(Vector3.UP, rot), p)
	l.visibility_range_end = 120.0
	add_child(l)


func _tavern() -> void:
	var at := place(58, 12, -PI * 0.5)
	var k := Kit.new(at)
	var w := 21.0
	var d := 16.0
	var h := 6.4
	_hall(k, w, d, h, 5.0, 4.2, 4.0, "planks", Color(0.98, 0.78, 0.5), "floor", 5.0, 3.0)
	var f := d * 0.5
	for s in [-1.0, 1.0]:
		k.window(Vector3(s * 6.2, 1.5, f), 3.2, 3.3, 0.0, true)
		k.window(Vector3(s * 6.2, 1.5, f - 0.62), 3.2, 3.3, PI, true, false)
		k.pool(Vector3(s * 6.0, 0.2, f + 3.0), 9.0, Color(0.65, 0.36, 0.13))
		k.candy_pole(Vector3(s * 2.9, 0, f + 1.6), 0.24, 4.2)
	k.box("timber", Vector3(0, 4.3, f + 1.0), Vector3(6.8, 0.25, 2.2))
	k.box("snow", Vector3(0, 4.55, f + 1.0), Vector3(7.0, 0.35, 2.4), Kit.SNOW)
	k.fairy(Vector3(-3.4, 4.25, f + 2.15), Vector3(3.4, 4.25, f + 2.15), 0.0, 0.34)
	k.window(Vector3(0, h + 0.6, f), 2.4, 2.6, 0.0, true)
	# hanging mug sign
	k.box("timber", Vector3(0, 5.1, f + 2.2), Vector3(4.4, 1.15, 0.18), Color(1.2, 1.0, 0.9))
	_text(k, "THE ELF TAVERN", Vector3(0, 5.68, f + 2.31), 0.0, 96, Color(1.0, 0.86, 0.55), 0.0048)
	# chimney + fireplace
	k.box("stone", Vector3(-6.0, -0.5, -f - 0.4), Vector3(3.6, h + 6.5, 1.6))
	k.box("snow", Vector3(-6.0, h + 6.0, -f - 0.4), Vector3(3.9, 0.35, 1.9), Kit.SNOW)
	k.smoke(Vector3(-6.0, h + 6.6, -f - 0.4), 1.5)
	_fireplace(k, Vector3(-6.0, 0.08, -f + 0.6), 0.0)
	# bar
	k.box("timber", Vector3(4.6, 0.08, -4.6), Vector3(8.0, 1.05, 0.9), Color(1.1, 0.95, 0.85))
	k.box("gold", Vector3(4.6, 1.13, -4.6), Vector3(8.3, 0.1, 1.15), Color(0.8, 0.5, 0.26))
	k.solid(Vector3(4.6, 0.6, -4.6), Vector3(8.2, 1.2, 1.1))
	for i in 6:
		_mug(k, Vector3(1.4 + i * 1.25, 1.23, -4.5))
	_shelves(k, Vector3(2.7, 0.08, -f + 0.95), 0.0)
	_shelves(k, Vector3(7.0, 0.08, -f + 0.95), 0.0)
	_picture(k, "cocoa", Vector3(-0.8, 3.4, -f + 0.65), 2.8, 0.0)
	_picture(k, "teddy", Vector3(-w * 0.5 + 0.65, 3.0, 5.2), 2.6, PI * 0.5)
	for i in 3:
		_hang_lamp(k, Vector3(-6.0 + i * 6.0, h - 0.3, 1.0), 1.2)
	_omni(k, Vector3(-4, 4.0, 1), 13, 1.5, Color(1.0, 0.68, 0.38))
	_omni(k, Vector3(5, 4.0, 1), 13, 1.3, Color(1.0, 0.68, 0.38))
	k.garland(Vector3(-10, 5.2, -7.2), Vector3(0, 5.2, -7.2), 0.7, 0.16)
	k.garland(Vector3(0, 5.2, -7.2), Vector3(10, 5.2, -7.2), 0.7, 0.16)
	for t in [Vector3(-7.0, 0.08, 2.6), Vector3(-3.4, 0.08, -1.6), Vector3(3.4, 0.08, 0.4), Vector3(7.4, 0.08, 3.6), Vector3(7.6, 0.08, -1.4)]:
		k.cyl("timber", t + Vector3(0, 0.8, 0), 1.0, 1.0, 0.12, Color(1.5, 1.3, 1.15), 16)
		k.cyl("timber", t, 0.16, 0.12, 0.8)
		k.solid_cyl(t, 0.95, 0.95)
		_mug(k, t + Vector3(0.35, 0.92, 0.2))
		_mug(k, t + Vector3(-0.4, 0.92, 0.1))
		k.cyl("glow", t + Vector3(0, 0.92, -0.35), 0.06, 0.06, 0.22, Color(1.0, 0.85, 0.5), 6)
		for q in [-1.0, 1.0]:
			var a: Vector3 = at * (t + Vector3(q * 1.5, 0, 0.35))
			var b: Vector3 = at * t
			k.cyl("timber", t + Vector3(q * 1.5, 0, -0.1), 0.3, 0.33, 0.42, Color(0.9, 0.8, 0.8), 9)
			spot("tavern", Vector2(a.x, a.z), Vector2(b.x, b.z), "tav_in", ["idle", "cheer", "idle", "gift"][_rng.randi() % 4])
	var bar := at * Vector3(4.6, 0, -5.6)
	spot("work", Vector2(bar.x, bar.z), Vector2(bar.x - 2, bar.z), "tav_in", "clipboard")
	k.commit(self)
	music_spots.append([at * Vector3(0, 3, 0), "santa-calls"])


func _mug(k: Kit, p: Vector3) -> void:
	k.cyl("gloss", p, 0.11, 0.12, 0.22, Color(0.95, 0.9, 0.82), 10)
	k.cyl("gloss", p + Vector3(0, 0.07, 0), 0.118, 0.122, 0.06, Kit.RED, 10, false)
	k.ball("snow", p + Vector3(0, 0.22, 0), Vector3(0.11, 0.08, 0.11), Kit.SNOW, 8, 4)


func _fireplace(k: Kit, p: Vector3, rot: float) -> void:
	var keep := k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, rot), p)
	for s in [-1.0, 1.0]:
		k.box("stone", Vector3(s * 1.35, 0, 0), Vector3(0.7, 2.0, 1.0))
	k.box("stone", Vector3(0, 1.75, 0), Vector3(3.4, 0.6, 1.0))
	k.box("timber", Vector3(0, 2.35, 0.1), Vector3(3.8, 0.2, 1.2), Color(1.2, 1.1, 1.0))
	k.box("plain", Vector3(0, 0, -0.35), Vector3(2.1, 1.8, 0.1), Color(0.09, 0.06, 0.07))
	for i in 3:
		k.cyl("timber", Vector3(-0.6, 0.15 + (i % 2) * 0.14, -0.1 + i * 0.16), 0.1, 0.1, 1.2, Color(0.8, 0.7, 0.7), 6, true, Basis(Vector3.BACK, -PI * 0.5))
	for i in 5:
		k.cyl("glow", Vector3(-0.45 + i * 0.22, 0.25, 0.05), 0.14, 0.01, 0.5 + 0.35 * (i % 2) + (0.3 if i == 2 else 0.0), [Color(1.0, 0.45, 0.1), Color(1.0, 0.75, 0.25)][i % 2], 6, false)
	k.halo(Vector3(0, 0.7, 0.5), 5.0, Color(0.9, 0.42, 0.12))
	for i in 4:
		var x := -1.2 + i * 0.8
		k.box("gloss", Vector3(x, 1.72, 0.62), Vector3(0.24, 0.55, 0.12), [Kit.RED, Kit.GREEN][i % 2])
		k.box("gloss", Vector3(x + 0.09, 1.62, 0.62), Vector3(0.38, 0.2, 0.12), [Kit.RED, Kit.GREEN][i % 2])
		k.box("snow", Vector3(x, 2.18, 0.62), Vector3(0.3, 0.16, 0.16), Kit.SNOW)
	k.solid(Vector3(0, 1.2, 0), Vector3(3.4, 2.4, 1.0))
	k.xf = keep


func _hangar() -> void:
	var at := place(-92, -82)
	var k := Kit.new(at)
	var w := 27.0
	var d := 30.0
	var h := 9.0
	_hall(k, w, d, h, 6.0, 15.0, 8.0, "planks", Color(0.40, 0.58, 0.80), "floor", 6.0, 4.6)
	var f := d * 0.5
	k.box("timber", Vector3(0, 10.2, f + 0.2), Vector3(11.5, 1.7, 0.3), Color(1.2, 1.0, 0.9))
	_text(k, "SLEIGH HANGAR", Vector3(0, 11.05, f + 0.4), 0.0, 170, Color(1.0, 0.88, 0.6))
	k.wreath(Vector3(0, 13.4, f + 0.3), 0.95)
	k.pool(Vector3(0, 0.2, f + 5), 17.0, Color(0.65, 0.4, 0.16))
	for i in 2:
		for s in [-1.0, 1.0]:
			_hang_lamp(k, Vector3(s * 7.0, h - 0.3, -7.0 + i * 13.0), 1.8)
	_omni(k, Vector3(0, 6, -4), 19, 1.4)
	_omni(k, Vector3(0, 6, 9), 17, 1.2)
	for i in 5:
		k.gift_pile(Vector3(-10.0 + (i % 2) * 20.0, 0.08, -11.0 + i * 4.6), 8, 1.7, 90 + i)
	_picture(k, "sleigh", Vector3(-4.4, 4.4, -f + 0.65), 6.0, 0.0)
	_picture(k, "medals", Vector3(4.4, 4.4, -f + 0.65), 6.0, 0.0)
	_shelves(k, Vector3(-8.5, 0.08, -f + 1.0), 0.0)
	_shelves(k, Vector3(8.5, 0.08, -f + 1.0), 0.0)
	k.commit(self)
	sleigh_at = land.at(-92, -78, 0.1)
	for p in [Vector2(-97.5, -80), Vector2(-86.5, -80), Vector2(-97.0, -75), Vector2(-87, -84)]:
		spot("carry_to", p, Vector2(-92, -79), "dock_in", "gift")
	spot("look", Vector2(-86, -66), Vector2(-92, -70), "dock_in", "clipboard")
	# candy cane runway
	for i in 8:
		for s in [-1.0, 1.0]:
			var z := -60.0 + i * 5.4
			var c := Kit.new(place(-92 + s * 6.0, z))
			c.candy_cane(Vector3.ZERO, 3.0, 0.16, 0.0 if s < 0 else PI)
			c.bulb(Vector3(0, 0.45, 0.25), Color(1.0, 0.8, 0.35), 0.16)
			c.halo(Vector3(0, 0.45, 0.25), 1.6, Color(0.8, 0.5, 0.2))
			c.commit(self)


func _cabin() -> void:
	var rot := 2.4
	var at := place(-64, 118, rot)
	var k := Kit.new(at)
	_hall(k, 13.0, 11.0, 4.6, 4.0, 2.8, 3.1, "logs", Color.WHITE, "floor", 4.6, 2.2)
	var f := 5.5
	for s in [-1.0, 1.0]:
		k.window(Vector3(s * 4.0, 1.3, f), 2.0, 2.0)
		k.window(Vector3(s * 4.0, 1.3, f - 0.62), 2.0, 2.0, PI, false, false)
		k.pool(Vector3(s * 4.0, 0.2, f + 2.4), 6.5, Color(0.6, 0.32, 0.12))
		for x in [2.0, 6.0]:
			k.box("timber", Vector3(s * x, 0, f + 2.4), Vector3(0.25, 3.6, 0.25))
	k.box("timber", Vector3(0, -0.4, f + 1.5), Vector3(13.0, 0.5, 2.6), Color(1.2, 1.1, 1.0))
	k.box("timber", Vector3(0, 3.6, f + 1.5), Vector3(13.4, 0.18, 3.0))
	k.box("snow", Vector3(0, 3.78, f + 1.5), Vector3(13.6, 0.4, 3.2), Kit.SNOW)
	k.fairy(Vector3(-6.6, 3.55, f + 3.0), Vector3(6.6, 3.55, f + 3.0), 0.0, 0.36)
	k.box("stone", Vector3(6.6, -0.5, 0), Vector3(1.4, 9.8, 2.6))
	k.smoke(Vector3(6.6, 9.6, 0), 1.3)
	_fireplace(k, Vector3(5.6, 0.08, 0), -PI * 0.5)
	k.cyl("gloss", Vector3(0.6, 0.09, 0.2), 2.5, 2.5, 0.03, Color(0.62, 0.12, 0.16), 24)
	k.cyl("gloss", Vector3(0.6, 0.1, 0.2), 1.9, 1.9, 0.035, Color(0.92, 0.84, 0.7), 24)
	k.cyl("gloss", Vector3(0.6, 0.11, 0.2), 1.3, 1.3, 0.04, Color(0.16, 0.36, 0.27), 24)
	k.box("gloss", Vector3(-3.8, 0.08, -0.4), Vector3(1.2, 0.55, 3.2), Color(0.18, 0.42, 0.33))
	k.box("gloss", Vector3(-4.5, 0.08, -0.4), Vector3(0.45, 1.4, 3.4), Color(0.16, 0.38, 0.30))
	k.solid(Vector3(-4.2, 0.5, -0.4), Vector3(1.6, 1.0, 3.4))
	_yard_tree(k, Vector3(-4.2, 0.08, -3.6), 3.7)
	k.gift_pile(Vector3(-2.6, 0.08, -3.7), 6, 0.9, 7)
	_picture(k, "phonecall", Vector3(0.6, 2.0, -4.85), 3.0, 0.0)
	for s in [-1.0, 1.0]:  # two dog beds
		k.cyl("gloss", Vector3(3.4, 0.08, s * 2.9), 0.85, 0.75, 0.22, [Color(0.3, 0.42, 0.72), Color(0.78, 0.4, 0.52)][int(s > 0)], 14)
	_omni(k, Vector3(0, 3.4, 0), 10, 1.5, Color(1.0, 0.7, 0.42))
	_text(k, "JOEDAD'S", Vector3(0, 3.95, f + 3.13), 0.0, 90, Color(0.35, 0.16, 0.08), 0.005)
	_log_stack(k, Vector3(-7.4, 0.1, 1.0))
	k.commit(self)
	var s1 := at * Vector3(1.2, 0, 1.6)
	spot("cozy", Vector2(s1.x, s1.z), Vector2(at.origin.x, at.origin.z), "cab_in", "idle")


func _plaza() -> void:
	# the great tree
	var k := Kit.new(place(TREE_AT.x, TREE_AT.y))
	land.paint_line(TREE_AT, TREE_AT, 9.0, 3, 0.8, 3.0)
	k.cyl("stone", Vector3(0, -0.5, 0), 5.0, 4.7, 1.1, Kit.WHITE, 24)
	k.cyl("snow", Vector3(0, 0.58, 0), 4.75, 4.5, 0.16, Kit.SNOW, 24)
	k.cyl("timber", Vector3(0, 0.5, 0), 0.8, 0.7, 3.0, Kit.WHITE, 12)
	var H := 19.0
	for t in 7:
		var y := 2.4 + t * 2.25
		var r := 6.2 - t * 0.83
		_boughs(k, Vector3(0, y, 0), r, 3.7, 17, t)
		var n := int(r * 6.5)
		for b in n:
			var a := TAU * b / n + t * 0.3
			k.bulb(Vector3(cos(a) * r * 0.97, y + 0.05 + 0.18 * sin(b * 1.9), sin(a) * r * 0.97), Kit.BULBS[(b + t) % 5], 0.13)
		for b in 7:
			var a := TAU * b / 7.0 + t * 0.7
			var c: Color = [Kit.RED, Kit.GOLD, Color(0.25, 0.45, 0.85)][(b + t) % 3]
			k.ball("gloss", Vector3(cos(a) * r * 0.8, y + 0.35, sin(a) * r * 0.8), Vector3.ONE * 0.36, c, 10, 6)
	_star(k, Vector3(0, H + 1.6, 0), 1.6)
	k.halo(Vector3(0, H + 1.6, 0), 12.0, Color(0.9, 0.65, 0.3))
	k.gift_pile(Vector3(0, 0.7, 0), 20, 4.0, 3)
	for i in 10:
		var a := TAU * i / 10.0
		k.pool(Vector3(cos(a) * 7.0, 0.14, sin(a) * 7.0), 7.0, [Color(0.35, 0.14, 0.1), Color(0.32, 0.22, 0.08), Color(0.08, 0.25, 0.14), Color(0.1, 0.16, 0.38)][i % 4])
	k.solid_cyl(Vector3.ZERO, 4.8, 0.65)
	k.solid_cyl(Vector3.ZERO, 1.8, 12.0)
	k.commit(self)
	for i in 10:
		var a := TAU * (i + 0.5) / 10.0
		var p := TREE_AT + Vector2(sin(a), cos(a)) * 8.6
		spot("tree", p, TREE_AT, "p%d" % (int(roundf(a / TAU * 8.0)) % 8), ["cheer", "idle", "cheer", "gift"][i % 4])
	# bandstand with music
	var c := Vector2(-15.5, 21.5)
	k = Kit.new(place(c.x, c.y))
	k.cyl("stone", Vector3(0, -0.6, 0), 3.8, 3.7, 1.0, Kit.WHITE, 8)
	k.cyl("floor", Vector3(0, 0.38, 0), 3.6, 3.6, 0.1, Kit.WHITE, 8)
	for i in 8:
		var a := TAU * i / 8.0
		var p := Vector3(sin(a) * 3.2, 0.45, cos(a) * 3.2)
		k.cyl("stripe", p, 0.13, 0.13, 3.0, Kit.WHITE, 8)
		var q := Vector3(sin(a + TAU / 8.0) * 3.2, 3.35, cos(a + TAU / 8.0) * 3.2)
		k.garland(p + Vector3(0, 2.9, 0), q, 0.4, 0.1)
	k.cyl("gloss", Vector3(0, 3.4, 0), 4.1, 0.2, 2.1, Kit.RED, 8, false)
	k.cyl("snow", Vector3(0, 3.62, 0), 4.05, 0.3, 2.15, Kit.SNOW, 8, false)
	k.cyl("timber", Vector3(0, 3.38, 0), 4.1, 4.1, 0.05, Kit.WHITE, 8)
	_star(k, Vector3(0, 6.3, 0), 0.5)
	k.pool(Vector3(0, 0.55, 0), 9.0)
	k.halo(Vector3(0, 3.0, 0), 4.0, Color(0.6, 0.38, 0.16))
	k.solid_cyl(Vector3(0, -0.5, 0), 3.7, 0.98)
	k.solid_cyl(Vector3(0, 3.4, 0), 3.9, 0.3)
	k.commit(self)
	music_spots.append([land.at(c.x, c.y, 2.0), "hey-hey"])
	for i in 6:
		var a := TAU * i / 6.0 + 0.4
		var p := c + Vector2(sin(a), cos(a)) * 5.2
		if p.distance_to(TREE_AT) < 20.5:
			spot("dance", p, c, "p7", "cheer")
	# benches, notice board, gift stalls
	for i in 6:
		var a := TAU * (i + 0.25) / 6.0
		var p := TREE_AT + Vector2(sin(a), cos(a)) * 18.0
		if p.distance_to(c) < 6.0:
			continue
		k = Kit.new(place(p.x, p.y, a + PI))
		k.box("timber", Vector3(0, 0.42, 0), Vector3(2.2, 0.1, 0.6), Color(1.4, 1.2, 1.1))
		k.box("timber", Vector3(0, 0.6, -0.3), Vector3(2.2, 0.5, 0.1), Color(1.4, 1.2, 1.1))
		k.box("snow", Vector3(0, 1.08, -0.3), Vector3(2.2, 0.1, 0.16), Kit.SNOW)
		for s in [-0.9, 0.9]:
			k.box("plain", Vector3(s, 0, 0), Vector3(0.1, 0.45, 0.55), Color(0.16, 0.19, 0.3))
		k.solid(Vector3(0, 0.25, 0), Vector3(2.2, 0.55, 0.7))
		k.commit(self)
	_stall(Vector2(17.0, 21.0), 2.3 + PI, Kit.RED, "HOT COCOA", 0)
	_stall(Vector2(20.0, -5.5), 1.1 + PI, Kit.GREEN * 1.3, "GIFT WRAP", 1)
	_stall(Vector2(-19.0, -5.0), -1.1 + PI, Color(0.2, 0.38, 0.72), "SWEETS", 2)
	for i in 5:
		var q := TREE_AT + Vector2(sin(i * 1.2566 + 0.3), cos(i * 1.2566 + 0.3)) * 11.5
		var o := Vector2(cos(i * 2.1), sin(i * 2.1)) * 0.75
		spot("chat", q + o, q - o, "p%d" % (int(roundf((i * 1.2566 + 0.3) / TAU * 8.0)) % 8), ["idle", "clipboard", "idle", "cheer", "gift"][i])
		spot("chat", q - o, q + o, "p%d" % (int(roundf((i * 1.2566 + 0.3) / TAU * 8.0)) % 8), "idle")
	spot("santa", Vector2(5.5, -4.5), Vector2(0, 0), "p4", "wave")
	spot("santa", Vector2(-12.0, 14.0), Vector2(-6, 10), "p6", "cheer")


func _boughs(k: Kit, p: Vector3, r: float, h: float, n: int, seed_v: int) -> void:
	# a ragged skirt of branches with snow on top
	var top := p + Vector3(0, h, 0)
	for i in n:
		var a0 := TAU * i / n + seed_v
		var a1 := TAU * (i + 1) / n + seed_v
		var am := (a0 + a1) * 0.5
		var r1 := r * (0.88 + 0.12 * sin(i * 5.3 + seed_v))
		var tip := p + Vector3(cos(am) * r1 * 1.05, -0.35, sin(am) * r1 * 1.05)
		var l := p + Vector3(cos(a0) * r1 * 0.8, 0.35, sin(a0) * r1 * 0.8)
		var q := p + Vector3(cos(a1) * r1 * 0.8, 0.35, sin(a1) * r1 * 0.8)
		var o := Vector3(cos(am), 0.6, sin(am))
		var lo := Color(0.75, 0.8, 0.85)
		var hi := Color(1.15, 1.15, 1.0)
		k._push("needles", [l, tip, top], [o, o, o], [Vector2(0, 0), Vector2(1, 1), Vector2(0.5, 3)], [lo, hi, lo], o)
		k._push("needles", [tip, q, top], [o, o, o], [Vector2(1, 1), Vector2(2, 0), Vector2(0.5, 3)], [hi, lo, lo], o)
		k._push("needles", [l, tip, q], [-o, -o, -o], [Vector2(0, 0), Vector2(1, 1), Vector2(2, 0)], [lo, lo, lo], Vector3.DOWN)
		var s0 := tip.lerp(top, 0.16) + o * 0.09
		var s1 := l.lerp(top, 0.33) + o * 0.09
		var s2 := q.lerp(top, 0.33) + o * 0.09
		var s3 := top + o * 0.05
		if i % 3 != 0:
			k._push("snow", [s1, s0, s2, s3], [o, o, o, o], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], [Kit.SNOW, Kit.SNOW, Kit.SNOW, Kit.SNOW], o)


func _stall(p: Vector2, rot: float, col: Color, title: String, kind: int) -> void:
	var at := place(p.x, p.y, rot)
	var k := Kit.new(at)
	_keep.append([p, 3.0])
	k.box("timber", Vector3(0, 0, 0.5), Vector3(3.6, 1.05, 0.9), Color(1.2, 1.05, 1.0))
	k.box("timber", Vector3(0, 1.05, 0.5), Vector3(3.9, 0.1, 1.2), Color(1.6, 1.4, 1.2))
	for x in [-1.8, 1.8]:
		for z in [-1.0, 1.0]:
			k.cyl("stripe", Vector3(x, 0, z), 0.09, 0.09, 2.9, Kit.WHITE, 8)
	for i in 8:  # striped awning
		var x := -2.1 + i * 0.6
		k.quad("gloss", Vector3(x, 2.65, 1.75), Vector3(x + 0.6, 2.65, 1.75), Vector3(x + 0.6, 3.5, 0), Vector3(x, 3.5, 0), Vector3(0, 1, 0.5), col if i % 2 == 0 else Color(0.97, 0.94, 0.9))
		k.quad("gloss", Vector3(x, 2.65, 1.75), Vector3(x + 0.6, 2.65, 1.75), Vector3(x + 0.6, 3.5, 0), Vector3(x, 3.5, 0), Vector3(0, -1, -0.5), (col if i % 2 == 0 else Color(0.97, 0.94, 0.9)) * 0.7)
		k.quad("gloss", Vector3(x, 2.65, -1.5), Vector3(x + 0.6, 2.65, -1.5), Vector3(x + 0.6, 3.5, 0), Vector3(x, 3.5, 0), Vector3(0, 1, -0.5), col if i % 2 == 0 else Color(0.97, 0.94, 0.9))
	k.box("snow", Vector3(0, 3.42, 0), Vector3(4.9, 0.2, 0.8), Kit.SNOW)
	k.fairy(Vector3(-2.1, 2.62, 1.76), Vector3(2.7, 2.62, 1.76), 0.0, 0.3)
	k.box("timber", Vector3(0, 0.25, 0.98), Vector3(2.8, 0.55, 0.06), Color(0.7, 0.6, 0.6))
	_text(k, title, Vector3(0, 0.52, 1.03), 0.0, 72, Color(1.0, 0.9, 0.65), 0.0052)
	for i in 5:
		var q := Vector3(-1.4 + i * 0.7, 1.15, 0.5)
		match kind:
			0: _mug(k, q)
			1: k.gift(q, Vector3(0.45, 0.35, 0.4), Kit.BULBS[i] * 0.8, Kit.GOLD, i)
			2: k.candy_cane(q, 0.65, 0.05, i)
	k.halo(Vector3(0, 2.4, 0.3), 3.0, Color(0.7, 0.42, 0.16))
	k.pool(Vector3(0, 0.15, 1.6), 6.5)
	k.solid(Vector3(0, 0.55, 0.5), Vector3(3.7, 1.15, 1.1))
	k.commit(self)
	var v := at * Vector3(0, 0, -0.6)
	var o := at * Vector3(0.8, 0, 2.2)
	var near := "p1"
	for i in 8:
		if nodes["p%d" % i].distance_to(p) < nodes[near].distance_to(p):
			near = "p%d" % i
	spot("vendor", Vector2(v.x, v.z), Vector2(o.x, o.z), near, "idle")
	spot("chat", Vector2(o.x, o.z), Vector2(v.x, v.z), near, "idle")


func _meadow() -> void:
	# fence ring with a gate towards the village
	var gate := (nodes["mead"] as Vector2) - MEADOW
	var ga := atan2(gate.x, gate.y)
	var n := 40
	var k := Kit.new(Transform3D(Basis.IDENTITY, Vector3(MEADOW.x, land.h(MEADOW.x, MEADOW.y), MEADOW.y)))
	for i in n:
		var a0 := TAU * i / n + ga
		var a1 := TAU * (i + 1) / n + ga
		var p := Vector3(sin(a0) * 21.5, 0, cos(a0) * 21.5)
		var q := Vector3(sin(a1) * 21.5, 0, cos(a1) * 21.5)
		p.y = land.h(MEADOW.x + p.x, MEADOW.y + p.z) - k.world.origin.y
		q.y = land.h(MEADOW.x + q.x, MEADOW.y + q.z) - k.world.origin.y
		if i == 0:
			continue
		k.box("timber", p, Vector3(0.24, 1.25, 0.24), Color.WHITE, a0)
		k.box("snow", p + Vector3(0, 1.25, 0), Vector3(0.32, 0.12, 0.32), Kit.SNOW, a0)
		if i == 0 or i == n - 1:
			continue
		for y in [0.45, 0.92]:
			k.rod("timber", p + Vector3(0, y, 0), q + Vector3(0, y, 0), 0.07, Color(1.2, 1.1, 1.0), 5)
		k.solid((p + q) * 0.5 + Vector3(0, 0.5, 0), Vector3(p.distance_to(q), 1.1, 0.15), (a0 + a1) * 0.5)
	for s in [-1.0, 1.0]:
		var a: float = ga + s * TAU / n
		var g := Vector3(sin(a) * 21.5, 0, cos(a) * 21.5)
		k.candy_cane(g, 4.4, 0.2, ga + (PI if s > 0 else 0.0))
	# hay and troughs
	for h in [Vector3(-6, 0, -9), Vector3(8, 0, -6), Vector3(-9, 0, 7)]:
		k.ball("planks", h + Vector3(0, 0.1, 0), Vector3(1.6, 1.0, 1.4), Color(1.0, 0.86, 0.45), 10, 5, 0.5, 1.0)
		k.ball("snow", h + Vector3(0, 0.3, 0), Vector3(1.3, 0.9, 1.1), Kit.SNOW, 10, 3, 0.75, 1.0)
	k.commit(self)
	# open stable
	var st := MEADOW + Vector2(-13.5, -3.0)
	var at := place(st.x, st.y, PI * 0.5)
	k = Kit.new(at)
	land.paint_rect(st, Vector2(3.4, 7.0), 0.0, 3, 0.6, 2.0)
	k.box("planks", Vector3(0, 0, -2.6), Vector3(15.0, 3.6, 0.3), Color(0.85, 0.36, 0.32))
	for s in [-1.0, 1.0]:
		k.box("planks", Vector3(s * 7.4, 0, 0), Vector3(0.3, 3.6, 5.2), Color(0.85, 0.36, 0.32))
		k.solid(Vector3(s * 7.4, 1.8, 0), Vector3(0.3, 3.6, 5.2))
	k.solid(Vector3(0, 1.8, -2.6), Vector3(15, 3.6, 0.3))
	for i in 4:
		k.box("timber", Vector3(-4.5 + i * 3.0, 0, 2.5), Vector3(0.28, 3.6, 0.28))
		k.box("timber", Vector3(-4.5 + i * 3.0, 0, 0), Vector3(0.12, 1.3, 5.0), Color(1.2, 1.1, 1.0))
	for z in [[-3.4, 3.3], [3.4, 4.0]]:
		pass
	k.extrude("timber", PackedVector2Array([Vector2(-8.2, 3.6), Vector2(8.2, 3.6), Vector2(8.2, 3.8), Vector2(-8.2, 3.8)]), Vector3.ZERO, 7.0)
	k.box("snow", Vector3(0, 3.8, 0), Vector3(16.6, 0.5, 7.3), Kit.SNOW, 0.0, 0.1)
	k.solid(Vector3(0, 3.95, 0), Vector3(16.4, 0.6, 7.0))
	k.fairy(Vector3(-8.2, 3.55, 3.55), Vector3(8.2, 3.55, 3.55), 0.0, 0.4)
	k.pool(Vector3(0, 0.15, 1.5), 13.0)
	k.commit(self)


func _lake() -> void:
	# basin a hair under the ice sheet
	var y := land.h(LAKE.x, LAKE.y)
	var m := MeshInstance3D.new()
	var pts := PackedVector3Array([Vector3.ZERO])
	var nn := PackedVector3Array([Vector3.UP])
	var idx := PackedInt32Array()
	for i in 48:
		var a := TAU * i / 48.0
		var r := LAKE_R + sin(a * 3.0) * 2.2 + sin(a * 5.0 + 1.0) * 1.4
		pts.append(Vector3(cos(a) * r, 0, sin(a) * r))
		nn.append(Vector3.UP)
		idx.append_array([0, 1 + i, 1 + (i + 1) % 48])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pts
	arr[Mesh.ARRAY_NORMAL] = nn
	arr[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	am.surface_set_material(0, Mats.shader_mat("ice", {"noise_tex": Mats.tex("noise")}))
	m.mesh = am
	m.position = Vector3(LAKE.x, y + 0.05, LAKE.y)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	var k := Kit.new(Transform3D(Basis.IDENTITY, Vector3(LAKE.x, y, LAKE.y)))
	for i in 40:  # snow banks around the shore
		var a := TAU * i / 40.0
		var r := LAKE_R + sin(a * 3.0) * 2.2 + sin(a * 5.0 + 1.0) * 1.4 + 0.7
		if Vector2(LAKE.x + cos(a) * r, LAKE.y + sin(a) * r).distance_to(nodes["lk"]) < 7.0:
			continue
		k.ball("snow", Vector3(cos(a) * r, -0.1, sin(a) * r), Vector3(_rng.randf_range(1.7, 2.8), _rng.randf_range(0.35, 0.8), _rng.randf_range(1.1, 1.7)), Kit.SNOW, 9, 4, 0.5, 1.0)
	# little jetty and fishing hole
	for i in 6:
		k.box("floor", Vector3(-28.5 + i * 1.1, 0.25, -10.0), Vector3(1.0, 0.12, 2.2))
	for x in [-28.5, -25.5, -23.0]:
		for z in [-11.1, -8.9]:
			k.cyl("timber", Vector3(x, -0.3, z), 0.14, 0.14, 1.5)
			k.ball("snow", Vector3(x, 1.2, z), Vector3(0.18, 0.1, 0.18), Kit.SNOW, 7, 3)
	k.solid(Vector3(-25.8, 0.25, -10.0), Vector3(6.6, 0.25, 2.2))
	k.cyl("plain", Vector3(9, 0.055, 8), 0.8, 0.8, 0.02, Color(0.05, 0.16, 0.3), 16)
	k.ring("snow", Vector3(9, 0.08, 8), 0.95, 0.15, Kit.SNOW, Vector3.UP, 14)
	k.commit(self)
	spot("look", LAKE + Vector2(7.6, 8.2), LAKE + Vector2(9, 8), "lk", "idle")
	# igloo
	var ig := Vector2(78, 116)
	_keep.append([ig, 7.0])
	k = Kit.new(place(ig.x, ig.y, 1.9))
	k.ball("stone", Vector3.ZERO, Vector3(3.4, 3.0, 3.4), Color(1.45, 1.5, 1.6), 18, 7, 0.5, 1.0)
	k.extrude("stone", _arch_pts(1.6, 0.4, 0, 0.5), Vector3(0, 0, 3.4), 2.0, Color(1.45, 1.5, 1.6))
	k.panel("plain", Vector3(0, 0, 3.3), 2.2, 1.7, 0.0, Color(0.95, 0.6, 0.28))
	k.pool(Vector3(0, 0.15, 5.0), 6.0)
	k.halo(Vector3(0, 0.9, 4.2), 3.0, Color(0.6, 0.35, 0.14))
	k.solid(Vector3(0, 1.2, 0.6), Vector3(5.4, 2.6, 6.0))
	k.commit(self)


func _station() -> void:
	var at := place(62, 64.6, 0.0)
	var k := Kit.new(at)
	k.box("stone", Vector3(0, -0.8, 1.5), Vector3(22, 1.45, 4.4))
	k.solid(Vector3(0, 0.0, 1.5), Vector3(22, 1.3, 4.4))
	k.box("snow", Vector3(0, 0.64, 1.5), Vector3(22, 0.05, 4.4), Kit.SNOW)
	for x in [-9.0, -3.0, 3.0, 9.0]:
		k.cyl("stripe", Vector3(x, 0.6, 1.0), 0.16, 0.16, 3.4, Kit.WHITE, 10)
	k.box("timber", Vector3(0, 4.0, 1.0), Vector3(21, 0.25, 4.0))
	k.solid(Vector3(0, 4.3, 1.0), Vector3(21.4, 0.7, 4.4))
	k.box("snow", Vector3(0, 4.25, 1.0), Vector3(21.4, 0.45, 4.4), Kit.SNOW)
	k.fairy(Vector3(-10.5, 3.95, 3.05), Vector3(10.5, 3.95, 3.05), 0.0, 0.4)
	k.fairy(Vector3(-10.5, 3.95, -1.05), Vector3(10.5, 3.95, -1.05), 0.0, 0.4)
	k.box("gloss", Vector3(0, 2.7, 1.0), Vector3(7.2, 0.95, 0.16), Color(0.12, 0.3, 0.24))
	for s in [0.0, PI]:
		_text(k, "NORTH POLE", Vector3(0, 3.17, 1.0 + (0.1 if s == 0.0 else -0.1)), s, 110, Color(1.0, 0.9, 0.65), 0.0062)
	k.box("timber", Vector3(-5, 0.65, 0.6), Vector3(2.4, 0.5, 0.7), Color(1.3, 1.1, 1.0))
	k.box("timber", Vector3(6, 0.65, 0.6), Vector3(2.4, 0.5, 0.7), Color(1.3, 1.1, 1.0))
	k.gift_pile(Vector3(8.6, 0.68, 1.0), 5, 0.9, 61)
	for x in [-6.0, 0.0, 6.0]:
		k.halo(Vector3(x, 3.4, 1.0), 3.0, Color(0.7, 0.45, 0.18))
		k.pool(Vector3(x, 0.8, 1.5), 7.0)
	for i in 3:  # steps at the village side
		k.box("stone", Vector3(-2, -0.8, -1.0 - i * 0.45), Vector3(4, 1.25 - i * 0.36, 0.5))
	k.solid_points(PackedVector3Array([Vector3(-4, 0.65, -0.7), Vector3(0, 0.65, -0.7), Vector3(-4, -0.2, -2.6), Vector3(0, -0.2, -2.6), Vector3(-4, -0.5, -0.7), Vector3(0, -0.5, -0.7)]))
	k.commit(self)
	spot("look", Vector2(55, 60.5), Vector2(62, 72), "st", "clipboard")
	# water tower
	k = Kit.new(place(80, 73))
	_keep.append([Vector2(80, 73), 4.0])
	for a in 4:
		k.rod("timber", Vector3(cos(a * PI / 2 + 0.8) * 1.7, 0, sin(a * PI / 2 + 0.8) * 1.7), Vector3(cos(a * PI / 2 + 0.8) * 1.2, 4.4, sin(a * PI / 2 + 0.8) * 1.2), 0.15)
	k.cyl("planks", Vector3(0, 4.4, 0), 1.7, 1.7, 2.6, Color(0.85, 0.36, 0.32), 14)
	k.cyl("snow", Vector3(0, 7.0, 0), 2.0, 0.1, 1.2, Kit.SNOW, 14)
	k.solid_cyl(Vector3.ZERO, 1.6, 7)
	k.commit(self)


func _candy_forest() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 9
	var used: Array[Vector2] = []
	for i in 90:
		var a := r.randf() * TAU
		var p := CANDY + Vector2(cos(a), sin(a)) * sqrt(r.randf()) * 21.0
		var ok := _road_dist(p) > 1.4
		for u in used:
			if u.distance_to(p) < 2.7:
				ok = false
		if not ok:
			continue
		used.append(p)
		var k := Kit.new(place(p.x, p.y, r.randf() * TAU))
		match r.randi() % 5:
			0, 1:
				var h := r.randf_range(3.5, 7.5)
				k.candy_cane(Vector3.ZERO, h, h * 0.045)
				k.solid_cyl(Vector3.ZERO, 0.35, h)
			2:
				var h := r.randf_range(2.4, 4.6)
				k.cyl("snow", Vector3.ZERO, 0.1, 0.1, h, Kit.SNOW, 8)
				var c: Color = Kit.BULBS[r.randi() % 5]
				var rr := h * 0.27
				k.cyl("gloss", Vector3(0, h, -0.13), rr, rr, 0.26, c, 20, true, Basis(Vector3.RIGHT, PI * 0.5))
				for s in 26:  # swirl
					var t := s / 25.0
					var an := t * TAU * 2.2
					for z in [0.15, -0.15]:
						k.ball("snow", Vector3(cos(an) * rr * t * 0.92, h + sin(an) * rr * t * 0.92, z), Vector3(0.055, 0.055, 0.03) * (0.8 + h * 0.18), Kit.SNOW, 5, 3)
				k.solid_cyl(Vector3.ZERO, 0.3, h)
			3:
				for g in 3:
					var gp := Vector3(cos(g * 2.1) * 0.75, 0, sin(g * 2.1) * 0.75)
					k.ball("gloss", gp, Vector3(0.6, 0.8, 0.6) * r.randf_range(0.7, 1.2), Kit.BULBS[(g + i) % 5], 12, 5, 0.5, 1.0)
				k.solid_cyl(Vector3.ZERO, 1.0, 0.7)
			4:
				var h := r.randf_range(2.6, 4.2)
				_yard_tree(k, Vector3.ZERO, h)
				k.solid_cyl(Vector3.ZERO, 0.5, h)
		k.commit(self)
	var k2 := Kit.new(place(CANDY.x, CANDY.y - 6.0))
	k2.halo(Vector3(0, 1.5, 0), 9.0, Color(0.5, 0.2, 0.3))
	k2.pool(Vector3(0, 0.2, 0), 22.0, Color(0.4, 0.14, 0.24))
	k2.pool(Vector3(8, 0.2, 8), 16.0, Color(0.14, 0.32, 0.2))
	k2.pool(Vector3(-8, 0.2, 9), 16.0, Color(0.14, 0.2, 0.42))


func _grove() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 31
	var k := Kit.new(place(GROVE.x, GROVE.y))
	for i in 26:
		var a := r.randf() * TAU
		var d := r.randf_range(5.0, 15.5)
		var p := Vector2(cos(a), sin(a)) * d
		if (GROVE + p).distance_to(nodes["grove"]) < 5.0 or _road_dist(GROVE + p) < 1.5:
			continue
		var y := land.h(GROVE.x + p.x, GROVE.y + p.y) - k.world.origin.y
		for c in r.randi_range(2, 5):
			var h := r.randf_range(1.2, 6.0) * (0.6 + d / 16.0)
			var tilt := Basis(Vector3(r.randf_range(-1, 1), 0, r.randf_range(-1, 1)).normalized(), r.randf_range(0.0, 0.45))
			var w := h * r.randf_range(0.09, 0.15)
			var q := Vector3(p.x + r.randf_range(-0.7, 0.7), y - 0.3, p.y + r.randf_range(-0.7, 0.7))
			var col: Color = [Color(0.55, 0.85, 1.0), Color(0.72, 0.62, 1.0), Color(0.5, 1.0, 0.9)][r.randi() % 3]
			k.cyl("crystal", q, w * 0.75, w, h * 0.72, col, 6, false, tilt)
			k.cyl("crystal", q + tilt * Vector3(0, h * 0.72, 0), w, 0.01, h * 0.28, col * 1.1, 6, false, tilt)
		k.halo(Vector3(p.x, y + 1.5, p.y), 6.0, Color(0.10, 0.28, 0.42))
		k.pool(Vector3(p.x, y + 0.15, p.y), 7.0, Color(0.08, 0.26, 0.42))
		k.solid_cyl(Vector3(p.x, y, p.y), 0.8, 2.5)
	k.commit(self)


func _lookout() -> void:
	var p := Vector2(5, -150)
	var k := Kit.new(place(p.x, p.y))
	k.cyl("stone", Vector3(0, -0.8, 0), 2.6, 2.4, 1.2, Kit.WHITE, 18)
	k.cyl("snow", Vector3(0, 0.4, 0), 2.4, 2.2, 0.14, Kit.SNOW, 18)
	k.cyl("stripe", Vector3(0, 0.4, 0), 0.55, 0.5, 8.5, Kit.WHITE, 16)
	k.ball("gloss", Vector3(0, 9.9, 0), Vector3.ONE * 1.25, Kit.RED, 18, 10)
	k.ball("gold", Vector3(0, 8.9, 0), Vector3(0.75, 0.25, 0.75), Kit.GOLD, 14, 5)
	k.halo(Vector3(0, 9.9, 0), 8.0, Color(0.8, 0.3, 0.2))
	k.solid_cyl(Vector3(0, -0.8, 0), 2.5, 1.3)
	k.solid_cyl(Vector3.ZERO, 0.6, 9)
	k.box("timber", Vector3(0, 1.6, 0.62), Vector3(3.2, 0.95, 0.14), Color(1.4, 1.2, 1.1))
	k.box("snow", Vector3(0, 2.55, 0.62), Vector3(3.3, 0.12, 0.2), Kit.SNOW)
	_text(k, "NORTH POLE", Vector3(0, 2.08, 0.71), 0.0, 96, Color(0.98, 0.93, 0.8), 0.0058)
	for i in 12:
		var a := TAU * i / 12.0
		var q := Vector3(sin(a) * 7.5, 0, cos(a) * 7.5)
		q.y = land.h(p.x + q.x, p.y + q.z) - k.world.origin.y
		if (p + Vector2(q.x, q.z)).distance_to(nodes["n5"]) < 13.0 and _road_dist(p + Vector2(q.x, q.z)) < 1.5:
			continue
		k.candy_pole(q, 0.12, 1.3)
		k.bulb(q + Vector3(0, 1.75, 0), Color(1.0, 0.8, 0.4), 0.13)
	# telescope
	k.rod("timber", Vector3(4.2, 0, 4.6), Vector3(4.2, 1.2, 4.6), 0.09)
	k.cyl("gold", Vector3(4.2, 1.15, 4.0), 0.12, 0.2, 1.5, Kit.GOLD, 10, true, Basis(Vector3.RIGHT, PI * 0.42))
	k.pool(Vector3(0, 0.7, 0), 12.0)
	k.commit(self)
	spot("look", Vector2(1, -144.5), Vector2(2, -130), "top", "cheer")


func _snowmen() -> void:
	for i in 13:
		var a := TAU * i / 13.0 * 2.4
		var p := SNOWMEN + Vector2(cos(a), sin(a)) * (4.0 + i * 0.75)
		if _road_dist(p) < 1.6:
			continue
		var k := Kit.new(place(p.x, p.y, a * 1.7))
		_snowman(k, Vector3.ZERO, _rng.randf_range(0.75, 1.35), i)
		k.commit(self)
	var g := Kit.new(place(SNOWMEN.x, SNOWMEN.y, 1.4))
	_snowman(g, Vector3.ZERO, 2.6, 2)
	g.commit(self)
	spot("look", SNOWMEN + Vector2(3.8, 2.4), SNOWMEN, "snowm", "work")


func _signposts() -> void:
	var data := [["p3", Vector2(11.0, -5.5), [["Workshop", "ws_door"], ["Factory", "f2"], ["Tavern", "tav"], ["Station", "st"]]],
		["w1", Vector2(-37.0, 9.5), [["Meadow", "mead"], ["Hangar", "dock"], ["Snowmen", "snowm"]]],
		["f2", Vector2(80.5, -36.5), [["Factory", "fac"], ["North Pole", "top"], ["Crystals", "grove"]]],
		["s1", Vector2(1.6, 51.0), [["Joedad's", "cab"], ["Candy Forest", "candy"], ["Village", "p0"]]],
		["e2", Vector2(45.0, 33.0), [["Station", "st"], ["Lake", "lk"], ["Village", "p2"]]]]
	for d in data:
		var p: Vector2 = d[1]
		_keep.append([p, 2.0])
		var k := Kit.new(place(p.x, p.y))
		k.cyl("stripe", Vector3.ZERO, 0.12, 0.12, 3.9, Kit.WHITE, 10)
		k.ball("gold", Vector3(0, 4.05, 0), Vector3.ONE * 0.2, Kit.GOLD, 8, 6)
		k.cyl("snow", Vector3.ZERO, 0.6, 0.2, 0.35, Kit.SNOW, 9)
		for i in d[2].size():
			var to: Vector2 = nodes[d[2][i][1]] - p
			var a := atan2(-to.y, to.x)
			var y: float = 3.35 - i * 0.6
			var keep := k.xf
			k.xf = Transform3D(Basis(Vector3.UP, a), Vector3(0, y, 0))
			k.extrude("planks", PackedVector2Array([Vector2(-0.35, -0.21), Vector2(1.75, -0.21), Vector2(2.1, 0), Vector2(1.75, 0.21), Vector2(-0.35, 0.21)]), Vector3.ZERO, 0.1, [Color(1, 0.55, 0.5), Color(0.6, 0.9, 0.7), Color(1, 0.86, 0.6), Color(0.65, 0.8, 1.0)][i % 4])
			k.box("snow", Vector3(0.7, 0.2, 0), Vector3(2.1, 0.07, 0.14), Kit.SNOW)
			k.xf = keep
			for s in [0.0, PI]:
				_text(k, d[2][i][0], Basis(Vector3.UP, a) * Vector3(0.75, 0, 0.056 if s == 0.0 else -0.056) + Vector3(0, y, 0), a + s, 64, Color(0.25, 0.1, 0.06), 0.0052)
		k.commit(self)


func _lamps() -> void:
	for ei in edges.size():
		var e: Array = edges[ei]
		if e[2] <= 0.0:
			continue
		var a: Vector2 = nodes[e[0]]
		var b: Vector2 = nodes[e[1]]
		var l := a.distance_to(b)
		var dir := (b - a) / l
		var gap := 13.0 if e[2] > 4.2 else 22.0
		var i := 0
		var t := gap * 0.45
		while t < l:
			var side := 1.0 if i % 2 == 0 else -1.0
			var p: Vector2 = a + dir * t + dir.orthogonal() * side * (e[2] * 0.5 + 0.9)
			if _road_dist(p) > 0.3 and _rail_dist(p) > 4.0 and not _inside_hall(p) and p.distance_to(TREE_AT) > 9.0:
				var k := Kit.new(place(p.x, p.y))
				k.lamp(Vector3.ZERO)
				k.commit(self)
				_keep.append([p, 0.5])
			i += 1
			t += gap
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		var p := TREE_AT + Vector2(sin(a), cos(a)) * 20.5
		if p.distance_to(Vector2(-15.5, 21.5)) < 5.0 or _road_dist(p) < 0.5:
			continue
		var k := Kit.new(place(p.x, p.y))
		k.lamp(Vector3.ZERO, 4.4)
		k.commit(self)
	# light strings over the square
	var k2 := Kit.new(place(TREE_AT.x, TREE_AT.y))
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		k2.fairy(Vector3(sin(a) * 20.5, 4.6, cos(a) * 20.5), Vector3(sin(a) * 2.5, 13.5, cos(a) * 2.5), 2.6, 0.75, 0.12)


func _inside_hall(p: Vector2) -> bool:
	for h in indoor:
		var q: Vector3 = h.inv * Vector3(p.x, 0, p.y)
		if absf(q.x) < h.hs.x + 1.5 and absf(q.z) < h.hs.y + 1.5:
			return true
	return false


# ------------------------------------------------------------------ nature
func _tree_mesh(detail: int, seed_v: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tri := func(a: Vector3, b: Vector3, c: Vector3, o: Vector3, cols: Array, uvs: Array) -> void:
		var fn := (c - a).cross(b - a)
		var ord := [0, 1, 2] if fn.dot(o) >= 0.0 else [0, 2, 1]
		var v := [a, b, c]
		for i in ord:
			st.set_color(cols[i])
			st.set_uv(uvs[i])
			st.set_normal(o.normalized())
			st.add_vertex(v[i])
	var bark := Color(0.9, 0.5, 0.35, 0.0)
	for i in 5:
		var a := TAU * i / 5.0
		var b := TAU * (i + 1) / 5.0
		tri.call(Vector3(cos(a) * 0.2, 0, sin(a) * 0.2), Vector3(cos(b) * 0.2, 0, sin(b) * 0.2), Vector3(0, 2.0, 0), Vector3(cos(a), 0, sin(a)), [bark, bark, bark], [Vector2.ZERO, Vector2.ZERO, Vector2.ONE])
	var tiers := 5
	for t in tiers:
		var f := float(t) / tiers
		var y := 0.75 + t * 0.92
		var rad := lerpf(1.75, 0.55, f)
		var top := Vector3(0, y + 1.75 - f * 0.25, 0)
		var n := detail - t
		var o0 := r.randf() * TAU
		for i in n:
			var a0 := o0 + TAU * i / n
			var a1 := o0 + TAU * (i + 1) / n
			var am := (a0 + a1) * 0.5
			var rr := rad * r.randf_range(0.86, 1.1)
			var tip := Vector3(cos(am) * rr, y - 0.22 * rad, sin(am) * rr)
			var l := Vector3(cos(a0) * rad * 0.72, y + 0.16, sin(a0) * rad * 0.72)
			var q := Vector3(cos(a1) * rad * 0.72, y + 0.16, sin(a1) * rad * 0.72)
			var o := Vector3(cos(am), 0.75, sin(am))
			var lo := Color(0.55, 0.62, 0.75, 0.0)
			var hi := Color(1.1, 1.15, 1.05, 0.0)
			tri.call(l, tip, top, o + Vector3(sin(am), 0, -cos(am)) * 0.5, [lo, hi, lo], [Vector2(0, 1), Vector2(0.6, 1.4), Vector2(0.4, 0)])
			tri.call(tip, q, top, o - Vector3(sin(am), 0, -cos(am)) * 0.5, [hi, lo, lo], [Vector2(0.6, 1.4), Vector2(1, 1), Vector2(0.4, 0)])
			if r.randf() < 0.8:
				var w := Color(1, 1, 1, 1)
				var s := Color(0.9, 0.9, 0.9, 0.85)
				var u := o.normalized() * 0.05
				tri.call(tip.lerp(top, 0.10) + u, l.lerp(top, 0.42) + u, top + u, o, [s, w, w], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
				tri.call(tip.lerp(top, 0.10) + u, q.lerp(top, 0.42) + u, top + u, o, [s, w, w], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
	var m := st.commit()
	m.surface_set_material(0, Mats.shader_mat("tree", {"needles": Mats.tex("needles")}))
	return m


func _trees() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 4
	noise.frequency = 0.016
	var meshes := [_tree_mesh(10, 1), _tree_mesh(9, 2), _tree_mesh(11, 3)]
	var cells := {}
	var count := 0
	for tries in 9000:
		if count >= 1750:
			break
		var p := Vector2(_rng.randf_range(-232, 232), _rng.randf_range(-232, 232))
		var r := p.length()
		if r > 232.0:
			continue
		var dens := noise.get_noise_2dv(p) * 0.9 + 0.12 + smoothstep(120.0, 190.0, r) * 0.55 - (1.0 - smoothstep(30.0, 90.0, r)) * 0.35
		if _rng.randf() > dens:
			continue
		if _blocked(p, 2.0) or land.splat_at(p.x, p.y, 0) > 0.05 or land.splat_at(p.x, p.y, 1) > 0.05 or land.normal(p.x, p.y).y < 0.72 or land.h(p.x, p.y) > 34.0:
			continue
		if _road_dist(p) < 2.6 or _rail_dist(p) < 4.6:
			continue
		var s := _rng.randf_range(0.9, 1.75) * (1.0 + smoothstep(100.0, 200.0, r) * 0.35)
		var key := Vector3i(int((p.x + 300) / 60.0), int((p.y + 300) / 60.0), _rng.randi() % 3)
		if not cells.has(key):
			cells[key] = []
		var b := Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s, s * _rng.randf_range(0.95, 1.3), s))
		cells[key].append(Transform3D(b, land.at(p.x, p.y, -0.15)))
		var g := Vector2i(floori(p.x / 6.0), floori(p.y / 6.0))
		if not tree_grid.has(g):
			tree_grid[g] = []
		tree_grid[g].append([p, 0.42 * s])
		land.paint_line(p, p, 2.2 * s, 3, 0.55, 1.4)
		count += 1
	for key in cells:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = meshes[key.z]
		mm.instance_count = cells[key].size()
		for i in cells[key].size():
			mm.set_instance_transform(i, cells[key][i])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		add_child(mi)


func _rocks() -> void:
	var k := Kit.new()
	for i in 260:
		var a := _rng.randf() * TAU
		var p := Vector2(cos(a), sin(a)) * _rng.randf_range(40.0, 200.0)
		if _blocked(p, 2.0) or _road_dist(p) < 2.0 or _rail_dist(p) < 4.0:
			continue
		var s := _rng.randf_range(0.4, 1.5)
		var y := land.at(p.x, p.y)
		if i % 3 == 0:
			k.ball("stone", y + Vector3(0, s * 0.1, 0), Vector3(s, s * 0.7, s * 0.8), Color(0.8, 0.82, 0.95), 7, 5)
			k.ball("snow", y + Vector3(0, s * 0.22, 0), Vector3(s * 0.95, s * 0.68, s * 0.76), Kit.SNOW, 8, 3, 0.68, 1.0)
		else:
			k.ball("snow", y - Vector3(0, 0.1, 0), Vector3(s * 2.0, s * 0.55, s * 1.5), Kit.SNOW, 9, 4, 0.5, 1.0)
	k.commit(self, false)


func _rail() -> void:
	var pts := land.rail
	var n := pts.size()
	rail_curve = Curve3D.new()
	for i in n + 1:
		var a := pts[(i - 1 + n) % n]
		var b := pts[(i + 1) % n]
		rail_curve.add_point(pts[i % n] + Vector3(0, 0.1, 0), (a - b) / 6.0, (b - a) / 6.0)
	var parts := 8
	for q in parts:
		var k := Kit.new()
		for i in range(n * q / parts, n * (q + 1) / parts):
			var p := pts[i]
			var d := pts[(i + 1) % n] - p
			var side := Vector3(d.z, 0, -d.x).normalized()
			var rot := atan2(d.x, d.z)
			for t in 2:
				k.box("timber", p + d * t * 0.5 + Vector3(0, -0.04, 0), Vector3(2.7, 0.14, 0.34), Color.WHITE, rot)
			for s in [-0.75, 0.75]:
				k.rod("gloss", p + side * s + Vector3(0, 0.18, 0), p + d + side * s + Vector3(0, 0.18, 0), 0.06, Color(0.62, 0.66, 0.78), 4)
		k.commit(self, false)


func _flush_lights() -> void:
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 6
	sm.rings = 3
	sm.material = Mats.shader_mat("bulbs")
	# bulbs are split into tiles so off-screen ones cost nothing
	var tiles := {}
	for i in Kit.bulbs_xf.size():
		var o := Kit.bulbs_xf[i].origin
		var key := Vector2i(floori(o.x / 45.0), floori(o.z / 45.0))
		if not tiles.has(key):
			tiles[key] = []
		tiles[key].append(i)
	for key in tiles:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = sm
		mm.instance_count = tiles[key].size()
		for j in tiles[key].size():
			mm.set_instance_transform(j, Kit.bulbs_xf[tiles[key][j]])
			mm.set_instance_color(j, Kit.bulbs_col[tiles[key][j]])
		_mmi(mm, 130.0)
	_quads(Kit.halos, false)
	_quads(Kit.pools, true)
	var mm2 := MultiMesh.new()
	mm2.transform_format = MultiMesh.TRANSFORM_3D
	mm2.use_custom_data = true
	var qm := QuadMesh.new()
	qm.material = Mats.shader_mat("smoke", {"tex": Mats.tex("glow")})
	mm2.mesh = qm
	mm2.instance_count = Kit.smokes.size() * 7
	for i in Kit.smokes.size():
		for j in 7:
			mm2.set_instance_transform(i * 7 + j, Transform3D(Basis.IDENTITY, Kit.smokes[i][0]))
			mm2.set_instance_custom_data(i * 7 + j, Color(j / 7.0 + i * 0.13, Kit.smokes[i][1], 0, 0))
	_mmi(mm2, 0.0).custom_aabb = AABB(Vector3(-280, -20, -280), Vector3(560, 120, 560))


func _quads(list: Array, flat: bool) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var qm := QuadMesh.new()
	if flat:
		qm.orientation = PlaneMesh.FACE_Y
	qm.material = Mats.shader_mat("halo", {"tex": Mats.tex("glow"), "flat_pool": flat, "day_level": 0.0 if flat else 0.12})
	mm.mesh = qm
	mm.instance_count = list.size()
	for i in list.size():
		var p: Vector3 = list[i][0]
		var s: float = list[i][1]
		var b := Basis.IDENTITY
		if flat:  # lie along the slope
			p.y = maxf(p.y, land.h(p.x, p.z) + 0.1)
			var up := land.normal(p.x, p.z)
			var x := up.cross(Vector3.BACK).normalized()
			b = Basis(x, up, x.cross(up))
		mm.set_instance_transform(i, Transform3D(b.scaled_local(Vector3.ONE * s), p))
		mm.set_instance_color(i, list[i][2])
	_mmi(mm, 0.0)


func _mmi(mm: MultiMesh, far: float) -> MultiMeshInstance3D:
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = far
	add_child(mi)
	return mi


# ------------------------------------------------------------------ getting around
func _link_nodes() -> void:
	var i := 0
	for n in nodes:
		node_id[n] = i
		astar.add_point(i, nodes[n])
		i += 1
	for e in edges:
		astar.connect_points(node_id[e[0]], node_id[e[1]])


func route(from: Vector2, to_node: String) -> PackedVector2Array:
	return astar.get_point_path(astar.get_closest_point(from), node_id[to_node])


func is_indoor(p: Vector3) -> bool:
	for h in indoor:
		var q: Vector3 = h.inv * p
		if absf(q.x) < h.hs.x and absf(q.z) < h.hs.y and q.y < h.h + 1.0:
			return true
	return false


## Keeps a walker out of tree trunks.
func push_trees(p: Vector3, r: float) -> Vector3:
	var g := Vector2i(floori(p.x / 6.0), floori(p.z / 6.0))
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			var list: Array = tree_grid.get(g + Vector2i(dx, dz), [])
			for t in list:
				var d := Vector2(p.x, p.z) - (t[0] as Vector2)
				var m: float = t[1] + r
				if d.length_squared() < m * m and d.length_squared() > 0.0001:
					d = d.normalized() * m
					p.x = t[0].x + d.x
					p.z = t[0].y + d.y
	return p
