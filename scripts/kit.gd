class_name Kit
extends RefCounted
## Builds buildings and props out of simple solids, merged into one mesh per object.

const WHITE := Color.WHITE
const SNOW := Color(0.95, 0.97, 1.0)
const WOOD := Color(1, 1, 1)
const GOLD := Color(0.95, 0.70, 0.26)
const RED := Color(0.80, 0.13, 0.17)
const GREEN := Color(0.13, 0.42, 0.27)
const BULBS := [Color(1.0, 0.25, 0.2), Color(1.0, 0.75, 0.25), Color(0.3, 0.95, 0.45), Color(0.35, 0.65, 1.0), Color(1.0, 0.45, 0.85)]

static var bulbs_xf: Array[Transform3D] = []
static var bulbs_col: Array[Color] = []
static var halos: Array = []      # [pos, size, color]
static var pools: Array = []      # [pos, size, color]
static var smokes: Array = []     # [pos, size]

var xf := Transform3D.IDENTITY
var world := Transform3D.IDENTITY  # where the finished object sits
var parts := {}
var solids: Array = []             # [Shape3D, Transform3D]


func _init(at := Transform3D.IDENTITY) -> void:
	world = at


func _part(m: String) -> Array:
	if not parts.has(m):
		parts[m] = [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedColorArray(), PackedInt32Array()]
	return parts[m]


func _push(m: String, v: Array, n: Array, uv: Array, c: Array, out: Vector3) -> void:
	# v is a 3 or 4 point polygon; "out" says which side is the front
	var p := _part(m)
	var base: int = p[0].size()
	for i in v.size():
		p[0].append(xf * (v[i] as Vector3))
		p[1].append((xf.basis * (n[i] as Vector3)).normalized())
		p[2].append(uv[i])
		p[3].append(c[i])
	var a: Vector3 = v[0]
	var fn: Vector3 = (v[2] - a).cross(v[1] - a)
	var flip := fn.dot(out) < 0.0
	if xf.basis.determinant() < 0.0:
		flip = not flip
	var tri := [0, 1, 2] if v.size() == 3 else [0, 1, 2, 0, 2, 3]
	for t in range(0, tri.size(), 3):
		p[4].append(base + tri[t])
		p[4].append(base + (tri[t + 2] if flip else tri[t + 1]))
		p[4].append(base + (tri[t + 1] if flip else tri[t + 2]))


func quad(m: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3, col := WHITE, uvs := []) -> void:
	if uvs.is_empty():
		var r: float = Mats.REPEAT.get(m, 1.0)
		var w := a.distance_to(b) / r
		var h := b.distance_to(c) / r
		var o := (a.x + a.z) / r
		uvs = [Vector2(o, h), Vector2(o + w, h), Vector2(o + w, 0), Vector2(o, 0)]
	var n := out.normalized()
	_push(m, [a, b, c, d], [n, n, n, n], uvs, [col, col, col, col], out)


## Upright box, origin at the middle of its base. Darker towards the ground for a painted look.
func box(m: String, pos: Vector3, size: Vector3, col := WHITE, rot := 0.0, shade := 0.22) -> void:
	var keep := xf
	xf = xf * Transform3D(Basis(Vector3.UP, rot), pos)
	var x := size.x * 0.5
	var z := size.z * 0.5
	var y := size.y
	var lo := col * Color(1.0 - shade, 1.0 - shade, 1.0 - shade * 0.7)
	lo.a = 1.0
	var r: float = Mats.REPEAT.get(m, 1.0)
	for s in [[Vector3(-x, 0, z), Vector3(x, 0, z), Vector3(0, 0, 1)], [Vector3(x, 0, z), Vector3(x, 0, -z), Vector3(1, 0, 0)],
			[Vector3(x, 0, -z), Vector3(-x, 0, -z), Vector3(0, 0, -1)], [Vector3(-x, 0, -z), Vector3(-x, 0, z), Vector3(-1, 0, 0)]]:
		var a: Vector3 = s[0]
		var b: Vector3 = s[1]
		var n: Vector3 = s[2]
		var w := a.distance_to(b) / r
		var o := pos.x * 0.37 + pos.z * 0.21
		_push(m, [a, b, b + Vector3(0, y, 0), a + Vector3(0, y, 0)], [n, n, n, n],
			[Vector2(o, y / r), Vector2(o + w, y / r), Vector2(o + w, 0), Vector2(o, 0)], [lo, lo, col, col], n)
	var u := Vector3.UP
	quad(m, Vector3(-x, y, z), Vector3(x, y, z), Vector3(x, y, -z), Vector3(-x, y, -z), u, col)
	quad(m, Vector3(-x, 0, z), Vector3(x, 0, z), Vector3(x, 0, -z), Vector3(-x, 0, -z), -u, lo)
	xf = keep


