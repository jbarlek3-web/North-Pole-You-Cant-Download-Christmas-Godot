class_name Dog
extends CharacterBody3D
## The dog you are playing. Runs, jumps, slides on ice, rides reindeer, the train and Santa's sleigh.

const GRAV := 25.0
var who := "keeley"
var act: Actor
var yaw := 0.35
var pitch := 0.30
var zoom := 8.5
var ride: Node3D = null          # Reindeer, Train or Sleigh
var grounded := true
var coyote := 0.0
var want_jump := 0.0
var bark_t := 0.0
var bow_t := 0.0
var idle_t := 0.0
var spin := 0.0
var dist_run := 0.0
var float_down := false
var control := false
var inside := false
var auto := Vector2.ZERO         # scripted movement for tests
var trail: PackedVector3Array = []
var _cam_d := 8.5
var _look := Vector3.ZERO
var _step_n := 0
var _jump_y := 0.0


func _ready() -> void:
	var c := CollisionShape3D.new()
	var s := CapsuleShape3D.new()
	s.radius = 0.42
	s.height = 1.1
	c.shape = s
	c.position.y = 0.58
	add_child(c)
	floor_snap_length = 0.25
	floor_max_angle = 0.9
	collision_layer = 2
	collision_mask = 1
	act = DogActor.new()
	add_child(act)
	act.setup(who)
	_look = position + Vector3(0, 1.1, 0)


func become(n: String) -> void:
	who = n
	act.queue_free()
	act = DogActor.new()
	add_child(act)
	act.setup(who)
	act.hop(0.3)


func stick() -> Vector2:
	if auto != Vector2.ZERO:
		return auto
	if not control or G.ui.blocking():
		return Vector2.ZERO
	var v := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP): v.y += 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN): v.y -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT): v.x += 1.0
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT): v.x -= 1.0
	var j := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), -Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	if j.length() > 0.2:
		v += j
	v += G.ui.touch_move
	return v.limit_length(1.0)


func fast() -> bool:
	return Input.is_physical_key_pressed(KEY_SHIFT) or Input.is_joy_button_pressed(0, JOY_BUTTON_LEFT_STICK) or G.ui.touch_move.length() > 0.97


func jump() -> void:
	want_jump = 0.14


func bark() -> void:
	if bark_t > 0.0:
		return
	bark_t = 0.45
	bow_t = 0.0
	idle_t = 0.0
	act.hop(0.12)
	G.sfx.play("bark", 0.82 if who == "sniper" else 1.12)
	G.ui.woof(self)
	for n in G.npcs:
		n.hear_bark(position)
	for d in G.deer:
		d.hear_bark(position)
	G.pal.answer()


func bow() -> void:
	bow_t = 0.0 if bow_t > 0.0 else 60.0


func _physics_process(dt: float) -> void:
	_camera_keys(dt)
	want_jump = maxf(0.0, want_jump - dt)
	bark_t = maxf(0.0, bark_t - dt)
	if ride != null:
		_ride(dt)
		return
	var s := stick()
	var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
	var rgt := Vector3(cos(yaw), 0, -sin(yaw))
	var dir := fwd * s.y + rgt * s.x
	var ice := grounded and G.flat(position).distance_to(World.LAKE) < World.LAKE_R - 1.0
	var top := (12.5 if fast() else 7.6) * (1.06 if who == "sniper" else 1.0)
	var want := dir * top
	var rate := 34.0 if grounded else 15.0
	if ice:
		rate = 6.0
	if s != Vector2.ZERO:
		bow_t = 0.0
	velocity.x = move_toward(velocity.x, want.x, rate * dt)
	velocity.z = move_toward(velocity.z, want.z, rate * dt)
	velocity.y -= GRAV * (1.25 if velocity.y < 0.0 else 1.0) * dt
	if float_down:
		velocity.y = maxf(velocity.y, -5.0)
	coyote = 0.12 if grounded else maxf(0.0, coyote - dt)
	if want_jump > 0.0 and coyote > 0.0:
		want_jump = 0.0
		coyote = 0.0
		grounded = false
		bow_t = 0.0
		velocity.y = 9.8 if who == "keeley" else 9.0
		act.hop(0.22)
		G.sfx.play("jump", 1.1 if who == "keeley" else 0.9)
	var before := position
	move_and_slide()
	# steep mountains and the edge of the world push back
	var g := G.ground(position.x, position.z)
	var run := Vector2(position.x - before.x, position.z - before.z).length()
	if position.y < g + 0.3 and run > 0.001 and (g - G.ground(before.x, before.z)) / run > 1.25:
		position.x = before.x
		position.z = before.z
		g = G.ground(before.x, before.z)
	var r := Vector2(position.x, position.z).length()
	if r > 236.0:
		position.x *= 236.0 / r
		position.z *= 236.0 / r
	position = G.world.push_trees(position, 0.35)
	if G.train != null:
		position = G.train.push_out(position)
	g = G.ground(position.x, position.z)
	inside = G.world.is_indoor(position)
	if inside:
		g += 0.08
	var was := grounded
	grounded = is_on_floor()
	if position.y <= g or (was and velocity.y <= 0.0 and position.y - g < 0.45 and not is_on_floor()):
		position.y = g
		velocity.y = minf(velocity.y, 0.0) if velocity.y < 0.0 else velocity.y
		if velocity.y <= 0.0:
			velocity.y = 0.0
			grounded = true
	if grounded:
		if not was and _jump_y - position.y > 0.8:
			act.hop(-0.16)
			G.sfx.play("land", 1.0, -8.0)
		_jump_y = position.y
		float_down = false
	else:
		_jump_y = maxf(_jump_y, position.y)
	_animate(dt, s != Vector2.ZERO, ice, g)
	_leave_trail()


