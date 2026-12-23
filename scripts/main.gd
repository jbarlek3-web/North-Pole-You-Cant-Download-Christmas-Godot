extends Node3D
## Keeley & Sniper's North Pole: an open world to wander. No goals, just a place that's alive.

const SONGS := ["hey-hey", "final-chorus", "elves-double-pay", "santa-calls", "teddy-taxes"]
var frame := 0
var shadows: MultiMesh
var snow: MultiMeshInstance3D
var cargo: Array = []
var band: AudioStreamPlayer3D
var tavern: AudioStreamPlayer3D
var theme: AudioStreamPlayer
var music := true
var song := 0
var act_now := Callable()
var _scan := 0.0
var _turn := 0.0
var testing := false


func _ready() -> void:
	randomize()
	G.day = Day.new()
	add_child(G.day)
	G.world = World.new()
	add_child(G.world)
	G.world.build()
	G.land = G.world.land
	G.cam = Camera3D.new()
	G.cam.fov = 55.0
	G.cam.near = 0.12
	G.cam.far = 620.0
	add_child(G.cam)
	G.cam.current = true
	G.sfx = Sfx.new()
	add_child(G.sfx)
	G.ui = Hud.new()
	add_child(G.ui)
	G.train = Train.new()
	add_child(G.train)
	G.dog = Dog.new()
	G.dog.position = G.land.at(3.0, 31.0, 0.0)
	add_child(G.dog)
	G.pal = Companion.new()
	G.pal.position = G.land.at(5.0, 32.0, 0.0)
	add_child(G.pal)
	G.sleigh = Sleigh.new()
	add_child(G.sleigh)
	_people()
	_belts()
	_make_shadows()
	_make_snow()
	_make_music()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			testing = true
			var t: Node = load("res://scripts/testing.gd").new()
			add_child(t)
			t.run(self, a)
			return


func _people() -> void:
	var web := OS.has_feature("web")
	var elves := 46 if web else 64
	var bots := 16 if web else 24
	var jobs := ["maker", "carrier", "villager", "villager", "maker", "villager", "carrier", "skater"]
	for i in elves:
		var n := Npc.new()
		add_child(n)
		G.npcs.append(n)
		n.begin(i, "elf", jobs[i % jobs.size()])
	for i in bots:
		var n := Npc.new()
		add_child(n)
		G.npcs.append(n)
		n.begin(elves + i, "robot", "robot" if i % 5 < 2 else "patrol")
	var s := Npc.new()
	add_child(s)
	G.npcs.append(s)
	s.begin(elves + bots, "santa", "santa")
	for i in 15:
		var r := Reindeer.new()
		add_child(r)
		G.deer.append(r)
		if i < 10:
			r.begin(i, World.MEADOW + Vector2(randf_range(-5, 14), randf_range(-13, 13)), false)
		else:
			r.begin(i, [Vector2(30, 42), Vector2(-50, 60), Vector2(130, 40), Vector2(20, -118), Vector2(-130, -40)][i - 10], true)


func _belts() -> void:
	var mats := {}
	for b in G.world.belts:
		var l: float = b.a.distance_to(b.b)
		var n := int(l / 2.6)
		for i in n:
			var name_: String = b.items[i % b.items.size()]
			if not mats.has(name_):
				var t := Actor.tex(name_)
				var m := ShaderMaterial.new()
				m.shader = load("res://shaders/sprite.gdshader")
				var h := 0.85
				m.set_shader_parameter("tex", t)
				m.set_shader_parameter("texsize", Vector2(t.get_width(), t.get_height()))
				m.set_shader_parameter("size", Vector2(h * t.get_width() / t.get_height(), h))
				m.set_shader_parameter("indoor", 1.0)
				mats[name_] = m
			var mi := MeshInstance3D.new()
			mi.mesh = Actor.quad()
			mi.material_override = mats[name_]
			mi.custom_aabb = AABB(Vector3(-1, -1, -1), Vector3(2, 3, 2))
			mi.visibility_range_end = 60.0
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
			cargo.append([mi, b, float(i) / n])


func _make_shadows() -> void:
	shadows = MultiMesh.new()
	shadows.transform_format = MultiMesh.TRANSFORM_3D
	var q := QuadMesh.new()
	q.orientation = PlaneMesh.FACE_Y
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.07, 0.09, 0.26, 0.62)
	m.albedo_texture = Mats.tex("blob")
	m.render_priority = 1
	q.material = m
	shadows.mesh = q
	shadows.instance_count = 130
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = shadows
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-280, -20, -280), Vector3(560, 120, 560))
	add_child(mi)