func cyl(m: String, pos: Vector3, r0: float, r1: float, h: float, col := WHITE, sides := 12, cap := true, tilt := Basis.IDENTITY) -> void:
	var keep := xf
	xf = xf * Transform3D(tilt, pos)
	var rep: float = Mats.REPEAT.get(m, 1.0)
	var around := maxf(1.0, roundf(TAU * maxf(r0, r1) / rep))
	var lo := Color(col.r * 0.8, col.g * 0.8, col.b * 0.85)
	var ny := (r0 - r1) / maxf(h, 0.001)
	for i in sides:
		var a0 := TAU * i / sides
		var a1 := TAU * (i + 1) / sides
		var d0 := Vector3(sin(a0), 0, cos(a0))
		var d1 := Vector3(sin(a1), 0, cos(a1))
		var n0 := (d0 + Vector3(0, ny, 0)).normalized()
		var n1 := (d1 + Vector3(0, ny, 0)).normalized()
		var top := Vector3(0, h, 0)
		_push(m, [d0 * r0, d1 * r0, d1 * r1 + top, d0 * r1 + top], [n0, n1, n1, n0],
			[Vector2(around * i / sides, h / rep), Vector2(around * (i + 1) / sides, h / rep), Vector2(around * (i + 1) / sides, 0), Vector2(around * i / sides, 0)],
			[lo, lo, col, col], d0 + d1)
		if cap and r1 > 0.01:
			_push(m, [top, d0 * r1 + top, d1 * r1 + top], [Vector3.UP, Vector3.UP, Vector3.UP],
				[Vector2.ZERO, Vector2(d0.x, d0.z) * r1 / rep, Vector2(d1.x, d1.z) * r1 / rep], [col, col, col], Vector3.UP)
	xf = keep


## Sphere / dome. from..to are latitudes in 0 (south) .. 1 (north).
func ball(m: String, pos: Vector3, r: Vector3, col := WHITE, segs := 12, rings := 8, from := 0.0, to := 1.0) -> void:
	var rep: float = Mats.REPEAT.get(m, 1.0)
	for j in rings:
		var t0 := lerpf(from, to, float(j) / rings) * PI - PI * 0.5
		var t1 := lerpf(from, to, float(j + 1) / rings) * PI - PI * 0.5
		for i in segs:
			var a0 := TAU * i / segs
			var a1 := TAU * (i + 1) / segs
			var d := [Vector3(sin(a0) * cos(t0), sin(t0), cos(a0) * cos(t0)), Vector3(sin(a1) * cos(t0), sin(t0), cos(a1) * cos(t0)),
				Vector3(sin(a1) * cos(t1), sin(t1), cos(a1) * cos(t1)), Vector3(sin(a0) * cos(t1), sin(t1), cos(a0) * cos(t1))]
			var v := []
			var n := []
			var c := []
			for k in d:
				v.append(pos + k * r)
				n.append((k / r).normalized())
				var s: float = 0.86 + 0.14 * k.y
				c.append(Color(col.r * s, col.g * s, col.b * (s * 0.6 + 0.4)))
			var mid: Vector3 = d[0] + d[1] + d[2] + d[3]
			var u := r.x * TAU / rep
			var uv := [Vector2(u * i / segs, -t0), Vector2(u * (i + 1) / segs, -t0), Vector2(u * (i + 1) / segs, -t1), Vector2(u * i / segs, -t1)]
			if absf(cos(t1)) < 0.01:
				_push(m, [v[0], v[1], v[2]], [n[0], n[1], n[2]], [uv[0], uv[1], uv[2]], [c[0], c[1], c[2]], mid)
			elif absf(cos(t0)) < 0.01:
				_push(m, [v[0], v[2], v[3]], [n[0], n[2], n[3]], [uv[0], uv[2], uv[3]], [c[0], c[2], c[3]], mid)
			else:
				_push(m, v, n, uv, c, mid)


