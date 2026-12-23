class_name Train
extends Node3D
## The Peppermint Express: circles the whole Pole, stopping at the station.

const GAPS := [0.0, 5.6, 11.6, 17.8, 24.0]
var curve: Curve3D
var length := 0.0
var at := 0.0
var speed := 0.0
var wait := 6.0
var station := 0.0
var cars: Array[Node3D] = []
var _puff: CPUParticles3D
var _chug := 0.0
var _head := 0.0


func _ready() -> void:
	curve = G.world.rail_curve
	length = curve.get_baked_length()
	station = curve.get_closest_offset(Vector3(68, G.ground(68, 72), 72))
	at = station
	for i in 5:
		var k := Kit.new()
		match i:
			0: _loco(k)
			1: _tender(k)
			4: _caboose(k)
			_: _coach(k, i)
		cars.append(k.commit(self, false))
	_puff = CPUParticles3D.new()
	_puff.amount = 26
	_puff.lifetime = 2.6
	_puff.local_coords = false
	_puff.direction = Vector3.UP
	_puff.spread = 12.0
	_puff.initial_velocity_min = 2.0
	_puff.initial_velocity_max = 3.2
	_puff.gravity = Vector3(0, 0.5, 0)
	_puff.scale_amount_min = 0.7
	_puff.scale_amount_max = 1.2
	var c := Curve.new()
	c.add_point(Vector2(0, 0.35))
	c.add_point(Vector2(1, 1.0))
	c.max_value = 1.0
	_puff.scale_amount_curve = c
	var gr := Gradient.new()
	gr.set_color(0, Color(0.95, 0.95, 1.0, 0.65))
	gr.set_color(1, Color(0.9, 0.93, 1.0, 0.0))
	_puff.color_ramp = gr
	var q := QuadMesh.new()
	q.size = Vector2(2.4, 2.4)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = Mats.tex("glow")
	q.material = m
	_puff.mesh = q
	_puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_puff)
	_place()


func _wheels(k: Kit, zs: Array, r: float) -> void:
	for z in zs:
		for s in [-1.0, 1.0]:
			var b := Basis(Vector3.BACK, PI * 0.5)
			k.cyl("gloss", Vector3(s * 0.75 + 0.08, r + 0.22, z), r, r, 0.16, Kit.RED, 14, true, b)
			k.cyl("gold", Vector3(s * 0.75 + 0.1, r + 0.22, z), r * 0.35, r * 0.35, 0.2, Kit.GOLD, 8, true, b)


func _loco(k: Kit) -> void:
	_wheels(k, [-1.7, -0.6, 0.6], 0.55)
	_wheels(k, [1.8], 0.36)
	k.box("plain", Vector3(0, 0.75, 0), Vector3(1.5, 0.35, 5.0), Color(0.14, 0.17, 0.28))
	k.cyl("gloss", Vector3(0, 1.85, -0.9), 0.82, 0.82, 3.2, Color(0.10, 0.38, 0.28), 18, true, Basis(Vector3.RIGHT, PI * 0.5))
	for z in [-0.6, 0.6, 1.8]:
		k.cyl("gold", Vector3(0, 1.85, z), 0.86, 0.86, 0.12, Kit.GOLD, 18, true, Basis(Vector3.RIGHT, PI * 0.5))
	k.cyl("gold", Vector3(0, 1.85, 2.3), 0.7, 0.6, 0.1, Kit.GOLD, 18, true, Basis(Vector3.RIGHT, PI * 0.5))
	k.cyl("stripe", Vector3(0, 2.5, 1.7), 0.26, 0.32, 1.1, Kit.WHITE, 12)
	k.cyl("gold", Vector3(0, 3.55, 1.7), 0.5, 0.42, 0.2, Kit.GOLD, 12)
	k.ball("gold", Vector3(0, 2.7, 0.5), Vector3(0.36, 0.36, 0.36), Kit.GOLD, 10, 6)
	k.box("gloss", Vector3(0, 0.95, -1.75), Vector3(2.0, 2.3, 1.7), Kit.RED)
	k.box("gloss", Vector3(0, 3.2, -1.75), Vector3(2.4, 0.18, 2.1), Color(0.10, 0.38, 0.28))
	k.box("snow", Vector3(0, 3.36, -1.75), Vector3(2.3, 0.2, 2.0), Kit.SNOW)
	for s in [-1.0, 1.0]:
		k.window(Vector3(s, 2.0, -1.75), 0.9, 0.85, s * PI * 0.5, false, false)
	k.cyl("glow", Vector3(0, 2.75, 2.2), 0.24, 0.24, 0.25, Color(1.0, 0.9, 0.6), 12, true, Basis(Vector3.RIGHT, PI * 0.5))
	k.extrude("gloss", PackedVector2Array([Vector2(-0.9, 0.25), Vector2(0.9, 0.25), Vector2(0.65, 0.9), Vector2(-0.65, 0.9)]), Vector3(0, 0, 2.65), 0.35, Kit.RED)
	k.wreath(Vector3(0, 1.85, 2.45), 0.5)


