class_name Sleigh
extends Node3D
## Santa's sleigh waits in the hangar. Climb in for a flight over the whole Pole.

var curve := Curve3D.new()
var length := 0.0
var at := 0.0
var speed := 0.0
var flying := false
var team: Array[Actor] = []
var body: Node3D
var aboard := false
var _t := 0.0
var _head := 0.0


func _ready() -> void:
	var k := Kit.new()
	var side := PackedVector2Array([Vector2(-1.9, 0.5), Vector2(1.5, 0.5), Vector2(2.2, 0.9), Vector2(2.45, 1.6), Vector2(1.9, 1.35), Vector2(1.0, 1.05), Vector2(0.1, 1.0), Vector2(-0.6, 1.25), Vector2(-1.3, 1.9), Vector2(-2.2, 2.15), Vector2(-2.35, 1.4)])
	k.xf = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO)
	for s in [-1.0, 1.0]:
		k.extrude("gloss", side, Vector3(0, 0, s * 0.85), 0.12, Kit.RED)
		for i in side.size():
			if i > 2:
				k.rod("gold", Vector3(side[i].x, side[i].y, s * 0.85), Vector3(side[(i + 1) % side.size()].x, side[(i + 1) % side.size()].y, s * 0.85), 0.07, Kit.GOLD)
		k.rod("gold", Vector3(-2.2, 0.12, s * 0.8), Vector3(2.0, 0.12, s * 0.8), 0.07, Kit.GOLD)
		k.rod("gold", Vector3(2.0, 0.12, s * 0.8), Vector3(2.7, 0.5, s * 0.8), 0.07, Kit.GOLD)
		k.rod("gold", Vector3(2.7, 0.5, s * 0.8), Vector3(2.6, 1.0, s * 0.8), 0.07, Kit.GOLD)
		for x in [-1.4, 0.0, 1.3]:
			k.rod("gold", Vector3(x, 0.12, s * 0.8), Vector3(x, 0.55, s * 0.8), 0.05, Kit.GOLD)
	k.box("gloss", Vector3(-0.1, 0.45, 0), Vector3(3.6, 0.12, 1.7), Color(0.45, 0.07, 0.11))
	k.box("gloss", Vector3(-1.95, 0.5, 0), Vector3(0.14, 1.5, 1.7), Kit.RED)
	k.box("gloss", Vector3(1.7, 0.5, 0), Vector3(0.14, 0.75, 1.7), Kit.RED)
	k.box("gloss", Vector3(-0.2, 0.55, 0), Vector3(0.8, 0.4, 1.55), Color(0.16, 0.38, 0.30))
	k.ball("gloss", Vector3(-1.35, 1.35, 0), Vector3(0.75, 0.95, 0.75), Color(0.50, 0.32, 0.20), 12, 8)
	k.gift(Vector3(-1.3, 2.05, 0.3), Vector3(0.45, 0.4, 0.45), Kit.GREEN, Kit.GOLD, 0.4)
	k.gift(Vector3(-1.35, 2.0, -0.35), Vector3(0.4, 0.5, 0.4), Color(0.3, 0.45, 0.85), Kit.GOLD, 0.9)
	body = k.commit(self, false)
	position = G.world.sleigh_at
	for i in 4:
		var a := Actor.new()
		add_child(a)
		a.setup("reindeer", 0.85)
		a.shadow = 0.0
		team.append(a)
	var p := G.world.sleigh_at
	var pts := [p, p + Vector3(0, 0.1, 30), p + Vector3(0, 7, 56), Vector3(-70, 26, 40), Vector3(-20, 34, 78), Vector3(50, 32, 70), Vector3(108, 38, 88), Vector3(165, 42, 40),
		Vector3(150, 40, -40), Vector3(80, 44, -110), Vector3(5, 62, -165), Vector3(-60, 48, -120), Vector3(-40, 38, -40), Vector3(24, 34, -4), Vector3(20, 32, 50), Vector3(-40, 30, 70), Vector3(-88, 20, 45), Vector3(-93, 8, 5), p + Vector3(0, 0.6, 36), p]
	for i in pts.size():
		var a: Vector3 = pts[maxi(0, i - 1)]
		var b: Vector3 = pts[mini(pts.size() - 1, i + 1)]
		var t := (b - a) / 6.0
		curve.add_point(pts[i], -t, t)
	length = curve.get_baked_length()
	_place(0.0)