## Extrudes a 2D outline (XY plane) along Z, centred on pos.
func extrude(m: String, pts: PackedVector2Array, pos: Vector3, depth: float, col := WHITE, caps := true, sides := true) -> void:
	var rep: float = Mats.REPEAT.get(m, 1.0)
	var ccw := not Geometry2D.is_polygon_clockwise(pts)
	var z := depth * 0.5
	if sides:
		var run := 0.0
		for i in pts.size():
			var a := pts[i]
			var b := pts[(i + 1) % pts.size()]
			var e := b - a
			var n := Vector3(e.y, -e.x, 0) * (1.0 if ccw else -1.0)
			var l := e.length()
			var q := Vector3(a.x, a.y, 0) + pos
			var w := Vector3(b.x, b.y, 0) + pos
			var dz := Vector3(0, 0, z)
			var nn := n.normalized()
			var c := col if nn.y > -0.3 else Color(col.r * 0.72, col.g * 0.74, col.b * 0.82)
			_push(m, [q + dz, w + dz, w - dz, q - dz], [nn, nn, nn, nn],
				[Vector2(0, run) / rep, Vector2(0, run + l) / rep, Vector2(depth, run + l) / rep, Vector2(depth, run) / rep], [c, c, c, c], n)
			run += l
	if caps:
		var tri := Geometry2D.triangulate_polygon(pts)
		for s in [1.0, -1.0]:
			for t in range(0, tri.size(), 3):
				var v := []
				var uv := []
				for k in 3:
					var p2 := pts[tri[t + k]]
					v.append(Vector3(p2.x, p2.y, z * s) + pos)
					uv.append(Vector2(p2.x * s, -p2.y) / rep)
				var nz := Vector3(0, 0, s)
				_push(m, v, [nz, nz, nz], uv, [col, col, col], nz)


## Flat decal-like panel (windows, doors, pictures). Faces +Z after rotation by rot.
func panel(m: String, pos: Vector3, w: float, h: float, rot := 0.0, col := WHITE) -> void:
	var keep := xf
	xf = xf * Transform3D(Basis(Vector3.UP, rot), pos)
	var x := w * 0.5
	_push(m, [Vector3(-x, 0, 0), Vector3(x, 0, 0), Vector3(x, h, 0), Vector3(-x, h, 0)], [Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK],
		[Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)], [col, col, col, col], Vector3.BACK)
	xf = keep


func window(pos: Vector3, w: float, h: float, rot := 0.0, arch := false, sill := true) -> void:
	panel("window_arch" if arch else "window", pos + Basis(Vector3.UP, rot) * Vector3(0, 0, 0.06), w, h, rot)
	if sill:
		var o := Basis(Vector3.UP, rot) * Vector3(0, 0, 0.14)
		box("timber", pos + o + Vector3(0, -0.14, 0), Vector3(w + 0.24, 0.14, 0.28), WHITE, rot)
		box("snow", pos + o + Vector3(0, 0, 0.0), Vector3(w + 0.16, 0.1, 0.26), SNOW, rot, 0.08)
	if not arch:
		box("timber", pos + Basis(Vector3.UP, rot) * Vector3(0, h - 0.02, 0.08), Vector3(w + 0.2, 0.13, 0.16), WHITE, rot)


## Thick, soft-edged snow blanket over a gable roof, with a timber underside.
func gable_roof(w: float, y: float, rise: float, d: float, over := 0.55, snow := 0.42, under := "timber", under_col := WHITE) -> void:
	var hw := w * 0.5 + over
	var slope := rise / (w * 0.5)
	var ey := y - over * slope
	var ry := y + rise
	var t := 0.16
	extrude(under, PackedVector2Array([Vector2(-hw, ey), Vector2(0, ry), Vector2(hw, ey), Vector2(hw, ey + t), Vector2(0, ry + t), Vector2(-hw, ey + t)]), Vector3.ZERO, d + over * 1.7, under_col)
	var s := snow
	var b := ey + t
	var top := ry + t
	var pts := PackedVector2Array([Vector2(-hw - 0.05, b - 0.04), Vector2(0, top - 0.04), Vector2(hw + 0.05, b - 0.04),
		Vector2(hw + 0.17, b + s * 0.35), Vector2(hw + 0.02, b + s * 0.95), Vector2(hw * 0.55, lerpf(b, top, 0.45) + s * 1.22),
		Vector2(0.35, top + s * 0.86), Vector2(0, top + s * 0.98), Vector2(-0.35, top + s * 0.86),
		Vector2(-hw * 0.55, lerpf(b, top, 0.45) + s * 1.22), Vector2(-hw - 0.02, b + s * 0.95), Vector2(-hw - 0.17, b + s * 0.35)])
	extrude("snow", pts, Vector3.ZERO, d + over * 2.0, SNOW)