func _tender(k: Kit) -> void:
	_wheels(k, [-1.0, 1.0], 0.4)
	k.box("gloss", Vector3(0, 0.75, 0), Vector3(1.8, 1.25, 3.6), Color(0.10, 0.38, 0.28))
	k.box("gold", Vector3(0, 1.9, 0), Vector3(1.9, 0.14, 3.7), Kit.GOLD)
	k.gift_pile(Vector3(0, 1.95, 0), 9, 0.75, 12)


func _coach(k: Kit, i: int) -> void:
	_wheels(k, [-1.7, 1.7], 0.4)
	var col := Kit.RED if i == 2 else Color(0.2, 0.36, 0.66)
	k.box("plain", Vector3(0, 0.75, 0), Vector3(1.7, 0.25, 5.4), Color(0.14, 0.17, 0.28))
	k.box("floor", Vector3(0, 0.98, 0), Vector3(2.0, 0.1, 5.3))
	# open sided so you can see who's aboard
	for s in [-1.0, 1.0]:
		k.box("gloss", Vector3(s * 0.98, 0.95, 0), Vector3(0.12, 0.62, 5.3), col)
		k.box("gold", Vector3(s * 0.98, 1.57, 0), Vector3(0.18, 0.09, 5.35), Kit.GOLD)
		k.box("gloss", Vector3(0, 0.95, s * 2.6), Vector3(2.0, 0.62, 0.12), col)
		for z in [-2.55, 2.55]:
			k.cyl("stripe", Vector3(s * 0.95, 1.6, z), 0.07, 0.07, 1.75, Kit.WHITE, 8)
	k.box("gloss", Vector3(0, 3.3, 0), Vector3(2.4, 0.14, 5.7), col)
	k.box("snow", Vector3(0, 3.44, 0), Vector3(2.3, 0.22, 5.6), Kit.SNOW)
	for z in [-1.5, 1.5]:
		k.box("floor", Vector3(0, 1.05, z), Vector3(1.7, 0.4, 0.6), Color(1.2, 1.0, 0.9))


func _caboose(k: Kit) -> void:
	_wheels(k, [-1.2, 1.2], 0.4)
	k.box("gloss", Vector3(0, 0.75, 0), Vector3(1.9, 2.2, 3.8), Kit.RED)
	k.box("gold", Vector3(0, 1.2, 0), Vector3(1.96, 0.12, 3.86), Kit.GOLD)
	k.box("gloss", Vector3(0, 2.95, 0), Vector3(2.4, 0.16, 4.6), Color(0.10, 0.38, 0.28))
	k.box("snow", Vector3(0, 3.1, 0), Vector3(2.3, 0.2, 4.5), Kit.SNOW)
	for s in [-1.0, 1.0]:
		k.window(Vector3(s * 0.95, 1.65, -0.8), 0.9, 0.85, s * PI * 0.5, false, false)
		k.window(Vector3(s * 0.95, 1.65, 0.8), 0.9, 0.85, s * PI * 0.5, false, false)
	k.wreath(Vector3(0, 1.9, -2.0), 0.45)