func _make_snow() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var q := QuadMesh.new()
	q.material = Mats.shader_mat("snowfall", {"tex": Mats.tex("flake"), "amount": 0.8})
	mm.mesh = q
	mm.instance_count = 500 if OS.has_feature("web") else 850
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(randf() * 44.0, randf() * 22.0, randf() * 44.0)))
	snow = MultiMeshInstance3D.new()
	snow.multimesh = mm
	snow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	snow.custom_aabb = AABB(Vector3(-600, -100, -600), Vector3(1200, 400, 1200))
	add_child(snow)


func _song(n: String, loop := false) -> AudioStream:
	var s: AudioStreamMP3 = load("res://assets/music/%s.mp3" % n)
	s.loop = loop
	return s


func _make_music() -> void:
	theme = AudioStreamPlayer.new()
	theme.volume_db = -9.0
	add_child(theme)
	theme.stream = _song("chorus", true)
	band = AudioStreamPlayer3D.new()
	tavern = AudioStreamPlayer3D.new()
	for p in [band, tavern]:
		add_child(p)
		p.unit_size = 9.0
		p.max_distance = 75.0
		p.attenuation_filter_cutoff_hz = 9000.0
		p.volume_db = 1.0
	band.position = G.world.music_spots[1][0] if G.world.music_spots[1][1] == "hey-hey" else G.world.music_spots[0][0]
	tavern.position = G.world.music_spots[0][0] if G.world.music_spots[0][1] == "santa-calls" else G.world.music_spots[1][0]
	tavern.max_distance = 34.0
	tavern.unit_size = 5.0
	band.finished.connect(_next_song)
	if not OS.has_feature("web"):
		theme.play()


func _next_song() -> void:
	song = (song + 1) % SONGS.size()
	band.stream = _song(SONGS[song])
	if music:
		band.play()


func start(who: String) -> void:
	if G.ui.title == null:
		return
	if who != G.dog.who:
		_swap()
	G.ui.close_title()
	G.dog.control = true
	G.dog.act.hop(0.3)
	G.sfx.play("select")
	G.sfx.wind.play()
	if not G.ui.touch:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var tw := create_tween()
	tw.tween_property(theme, "volume_db", -50.0, 3.0)
	tw.tween_callback(theme.stop)
	band.stream = _song(SONGS[song])
	band.play()
	tavern.stream = _song("teddy-taxes", true)
	tavern.play()


func _swap() -> void:
	var a := G.dog.who
	G.dog.become(G.pal.who)
	G.pal.become(a)


func press(n: String) -> void:
	if G.ui.title != null:
		return
	match n:
		"jump": G.dog.jump()
		"bark": G.dog.bark()
		"bow": G.dog.bow()
		"act":
			if G.dog.ride != null:
				G.dog.dismount()
			elif act_now.is_valid():
				act_now.call()
		"swap":
			_swap()
			G.sfx.play("select")
		"map": G.ui.toggle_map()
		"time":
			G.day.skip_ahead()
			G.sfx.play("bell")
		"music":
			music = not music
			band.stream_paused = not music
			tavern.stream_paused = not music
			if music and not band.playing:
				band.play()
			G.ui.banner("Music on" if music else "Music off", "")
		"help": G.ui.toggle_help()


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		G.ui.touch_event(e)
		return
	if G.ui.title != null:
		return
	if e is InputEventMouseMotion and not G.ui.touch:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or e.button_mask != 0:
			G.dog.orbit(e.relative * 0.0036)
	elif e is InputEventMouseButton and e.pressed and not G.ui.touch:
		match e.button_index:
			MOUSE_BUTTON_WHEEL_UP: G.dog.zoom = maxf(4.0, G.dog.zoom - 0.8)
			MOUSE_BUTTON_WHEEL_DOWN: G.dog.zoom = minf(18.0, G.dog.zoom + 0.8)
			MOUSE_BUTTON_LEFT:
				if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
					Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
				else:
					press("bark")
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_SPACE: press("jump")
			KEY_F: press("bark")
			KEY_C: press("bow")
			KEY_E: press("act")
			KEY_TAB: press("swap")
			KEY_M: press("map")
			KEY_N: press("music")
			KEY_T: press("time")
			KEY_H: press("help")
			KEY_F11:
				var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
			KEY_ESCAPE:
				if G.ui._map.visible:
					G.ui.toggle_map()
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_A: press("jump")
			JOY_BUTTON_X: press("bark")
			JOY_BUTTON_B: press("act")
			JOY_BUTTON_Y: press("swap")
			JOY_BUTTON_BACK: press("map")
			JOY_BUTTON_START: press("time")