func _animate(dt: float, moving: bool, ice: bool, g: float) -> void:
	var sp := Vector2(velocity.x, velocity.z).length()
	(act as DogActor).speed = sp
	act.air = maxf(0.0, position.y - g) if not is_on_floor() else 0.0
	if sp > 0.6:
		act.face(Vector3(velocity.x, 0, velocity.z))
		idle_t = 0.0
	else:
		idle_t += dt
	var lift := 0.0
	var lean := 0.0
	if bark_t > 0.0:
		act.set_pose("bark")
	elif not grounded:
		act.set_pose("jump")
		lean = clampf(-velocity.y * 0.022, -0.25, 0.25)
	elif bow_t > 0.0:
		bow_t -= dt
		act.set_pose("bow")
		lift = absf(sin(Time.get_ticks_msec() * 0.008)) * 0.04
	elif sp > 0.8 and (moving or not ice):
		dist_run += sp * dt
		var f := int(dist_run / (0.62 if sp < 9.5 else 0.85)) % 4
		act.set_pose(["run1", "run2", "run3", "run2"][f])
		lift = absf(sin(dist_run * 2.4)) * 0.07
		lean = 0.05 if sp > 9.5 else 0.0
		var n := int(dist_run / 0.9)
		if n != _step_n:
			_step_n = n
			G.sfx.step(inside)
			G.ui.fx_step(position, Vector3(velocity.x, 0, velocity.z), inside or ice or G.land.splat_at(position.x, position.z, 1) > 0.5)
	elif sp > 0.8:
		act.set_pose("bow")
	elif idle_t > 7.0:
		act.set_pose("sit")
	else:
		act.set_pose("idle")
	act.set_indoor(inside)
	act.draw_me(dt, 0.0, lift, lean)


func _leave_trail() -> void:
	if trail.is_empty() or trail[trail.size() - 1].distance_to(position) > 0.5:
		trail.append(position)
		if trail.size() > 90:
			trail.remove_at(0)


# ------------------------------------------------------------ riding
func mount(r: Node3D) -> void:
	ride = r
	velocity = Vector3.ZERO
	bow_t = 0.0
	act.hop(0.2)
	G.sfx.play("jump")
	r.on_mount()


func dismount() -> void:
	var r := ride
	ride = null
	velocity = r.off_velocity()
	position += r.off_offset()
	float_down = r is Sleigh
	grounded = false
	act.air = 0.0
	trail.clear()
	r.on_dismount()
	G.sfx.play("jump", 0.9)


func _ride(dt: float) -> void:
	ride.drive(dt, stick(), fast(), want_jump > 0.0)
	if want_jump > 0.0 and ride is Reindeer:
		want_jump = 0.0
	position = ride.seat(0)
	inside = false
	act.air = 99.0
	act.set_indoor(false)
	act.side = ride.facing_side()
	act.turn = 1.0
	act.set_pose("bark" if bark_t > 0.0 else "sit" if not ride is Reindeer else "idle")
	act.draw_me(dt, 0.0, ride.bounce(), 0.0)
	_leave_trail()


# ------------------------------------------------------------ camera
func _camera_keys(dt: float) -> void:
	if not control or G.ui.blocking():
		return
	if Input.is_physical_key_pressed(KEY_Q): yaw += 2.0 * dt
	if Input.is_physical_key_pressed(KEY_R): yaw -= 2.0 * dt
	var j := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if j.length() > 0.2:
		yaw -= j.x * 2.6 * dt
		pitch = clampf(pitch + j.y * 1.6 * dt, -0.15, 1.2)
	# the view swings gently with you when you run across the screen
	var s := stick()
	if ride == null or ride is Reindeer:
		yaw -= s.x * absf(s.x) * 0.55 * dt


func orbit(rel: Vector2) -> void:
	yaw -= rel.x
	pitch = clampf(pitch + rel.y, -0.15, 1.2)


func update_camera(dt: float) -> void:
	var up := 1.25
	var far := zoom
	if ride != null:
		up = ride.cam_up()
		far = zoom * ride.cam_far()
	var t := position + Vector3(0, up, 0)
	if _look.distance_to(t) > 25.0:
		_look = t
	_look.x = lerpf(_look.x, t.x, 1.0 - exp(-dt * 16.0))
	_look.z = lerpf(_look.z, t.z, 1.0 - exp(-dt * 16.0))
	_look.y = lerpf(_look.y, t.y, 1.0 - exp(-dt * (7.0 if grounded or ride != null else 4.0)))
	if inside:
		far = minf(far, 7.0)
	var out := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	var hit_d := far
	var q := PhysicsRayQueryParameters3D.create(_look, _look + out * (far + 0.4), 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		hit_d = maxf(1.6, _look.distance_to(hit.position) - 0.4)
	_cam_d = minf(hit_d, lerpf(_cam_d, hit_d, 1.0 - exp(-dt * 5.0))) if hit_d < _cam_d else lerpf(_cam_d, hit_d, 1.0 - exp(-dt * 3.0))
	var p := _look + out * _cam_d
	p.y = maxf(p.y, G.ground(p.x, p.z) + 0.45)
	G.cam.position = p
	G.cam.look_at(_look + Vector3(0, 0.25, 0))
	G.right = G.cam.basis.x
	RenderingServer.global_shader_parameter_set("player_pos", position + Vector3(0, 0.8, 0))