func icicles(a: Vector3, b: Vector3, seed_v: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	var n := int(a.distance_to(b) * 1.6)
	for i in n:
		var p := a.lerp(b, (i + r.randf()) / n)
		var l := r.randf_range(0.12, 0.55)
		cyl("gloss", p - Vector3(0, l, 0), 0.005, 0.05, l, Color(0.78, 0.91, 1.0), 4, false)


## String of fairy lights between two local points.
func fairy(a: Vector3, b: Vector3, sag := 0.25, gap := 0.42, size := 0.075, one := -1) -> void:
	var n := maxi(2, int(a.distance_to(b) / gap))
	for i in n + 1:
		var t := float(i) / n
		var p := a.lerp(b, t) - Vector3(0, sin(t * PI) * sag, 0)
		bulb(p, BULBS[(one if one >= 0 else i % BULBS.size())], size)


func bulb(p: Vector3, col: Color, size := 0.075) -> void:
	bulbs_xf.append(Transform3D(Basis.from_scale(Vector3.ONE * size), world * (xf * p)))
	bulbs_col.append(col)


func halo(p: Vector3, size: float, col := Color(1.0, 0.72, 0.36)) -> void:
	halos.append([world * (xf * p), size, col])


func pool(p: Vector3, size: float, col := Color(0.6, 0.36, 0.14)) -> void:
	pools.append([world * (xf * p), size, col])


func smoke(p: Vector3, size := 0.9) -> void:
	smokes.append([world * (xf * p), size])


func garland(a: Vector3, b: Vector3, sag := 0.35, r := 0.13, lit := true) -> void:
	var n := maxi(3, int(a.distance_to(b) / 0.6))
	var last := a
	for i in range(1, n + 1):
		var t := float(i) / n
		var p := a.lerp(b, t) - Vector3(0, sin(t * PI) * sag, 0)
		var d := p - last
		cyl("needles", last, r, r, d.length() * 1.05, WHITE, 6, false, _along(d))
		last = p
	if lit:
		fairy(a - Vector3(0, r, 0), b - Vector3(0, r, 0), sag, 0.5)


static func _along(d: Vector3) -> Basis:
	var y := d.normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	return Basis(x, y, x.cross(y))


func rod(m: String, a: Vector3, b: Vector3, r: float, col := WHITE, sides := 6) -> void:
	cyl(m, a, r, r, a.distance_to(b), col, sides, true, _along(b - a))


func ring(m: String, c: Vector3, rad: float, r: float, col := WHITE, normal := Vector3.BACK, segs := 16, a0 := 0.0, a1 := TAU) -> void:
	var u := normal.cross(Vector3.UP if absf(normal.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := normal.cross(u)
	for i in segs:
		var p := lerpf(a0, a1, float(i) / segs)
		var q := lerpf(a0, a1, float(i + 1) / segs)
		var s := c + (u * cos(p) + v * sin(p)) * rad
		var e := c + (u * cos(q) + v * sin(q)) * rad
		cyl(m, s, r, r, s.distance_to(e) * 1.08, col, 6, false, _along(e - s))


func wreath(c: Vector3, rad: float, rot := 0.0) -> void:
	var b := Basis(Vector3.UP, rot)
	ring("needles", c, rad, rad * 0.27, WHITE, b * Vector3.BACK, 14)
	for i in 7:
		var a := TAU * i / 7.0
		bulb(c + b * Vector3(cos(a) * rad, sin(a) * rad, rad * 0.26), BULBS[i % 2], 0.07)
	bow(c + b * Vector3(0, -rad, rad * 0.3), rad * 0.62, rot)


func bow(c: Vector3, s: float, rot := 0.0) -> void:
	var keep := xf
	xf = xf * Transform3D(Basis(Vector3.UP, rot), c)
	ball("gloss", Vector3(-s * 0.42, s * 0.12, 0), Vector3(s * 0.42, s * 0.27, s * 0.18), RED, 8, 5)
	ball("gloss", Vector3(s * 0.42, s * 0.12, 0), Vector3(s * 0.42, s * 0.27, s * 0.18), RED, 8, 5)
	ball("gloss", Vector3(0, s * 0.1, s * 0.08), Vector3(s, s, s) * 0.17, RED * 0.9, 6, 4)
	for k in [-1.0, 1.0]:
		box("gloss", Vector3(k * s * 0.24, -s * 0.72, 0), Vector3(s * 0.2, s * 0.8, s * 0.06), RED * 0.92)
	xf = keep


func candy_pole(pos: Vector3, r: float, h: float, ball_top := true) -> void:
	cyl("snow", pos, r * 1.9, r * 1.3, 0.22, SNOW, 10)
	cyl("stripe", pos, r, r, h, WHITE, 12)
	if ball_top:
		ball("gold", pos + Vector3(0, h + r * 0.9, 0), Vector3.ONE * r * 1.35, GOLD, 10, 6)


func candy_cane(pos: Vector3, h: float, r: float, rot := 0.0) -> void:
	var keep := xf
	xf = xf * Transform3D(Basis(Vector3.UP, rot), pos)
	var bend := h * 0.2
	cyl("stripe", Vector3.ZERO, r, r, h - bend, WHITE, 10, false)
	var rep: float = Mats.REPEAT.get("stripe", 1.0)
	var around := maxf(1.0, roundf(TAU * r / rep))
	var segs := 14
	for i in segs:
		var a0 := PI * 1.12 * i / segs
		var a1 := PI * 1.12 * (i + 1) / segs
		var c0 := Vector3(bend - cos(a0) * bend, h - bend + sin(a0) * bend, 0)
		var c1 := Vector3(bend - cos(a1) * bend, h - bend + sin(a1) * bend, 0)
		var x0 := Vector3(cos(a0), -sin(a0), 0)
		var x1 := Vector3(cos(a1), -sin(a1), 0)
		for q in 10:
			var t0 := TAU * q / 10.0
			var t1 := TAU * (q + 1) / 10.0
			var d00 := x0 * sin(t0) + Vector3.BACK * cos(t0)
			var d01 := x0 * sin(t1) + Vector3.BACK * cos(t1)
			var d10 := x1 * sin(t0) + Vector3.BACK * cos(t0)
			var d11 := x1 * sin(t1) + Vector3.BACK * cos(t1)
			_push("stripe", [c0 + d00 * r, c0 + d01 * r, c1 + d11 * r, c1 + d10 * r], [d00, d01, d11, d10],
				[Vector2(around * q / 10.0, -a0 * bend / rep), Vector2(around * (q + 1) / 10.0, -a0 * bend / rep), Vector2(around * (q + 1) / 10.0, -a1 * bend / rep), Vector2(around * q / 10.0, -a1 * bend / rep)],
				[WHITE, WHITE, WHITE, WHITE], d00 + d01)
	ball("snow", Vector3(bend - cos(PI * 1.12) * bend, h - bend + sin(PI * 1.12) * bend, 0), Vector3.ONE * r * 0.98, SNOW, 8, 5)
	cyl("snow", Vector3.ZERO, r * 2.6, r * 1.4, 0.2, SNOW, 9)
	xf = keep


func gift(pos: Vector3, s: Vector3, col: Color, ribbon := GOLD, rot := 0.0) -> void:
	var keep := xf
	xf = xf * Transform3D(Basis(Vector3.UP, rot), pos)
	box("gloss", Vector3.ZERO, s, col)
	box("gold", Vector3(0, -0.005, 0), Vector3(s.x * 1.02, s.y * 1.02, s.z * 0.17), ribbon)
	box("gold", Vector3(0, -0.005, 0), Vector3(s.x * 0.17, s.y * 1.02, s.z * 1.02), ribbon)
	for k in [-1.0, 1.0]:
		ball("gold", Vector3(k * s.x * 0.16, s.y * 1.1, 0), Vector3(s.x * 0.18, s.y * 0.12, s.x * 0.08), ribbon, 6, 4)
	xf = keep


func gift_pile(pos: Vector3, n: int, spread: float, seed_v: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	var cols := [RED, Color(0.16, 0.45, 0.28), Color(0.2, 0.4, 0.78), Color(0.93, 0.88, 0.78), Color(0.55, 0.22, 0.6)]
	for i in n:
		var a := r.randf() * TAU
		var d := sqrt(r.randf()) * spread
		var s := r.randf_range(0.45, 0.95)
		var c: Color = cols[r.randi() % cols.size()]
		gift(pos + Vector3(cos(a) * d, 0 if d > spread * 0.45 or i < 3 else s * 0.8, sin(a) * d), Vector3(s, s * r.randf_range(0.6, 1.0), s), c, GOLD if r.randf() < 0.7 else Color(0.95, 0.95, 0.98), r.randf() * TAU)


func lamp(pos: Vector3, h := 3.7) -> void:
	var iron := Color(0.16, 0.19, 0.30)
	cyl("plain", pos, 0.24, 0.13, 0.55, iron, 8)
	cyl("plain", pos + Vector3(0, 0.5, 0), 0.075, 0.06, h - 1.0, iron, 7)
	cyl("gold", pos + Vector3(0, h - 0.55, 0), 0.07, 0.22, 0.15, GOLD, 8)
	cyl("glow", pos + Vector3(0, h - 0.42, 0), 0.17, 0.25, 0.52, Color(1.0, 0.80, 0.45), 6)
	cyl("plain", pos + Vector3(0, h + 0.1, 0), 0.34, 0.05, 0.28, iron, 6)
	ball("snow", pos + Vector3(0, h + 0.22, 0), Vector3(0.27, 0.16, 0.27), SNOW, 8, 4)
	wreath(pos + Vector3(0, h - 1.15, 0.1), 0.24)
	halo(pos + Vector3(0, h - 0.15, 0), 3.0, Color(0.95, 0.60, 0.26))
	pool(pos + Vector3(0, 0.12, 0), 8.0)
	solid(pos + Vector3(0, h * 0.5, 0), Vector3(0.3, h, 0.3))


func solid(center: Vector3, size: Vector3, rot := 0.0) -> void:
	var s := BoxShape3D.new()
	s.size = size
	solids.append([s, xf * Transform3D(Basis(Vector3.UP, rot), center)])


func solid_points(pts: PackedVector3Array) -> void:
	var s := ConvexPolygonShape3D.new()
	s.points = pts
	solids.append([s, xf])


func solid_cyl(pos: Vector3, r: float, h: float) -> void:
	var s := CylinderShape3D.new()
	s.radius = r
	s.height = h
	solids.append([s, xf * Transform3D(Basis.IDENTITY, pos + Vector3(0, h * 0.5, 0))])


func mesh() -> ArrayMesh:
	var am := ArrayMesh.new()
	for m in parts:
		var p: Array = parts[m]
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = p[0]
		a[Mesh.ARRAY_NORMAL] = p[1]
		a[Mesh.ARRAY_TEX_UV] = p[2]
		a[Mesh.ARRAY_COLOR] = p[3]
		a[Mesh.ARRAY_INDEX] = p[4]
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		am.surface_set_material(am.get_surface_count() - 1, Mats.get_mat(m))
	return am


## Adds the finished object to the scene. Returns its node.
func commit(parent: Node3D, shadows := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh()
	mi.transform = world
	if not shadows:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	if not solids.is_empty():
		var b := StaticBody3D.new()
		mi.add_child(b)
		for s in solids:
			var c := CollisionShape3D.new()
			c.shape = s[0]
			c.transform = s[1]
			b.add_child(c)
	return mi


## Little snowy canopy over a cottage door.
func gable_porch(x: float, f: float) -> void:
	for s in [-1.0, 1.0]:
		cyl("stripe", Vector3(x + s * 0.85, 0.42, f + 0.95), 0.09, 0.09, 2.25, WHITE, 8)
	extrude("timber", PackedVector2Array([Vector2(x - 1.25, 2.6), Vector2(x, 3.35), Vector2(x + 1.25, 2.6), Vector2(x + 1.25, 2.72), Vector2(x, 3.47), Vector2(x - 1.25, 2.72)]), Vector3(0, 0, f + 0.6), 1.4)
	extrude("snow", PackedVector2Array([Vector2(x - 1.3, 2.7), Vector2(x, 3.45), Vector2(x + 1.3, 2.7), Vector2(x + 1.34, 2.9), Vector2(x + 0.7, 3.38), Vector2(x, 3.78), Vector2(x - 0.7, 3.38), Vector2(x - 1.34, 2.9)]), Vector3(0, 0, f + 0.62), 1.55, SNOW)
	halo(Vector3(x, 2.4, f + 1.0), 1.6, Color(0.7, 0.42, 0.16))
