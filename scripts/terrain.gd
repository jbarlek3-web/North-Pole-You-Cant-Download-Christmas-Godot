class_name Terrain
extends Node3D
## The land: hills, mountains, lake basin, levelled building sites, paths and railway bed.

const SIZE := 560.0
const STEP := 2.0
const N := 281
const SPLAT := 1024
const HALF := SIZE * 0.5

var heights := PackedFloat32Array()
var splat := PackedByteArray()
var pads: Array = []      # [center:Vector2, half:Vector2, feather, height]
var hills: Array = []     # [center, radius, height]
var rail: PackedVector3Array = []
var _splat_tex: ImageTexture


func _base(noise: FastNoiseLite, x: float, z: float) -> float:
	var r := sqrt(x * x + z * z)
	var n := noise.get_noise_2d(x, z)
	var n2 := noise.get_noise_2d(x * 3.1 + 500.0, z * 3.1)
	var y := (n * 9.0 + 2.0) * smoothstep(38.0, 125.0, r) + n2 * 0.9 * smoothstep(25.0, 60.0, r)
	for h in hills:
		var d: float = Vector2(x, z).distance_to(h[0]) / h[1]
		if d < 1.0:
			var k := 1.0 - d * d
			y += h[2] * k * k
	# mountain wall around the edge
	var m := smoothstep(192.0, 268.0, r)
	if m > 0.0:
		var ridge := 1.0 - absf(noise.get_noise_2d(x * 1.7 + 90.0, z * 1.7 - 40.0)) * 1.9
		y += m * (34.0 + 50.0 * maxf(ridge, 0.0) + n2 * 16.0)
	return y


func build(rail_pts: Curve3D) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 12
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.0085
	noise.fractal_octaves = 3
	heights.resize(N * N)
	for j in N:
		for i in N:
			heights[j * N + i] = _base(noise, i * STEP - HALF, j * STEP - HALF)
	# level building sites
	for p in pads:
		var c: Vector2 = p[0]
		var hs: Vector2 = p[1]
		var f: float = p[2]
		if is_nan(p[3]):
			p[3] = h(c.x, c.y)
		var i0 := maxi(0, int((c.x - hs.x - f + HALF) / STEP))
		var i1 := mini(N - 1, int((c.x + hs.x + f + HALF) / STEP) + 1)
		var j0 := maxi(0, int((c.y - hs.y - f + HALF) / STEP))
		var j1 := mini(N - 1, int((c.y + hs.y + f + HALF) / STEP) + 1)
		for j in range(j0, j1 + 1):
			for i in range(i0, i1 + 1):
				var dx := maxf(0.0, absf(i * STEP - HALF - c.x) - hs.x)
				var dz := maxf(0.0, absf(j * STEP - HALF - c.y) - hs.y)
				var dd := sqrt(dx * dx + dz * dz)
				if p.size() > 4:  # round site
					dd = maxf(0.0, Vector2(i * STEP - HALF, j * STEP - HALF).distance_to(c) - p[4])
				var k := 1.0 - smoothstep(0.0, f, dd)
				if k > 0.0:
					heights[j * N + i] = lerpf(heights[j * N + i], p[3], k)
	_bed_rail(rail_pts)


func _bed_rail(c: Curve3D) -> void:
	var len_m := c.get_baked_length()
	var n := int(len_m / 2.0)
	var pts := PackedVector3Array()
	for i in n:
		var p := c.sample_baked(len_m * i / n)
		p.y = h(p.x, p.z)
		pts.append(p)
	for pass_i in 3:
		var out := pts.duplicate()
		for i in n:
			var s := 0.0
			for k in range(-9, 10):
				s += pts[(i + k + n) % n].y
			out[i].y = s / 19.0
		pts = out
	rail = pts
	var weight := {}
	for p in pts:
		var ci := int((p.x + HALF) / STEP)
		var cj := int((p.z + HALF) / STEP)
		for j in range(cj - 4, cj + 6):
			for i in range(ci - 4, ci + 6):
				var d := Vector2(i * STEP - HALF - p.x, j * STEP - HALF - p.z).length()
				var k := 1.0 - smoothstep(3.0, 8.0, d)
				if k <= 0.0:
					continue
				var id := j * N + i
				if not weight.has(id) or weight[id][0] < k:
					weight[id] = [k, p.y]
	for id in weight:
		heights[id] = lerpf(heights[id], weight[id][1] - 0.05, weight[id][0])


## Ground height at a world position.
func h(x: float, z: float) -> float:
	var fx := clampf((x + HALF) / STEP, 0.0, N - 1.001)
	var fz := clampf((z + HALF) / STEP, 0.0, N - 1.001)
	var i := int(fx)
	var j := int(fz)
	fx -= i
	fz -= j
	var id := j * N + i
	var a := heights[id]
	var b := heights[id + 1]
	var c := heights[id + N]
	var d := heights[id + N + 1]
	# same triangle split as the mesh
	if fx + fz < 1.0:
		return a + (b - a) * fx + (c - a) * fz
	return d + (c - d) * (1.0 - fx) + (b - d) * (1.0 - fz)


func at(x: float, z: float, up := 0.0) -> Vector3:
	return Vector3(x, h(x, z) + up, z)


func normal(x: float, z: float) -> Vector3:
	return Vector3(h(x - 1.5, z) - h(x + 1.5, z), 3.0, h(x, z - 1.5) - h(x, z + 1.5)).normalized()


# ---- painting ----
func paint_begin() -> void:
	splat.resize(SPLAT * SPLAT * 4)