func _place(dt: float) -> void:
	var p := curve.sample_baked(at, true)
	var q := curve.sample_baked(minf(at + 1.5, length), true)
	var d := q - p
	if at < 1.0 or at > length - 32.0 and d.z < 0.0:
		# parked facing out; on the way home it glides in and swings round
		d = Vector3(0, 0, 1) if at < 1.0 else d
	if d.length() < 0.05:
		d = -basis.z
	var want := Basis.looking_at(d.normalized(), Vector3.UP)
	basis = basis.orthonormalized().slerp(want, minf(1.0, dt * 4.0)) if dt > 0.0 else want
	position = p
	_t += dt * (1.0 + speed * 0.25)
	for i in team.size():
		var a := team[i]
		var row := i / 2
		a.position = Vector3(-0.85 if i % 2 == 0 else 0.85, 0.0, -4.0 - row * 2.7)
		var gp := global_transform * a.position
		if not flying:
			a.set_pose("idle" if (int(_t * 0.4) + i) % 3 != 0 else "graze")
		else:
			a.set_pose("run1" if int(_t * 1.3 + i * 0.5) % 2 == 0 else "run2")
		if gp.y < G.ground(gp.x, gp.z):
			a.position.y = G.ground(gp.x, gp.z) - gp.y
		a.face(-basis.z)
		a.draw_me(maxf(dt, 0.001), 0.0, absf(sin(_t * 2.0 + i)) * 0.15 if flying else 0.0)


func _physics_process(dt: float) -> void:
	if flying:
		var left := length - at
		var top := minf(27.0, 5.0 + at * 0.35)
		top = minf(top, 2.0 + sqrt(maxf(0.0, left)) * 2.2)
		speed = move_toward(speed, top, 9.0 * dt)
		at += speed * dt
		if fmod(_t, 2.0) < dt * 4.0 and G.dog.ride == self:
			G.sfx.play("jingle", 1.0, -12.0)
		if at >= length - 0.3:
			at = 0.0
			flying = false
			speed = 0.0
			basis = Basis.looking_at(Vector3(0, 0, 1))
			G.sfx.play_at("bell", position)
			if G.dog.ride == self:
				G.dog.dismount()
	if flying or position.distance_to(G.dog.position) < 60.0:
		_place(dt)


func can_board(p: Vector3) -> bool:
	return not flying and p.distance_to(position) < 5.5


func on_mount() -> void:
	flying = true
	at = 0.05
	G.sfx.play("jingle")
	G.ui.banner("Up, up and away!", "Press E to hop off whenever you like")
	_head = 0.0
	G.dog.yaw = PI - 1.05
	G.dog.pitch = 0.24


func on_dismount() -> void:
	pass


func drive(_dt: float, _s: Vector2, _q: bool, _l: bool) -> void:
	var h := atan2(-basis.z.x, -basis.z.z)
	G.dog.yaw += angle_difference(_head, h)
	_head = h


func seat(i: int) -> Vector3:
	return global_transform * Vector3(-0.42 if i == 0 else 0.42, 1.25, 0.15 if i == 0 else 0.35)


func bounce() -> float:
	return sin(_t * 0.8) * 0.03


func facing_side() -> float:
	return 1.0 if (-basis.z).dot(G.right) >= 0.0 else -1.0


func off_velocity() -> Vector3:
	return Vector3(0, 3.0, 0)


func off_offset() -> Vector3:
	return Vector3(0, 0.6, 0) + basis.x * 2.0


func cam_up() -> float:
	return 1.5


func cam_far() -> float:
	return 1.45