func _process(dt: float) -> void:
	frame += 1
	for n in G.npcs:
		n.tick(dt, frame)
	for r in G.deer:
		r.tick(dt, frame)
	for g in G.world.gears:
		var m: Node3D = g[0]
		if m.position.distance_squared_to(G.cam.position) < 6400.0:
			m.rotate_object_local(Vector3.BACK, g[1] * dt)
	var t := Time.get_ticks_msec() * 0.001
	for c in cargo:
		var b: Dictionary = c[1]
		if b.a.distance_squared_to(G.cam.position) < 3600.0:
			var f := fposmod(c[2] + t * 0.05, 1.0)
			c[0].position = b.a.lerp(b.b, f)
	if G.ui.title != null and not testing:
		_turn += dt * 0.045
		var c := Vector3(sin(_turn + 0.4) * 40.0, 0, 8.0 + cos(_turn + 0.4) * 40.0)
		c.y = G.ground(c.x, c.z) + 13.0
		G.cam.position = c
		G.cam.look_at(Vector3(0, 11.0, -4))
		G.right = G.cam.basis.x
	elif not testing or G.dog.control:
		G.dog.update_camera(dt)
		_scan -= dt
		if _scan <= 0.0:
			_scan = 0.12
			_look_around()
	_place_shadows()
	if not testing and get_window().has_focus():
		_ease_off(dt)


var _slow := 0.0
var _ticks := 0


## Slower machines draw the 3D view a little smaller to stay smooth.
func _ease_off(dt: float) -> void:
	_slow += dt
	_ticks += 1
	if _slow < 3.0:
		return
	var vp := get_viewport()
	if frame > 300 and _slow / _ticks > 0.0195 and vp.scaling_3d_scale > 0.62:
		vp.scaling_3d_scale -= 0.12
	_slow = 0.0
	_ticks = 0


func _place_shadows() -> void:
	var i := 0
	for a in Actor.all:
		if i >= shadows.instance_count:
			break
		if a.shadow <= 0.0 or a.air > 12.0 or not a.is_visible_in_tree():
			continue
		var p := a.global_position
		if p.distance_squared_to(G.cam.position) > 5000.0:
			continue
		p.y += 0.05 - a.air
		var s := a.shadow * 2.7 * (1.0 - minf(0.6, a.air * 0.12))
		var up := G.land.normal(p.x, p.z)
		var x := up.cross(Vector3.BACK).normalized()
		shadows.set_instance_transform(i, Transform3D(Basis(x * s, up, x.cross(up) * s * 0.62), p))
		i += 1
	shadows.visible_instance_count = i


func _look_around() -> void:
	var p := G.dog.position
	var here := Vector2(p.x, p.z)
	snow.visible = not G.world.is_indoor(G.cam.position)
	if G.dog.ride == null or not G.dog.ride is Sleigh:
		for q in G.world.places:
			if here.distance_to(q.c) < q.r:
				G.ui.enter(q)
				break
	act_now = Callable()
	var text := ""
	if G.dog.ride != null:
		G.ui.prompt("Hop off")
		return
	if G.sleigh.can_board(p):
		text = "Climb into the sleigh"
		act_now = func() -> void: G.dog.mount(G.sleigh)
	elif G.train.can_board(p):
		text = "Hop on the Peppermint Express"
		act_now = func() -> void: G.dog.mount(G.train)
	else:
		var best := 3.4
		for r in G.deer:
			var d := r.position.distance_to(p)
			if d < best:
				best = d
				text = "Ride the reindeer"
				act_now = func() -> void: G.dog.mount(r)
		best = minf(best, 2.9)
		for n in G.npcs:
			if not n.visible:
				continue
			var d := n.position.distance_to(p)
			if d < best:
				best = d
				text = "Talk to Santa" if n.kind == "santa" else ("Sniff the robot" if n.kind == "robot" else "Say hello")
				act_now = func() -> void: G.ui.say(n, n.greet(), 3.6)
	G.ui.prompt(text)
