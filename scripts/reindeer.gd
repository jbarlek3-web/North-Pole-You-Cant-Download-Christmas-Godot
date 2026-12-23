class_name Reindeer
extends Actor
## Grazes, wanders, bolts when you bark, and lets a friendly dog climb on.

var wild := false             # lives out on the trails instead of the meadow
var state := "graze"
var timer := 0.0
var goal := Vector2.ZERO
var vel := Vector3.ZERO
var mounted := false
var grounded := true
var dist := 0.0
var home := Vector2.ZERO
var idx := 0
var _seen := 0.0


func begin(i: int, at: Vector2, w: bool) -> void:
	idx = i
	wild = w
	home = at
	setup("reindeer", randf_range(0.88, 1.06))
	mesh.custom_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 6, 6))
	position = Vector3(at.x, G.ground(at.x, at.y), at.y)
	timer = randf_range(1.0, 8.0)


func hear_bark(p: Vector3) -> void:
	if mounted or p.distance_to(position) > 14.0:
		return
	state = "run"
	timer = randf_range(2.0, 3.5)
	var a := Vector2(position.x - p.x, position.z - p.z).normalized().rotated(randf_range(-0.6, 0.6))
	goal = Vector2(position.x, position.z) + a * 26.0
	hop(0.15)


func tick(dt: float, frame: int) -> void:
	if mounted:
		return
	var d := position.distance_to(G.dog.position)
	visible = d < 170.0
	if d > 70.0 and (frame + idx) % 4 != 0:
		_seen += dt
		return
	dt += _seen
	_seen = 0.0
	timer -= dt
	var sp := 0.0
	match state:
		"graze", "idle":
			if timer <= 0.0:
				if randf() < 0.55:
					state = "graze" if state == "idle" else "idle"
					timer = randf_range(3.0, 9.0)
				else:
					state = "walk"
					timer = 14.0
					goal = home + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * (14.0 if not wild else 22.0)
			if d < 5.0 and state == "graze":
				state = "idle"
				timer = 3.0
			if d < 6.0:
				face(G.dog.position - position)
		"walk": sp = 2.0
		"run": sp = 11.0
	if sp > 0.0:
		var here := Vector2(position.x, position.z)
		var to := goal - here
		if to.length() < 1.0 or timer <= 0.0:
			state = "graze"
			timer = randf_range(4.0, 12.0)
		var v := to.normalized() * sp
		position.x += v.x * dt
		position.z += v.y * dt
		dist += sp * dt
		face(Vector3(v.x, 0, v.y))
	_keep_home()
	var p := G.world.push_trees(position, 0.8)
	position.x = p.x
	position.z = p.z
	position.y = lerpf(position.y, G.ground(position.x, position.z), 0.4)
	_pose(sp)
	air = 0.0
	draw_me(dt, 0.0, absf(sin(dist * (0.9 if sp > 4.0 else 1.6))) * (0.16 if sp > 4.0 else 0.05) if sp > 0.0 else 0.0)


func _pose(sp: float) -> void:
	if sp > 5.0:
		set_pose("run1" if int(dist / 1.7) % 2 == 0 else "run2")
	elif sp > 0.3:
		set_pose("walk1" if int(dist / 0.75) % 2 == 0 else "walk2")
	else:
		set_pose("graze" if state == "graze" else "idle")


func _keep_home() -> void:
	var p := Vector2(position.x, position.z)
	if wild:
		if p.distance_to(home) > 60.0 and state != "walk":
			state = "walk"
			timer = 40.0
			goal = home
		return
	var o := p - World.MEADOW
	if o.length() < 26.0:  # inside the fence
		if o.length() > 19.0:
			o = o.limit_length(19.0)
			goal = World.MEADOW + o.rotated(1.2) * 0.4
		if o.x < -7.5 and absf(o.y + 3.0) < 9.0:
			o.x = -7.5
			goal = World.MEADOW
		for h in [Vector2(-6, -9), Vector2(8, -6), Vector2(-9, 7)]:
			var q: Vector2 = o - h
			if q.length() < 2.4:
				o = h + q.normalized() * 2.4
		position.x = World.MEADOW.x + o.x
		position.z = World.MEADOW.y + o.y
	elif state != "walk" and state != "run":  # someone rode it away: amble back
		if p.distance_to(home) > 70.0:
			home = p
			wild = true


# ---- carrying a dog
func on_mount() -> void:
	mounted = true
	visible = true
	vel = Vector3.ZERO
	G.sfx.play("bell")


func on_dismount() -> void:
	mounted = false
	state = "idle"
	timer = 6.0


func drive(dt: float, s: Vector2, quick: bool, leap: bool) -> void:
	var y := G.dog.yaw
	var dir := Vector3(-sin(y), 0, -cos(y)) * s.y + Vector3(cos(y), 0, -sin(y)) * s.x
	var want := dir * (19.0 if quick else 12.5)
	vel.x = move_toward(vel.x, want.x, 20.0 * dt)
	vel.z = move_toward(vel.z, want.z, 20.0 * dt)
	vel.y -= 22.0 * dt
	if leap and grounded:
		vel.y = 12.5
		grounded = false
		hop(0.15)
		G.sfx.play("bell", 1.2)
	var b := G.dog
	b.position = position
	b.velocity = vel
	b.move_and_slide()
	var before := position
	position = b.position
	var g := G.ground(position.x, position.z)
	var run := Vector2(position.x - before.x, position.z - before.z).length()
	if position.y < g + 0.3 and run > 0.001 and (g - G.ground(before.x, before.z)) / run > 1.4:
		position.x = before.x
		position.z = before.z
		vel.x = 0.0
		vel.z = 0.0
		g = G.ground(position.x, position.z)
	var r := Vector2(position.x, position.z).length()
	if r > 236.0:
		position.x *= 236.0 / r
		position.z *= 236.0 / r
	position = G.world.push_trees(position, 0.6)
	if G.train != null:
		position = G.train.push_out(position)
	vel.x = b.velocity.x
	vel.z = b.velocity.z
	vel.y = b.velocity.y
	var was := grounded
	grounded = b.is_on_floor()
	if position.y <= g or (was and vel.y <= 0.0 and position.y - g < 0.8):
		position.y = g
		if vel.y <= 0.0:
			vel.y = 0.0
			grounded = true
	air = 0.0 if grounded else position.y - g
	var sp := Vector2(vel.x, vel.z).length()
	dist += sp * dt
	face(Vector3(vel.x, 0, vel.z))
	state = "idle"
	if grounded:
		_pose(sp)
		if sp > 5.0 and fmod(dist, 3.4) < sp * dt:
			G.sfx.step(false)
	else:
		set_pose("run1")
	draw_me(dt, 0.0, bounce())


func bounce() -> float:
	var sp := Vector2(vel.x, vel.z).length()
	return absf(sin(dist * 0.9)) * 0.16 if sp > 4.0 and grounded else 0.0


func seat(_i: int) -> Vector3:
	# just behind the shoulders, a hair nearer the camera so the dog draws in front
	var to_cam := (G.cam.position - position)
	to_cam.y = 0.0
	return position + Vector3(0, 1.32 * grow, 0) - G.right * side * 0.28 + to_cam.normalized() * 0.12


func facing_side() -> float:
	return side


func off_velocity() -> Vector3:
	return Vector3(0, 5.0, 0)


func off_offset() -> Vector3:
	return Vector3(0, -0.6, 0) + G.right * 1.3


func cam_up() -> float:
	return 1.1


func cam_far() -> float:
	return 1.35