func _sample(o: float) -> Transform3D:
	var p := curve.sample_baked(fposmod(o, length), true)
	var q := curve.sample_baked(fposmod(o + 0.8, length), true)
	return Transform3D(Basis.looking_at(p - q, Vector3.UP), p)


func _place() -> void:
	for i in cars.size():
		cars[i].transform = _sample(at - GAPS[i])
	_puff.position = cars[0].transform * Vector3(0, 3.9, 1.7)


func _physics_process(dt: float) -> void:
	var gap := fposmod(station - at, length)
	var top := 9.0
	if wait > 0.0:
		wait -= dt
		speed = 0.0
		if wait <= 0.0:
			G.sfx.play_at("whistle", cars[0].position, 1.0, 4.0)
			at += 0.6
	else:
		if gap < 40.0 and gap > 0.05:
			top = maxf(0.5, sqrt(gap) * 1.42)
		speed = move_toward(speed, top, 2.0 * dt) if speed < top else top
		at = fposmod(at + speed * dt, length)
		if gap < 0.12 or (gap < 1.0 and speed * dt >= gap):
			at = station
			wait = 11.0
			G.sfx.play_at("bell", cars[0].position)
	_puff.speed_scale = 0.5 + speed * 0.1
	_place()
	_chug += speed * dt
	if _chug > 2.6:
		_chug = 0.0
		G.sfx.play_at("chug", cars[0].position, 1.0, -4.0)


func nearest(p: Vector3) -> float:
	var b := 1e9
	for c in cars:
		b = minf(b, c.position.distance_to(p))
	return b


func blocks(p: Vector3) -> bool:
	if absf(p.x - cars[0].position.x) > 34.0 or absf(p.z - cars[0].position.z) > 34.0 or speed < 0.1:
		return false
	var d := nearest(p)
	var ahead := cars[0].transform * Vector3(0, 0, 9.0)
	return d < 6.5 and d > 2.4 or ahead.distance_to(p) < 6.0 and ahead.distance_to(p) > 2.4


func push_out(p: Vector3) -> Vector3:
	for c in cars:
		if c.position.distance_squared_to(p) > 30.0:
			continue
		var q := c.transform.affine_inverse() * p
		if absf(q.z) < 3.0 and absf(q.x) < 1.6 and q.y < 3.0 and q.y > -1.0:
			q.x = 1.6 if q.x >= 0.0 else -1.6
			return c.transform * q
	return p


func can_board(p: Vector3) -> bool:
	for i in [2, 3]:
		if cars[i].position.distance_to(p) < 4.6:
			return speed < 5.0
	return false


func on_mount() -> void:
	_head = _heading()
	G.dog.yaw = _head + PI * 0.5 + (PI if cars[2].basis.x.dot(-cars[2].position) < 0.0 else 0.0) + 0.3
	G.dog.pitch = 0.10
	G.sfx.play("whistle", 1.0, -6.0)


func on_dismount() -> void:
	pass


func _heading() -> float:
	var z := cars[2].basis.z
	return atan2(z.x, z.z)


func drive(_dt: float, _s: Vector2, _q: bool, _l: bool) -> void:
	var h := _heading()
	G.dog.yaw += angle_difference(_head, h)  # the view turns with the track
	_head = h


func seat(i: int) -> Vector3:
	return cars[2].transform * Vector3(0, 1.45, -1.5 if i == 0 else 1.5)


func bounce() -> float:
	return absf(sin(at * 1.3)) * 0.03


func facing_side() -> float:
	return 1.0 if cars[2].basis.z.dot(G.right) >= 0.0 else -1.0


func off_velocity() -> Vector3:
	return Vector3(0, 4.0, 0)


func off_offset() -> Vector3:
	# hop off towards the village side
	return cars[2].basis.x * (2.6 if cars[2].basis.x.dot(-cars[2].position) > 0.0 else -2.6)


func cam_up() -> float:
	return 1.4


func cam_far() -> float:
	return 1.05