func paint_line(a: Vector2, b: Vector2, width: float, ch: int, strength := 1.0, soft := 1.6) -> void:
	var s := SPLAT / SIZE
	var m := width * 0.5 + soft
	var x0 := clampi(int((minf(a.x, b.x) - m + HALF) * s), 0, SPLAT - 1)
	var x1 := clampi(int((maxf(a.x, b.x) + m + HALF) * s) + 1, 0, SPLAT - 1)
	var y0 := clampi(int((minf(a.y, b.y) - m + HALF) * s), 0, SPLAT - 1)
	var y1 := clampi(int((maxf(a.y, b.y) + m + HALF) * s) + 1, 0, SPLAT - 1)
	var ab := b - a
	var l2 := maxf(ab.length_squared(), 0.0001)
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var p := Vector2((x + 0.5) / s - HALF, (y + 0.5) / s - HALF)
			var t := clampf((p - a).dot(ab) / l2, 0.0, 1.0)
			var d := p.distance_to(a + ab * t)
			var v := int(255.0 * strength * (1.0 - smoothstep(width * 0.5 - soft, width * 0.5 + soft, d)))
			var id := (y * SPLAT + x) * 4 + ch
			if v > splat[id]:
				splat[id] = v


func paint_rect(c: Vector2, hs: Vector2, rot: float, ch: int, strength: float, soft: float) -> void:
	var s := SPLAT / SIZE
	var m := hs.length() + soft
	var cs := cos(rot)
	var sn := sin(rot)
	for y in range(clampi(int((c.y - m + HALF) * s), 0, SPLAT - 1), clampi(int((c.y + m + HALF) * s) + 1, 0, SPLAT)):
		for x in range(clampi(int((c.x - m + HALF) * s), 0, SPLAT - 1), clampi(int((c.x + m + HALF) * s) + 1, 0, SPLAT)):
			var p := Vector2((x + 0.5) / s - HALF, (y + 0.5) / s - HALF) - c
			var q := Vector2(absf(p.x * cs - p.y * sn) - hs.x, absf(p.x * sn + p.y * cs) - hs.y)
			var d := Vector2(maxf(q.x, 0), maxf(q.y, 0)).length()
			var v := int(255.0 * strength * (1.0 - smoothstep(0.0, soft, d)))
			var id := (y * SPLAT + x) * 4 + ch
			if v > splat[id]:
				splat[id] = v


func splat_at(x: float, z: float, ch: int) -> float:
	var s := SPLAT / SIZE
	var i := clampi(int((x + HALF) * s), 0, SPLAT - 1)
	var j := clampi(int((z + HALF) * s), 0, SPLAT - 1)
	return splat[(j * SPLAT + i) * 4 + ch] / 255.0


func finish() -> void:
	var img := Image.create_from_data(SPLAT, SPLAT, false, Image.FORMAT_RGBA8, splat)
	img.generate_mipmaps()
	_splat_tex = ImageTexture.create_from_image(img)
	var mat := Mats.shader_mat("terrain", {"splat": _splat_tex, "snow_tex": Mats.tex("snow"), "cobble": Mats.tex("cobble"), "world_size": SIZE})
	var nrm := PackedVector3Array()
	nrm.resize(N * N)
	for j in N:
		for i in N:
			var l := heights[j * N + maxi(i - 1, 0)]
			var r := heights[j * N + mini(i + 1, N - 1)]
			var u := heights[maxi(j - 1, 0) * N + i]
			var d := heights[mini(j + 1, N - 1) * N + i]
			nrm[j * N + i] = Vector3(l - r, STEP * 2.0, u - d).normalized()
	var chunk := 40
	for cj in range(0, N - 1, chunk):
		for ci in range(0, N - 1, chunk):
			_chunk(ci, cj, chunk, nrm, mat)


func _chunk(ci: int, cj: int, n: int, nrm: PackedVector3Array, mat: Material) -> void:
	var v := PackedVector3Array()
	var nn := PackedVector3Array()
	var idx := PackedInt32Array()
	for j in n + 1:
		for i in n + 1:
			var id := (cj + j) * N + ci + i
			v.append(Vector3((ci + i) * STEP - HALF, heights[id], (cj + j) * STEP - HALF))
			nn.append(nrm[id])
	var w := n + 1
	for j in n:
		for i in n:
			var a := j * w + i
			idx.append_array([a, a + 1, a + w, a + 1, a + w + 1, a + w])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nn
	arr[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	am.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = 2  # hall lamps skip the snow outside
	add_child(mi)


## Small painted map of the world.
func map_image(px := 512) -> Image:
	var img := Image.create(px, px, false, Image.FORMAT_RGB8)
	var k := SIZE / px
	for y in px:
		for x in px:
			var wx := (x + 0.5) * k - HALF
			var wz := (y + 0.5) * k - HALF
			var n := normal(wx, wz)
			var lit := clampf(0.72 + n.x * -0.55 + n.z * -0.35, 0.35, 1.05)
			var c := Color(0.70, 0.80, 0.97).lerp(Color(0.97, 0.985, 1.0), clampf((lit - 0.45) * 1.7, 0.0, 1.0))
			c = c.lerp(Color(0.72, 0.52, 0.36), splat_at(wx, wz, 0) * 0.95)
			c = c.lerp(Color(0.62, 0.58, 0.72), splat_at(wx, wz, 1) * 0.9)
			c = c.lerp(Color(0.32, 0.27, 0.30), splat_at(wx, wz, 2) * 0.9)
			c = c.lerp(Color(0.16, 0.36, 0.33), splat_at(wx, wz, 3) * 0.75)
			img.set_pixel(x, y, c)
	return img
