extends Node
## Developer checks:  -- --shots=<dir>   -- --perf   -- --autotest

var m: Node
var fails := 0


func run(main: Node, arg: String) -> void:
	m = main
	if arg.begins_with("--shots="):
		_shots(arg.substr(8))
	elif arg.begins_with("--play="):
		_play(arg.substr(7))
	elif arg == "--perf":
		_perf()
	elif arg == "--cost":
		_cost()
	elif arg == "--autotest":
		_auto()


func _snap(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(path, 0.88)


func _shots(dir: String) -> void:
	G.day.running = false
	G.ui.visible = false
	var L := G.land
	var list := [
		["plaza_dusk", 17.6, Vector2(9, 34), 5.0, Vector2(0, -40), 9.0],
		["workshop_night", 21.0, Vector2(6, -14), 3.0, Vector2(0, -50), 9.0],
		["ws_inside", 11.0, Vector2(2, -37), 4.0, Vector2(0, -62), 4.0],
		["factory", 17.0, Vector2(80, -52), 4.0, Vector2(112, -62), 6.0],
		["fac_inside", 12.0, Vector2(102, -62), 3.4, Vector2(125, -62), 3.0],
		["tavern_in", 21.0, Vector2(51.5, 12), 3.2, Vector2(66, 12), 1.5],
		["hangar", 16.0, Vector2(-86, -40), 4.0, Vector2(-92, -82), 6.0],
		["meadow", 10.0, Vector2(-74, 38), 4.0, Vector2(-104, 50), 1.0],
		["cabin", 18.6, Vector2(-51, 105), 3.5, Vector2(-64, 118), 3.0],
		["lake", 12.0, Vector2(82, 82), 6.0, Vector2(114, 108), 0.0],
		["candy", 18.8, Vector2(10, 92), 4.0, Vector2(18, 114), 2.0],
		["station", 9.0, Vector2(48, 56), 3.5, Vector2(66, 70), 2.0],
		["street", 18.2, Vector2(-20, 6), 3.0, Vector2(-58, 20), 2.0],
		["view", 17.3, Vector2(8, -132), 9.0, Vector2(0, 0), 0.0],
		["overview", 12.0, Vector2(-60, 150), 90.0, Vector2(10, -20), 0.0]]
	for s in list:
		G.day.hour = s[1]
		G.cam.position = L.at(s[2].x, s[2].y, s[3])
		G.cam.look_at(L.at(s[4].x, s[4].y, s[5]))
		G.right = G.cam.basis.x
		G.dog.position = L.at(s[2].x, s[2].y)
		RenderingServer.global_shader_parameter_set("player_pos", G.cam.position)
		for i in 14: await get_tree().process_frame
		await _snap(dir + "/" + s[0] + ".jpg")
	get_tree().quit()


func _go(who := "keeley") -> void:
	m.testing = false
	m.start(who)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _put(x: float, z: float) -> void:
	G.dog.position = G.land.at(x, z, 0.1)
	G.dog.velocity = Vector3.ZERO
	G.dog.trail.clear()
	G.pal.position = G.dog.position + Vector3(1.4, 0, 1.2)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


## What a player really sees.
func _play(dir: String) -> void:
	m.testing = false
	for i in 30: await get_tree().process_frame
	await _snap(dir + "/p0_title.jpg")
	_go()
	G.day.running = false
	await _wait(1.5)
	await _snap(dir + "/p1_start.jpg")
	G.dog.auto = Vector2(0.75, 0.65)
	await _wait(1.2)
	await _snap(dir + "/p2_run.jpg")
	G.dog.jump()
	await _wait(0.28)
	await _snap(dir + "/p3_jump.jpg")
	G.dog.auto = Vector2.ZERO
	_put(-11.0, 17.0)
	G.dog.yaw = 0.9
	await _wait(2.0)
	for n in G.npcs:
		if n.position.distance_to(G.dog.position) < 7.0 and n.visible:
			G.ui.say(n, n.greet(), 5.0)
	await _wait(0.4)
	await _snap(dir + "/p4_talk.jpg")
	G.day.hour = 10.0
	_put(-92.0, 44.0)
	var r: Reindeer = G.deer[0]
	r.position = G.land.at(-93, 45)
	G.dog.mount(r)
	G.dog.yaw = 1.0
	G.dog.auto = Vector2(0.9, 0.3)
	await _wait(1.3)
	await _snap(dir + "/p5_ride.jpg")
	G.dog.auto = Vector2.ZERO
	G.dog.dismount()
	G.day.hour = 19.5
	G.train.wait = 9.0
	G.train.at = G.train.station
	G.train._place()
	var c := G.train.seat(0)
	G.dog.position = c
	G.dog.mount(G.train)
	G.dog.yaw = 2.6
	await _wait(1.0)
	await _snap(dir + "/p6_train.jpg")
	G.dog.dismount()
	_put(-90.0, -74.0)
	G.dog.mount(G.sleigh)
	await _wait(9.5)
	await _snap(dir + "/p7_sleigh.jpg")
	G.dog.dismount()
	_put(3, -38)
	G.dog.yaw = 0.3
	await _wait(2.0)
	await _snap(dir + "/p8_workshop.jpg")
	G.ui.toggle_map()
	await _wait(0.3)
	await _snap(dir + "/p9_map.jpg")
	get_tree().quit()


func _perf() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_go()
	G.day.running = false
	for spot in [["plaza", 3.0, 30.0, 0.35, 19.0], ["plaza_noon", 3.0, 30.0, 0.35, 12.0], ["workshop", 0.0, -36.0, 0.1, 19.0], ["street", -25.0, 6.0, 1.7, 19.0], ["forest", -60.0, 60.0, 2.4, 12.0], ["pole", 6.0, -140.0, PI, 19.0]]:
		_put(spot[1], spot[2])
		G.dog.yaw = spot[3]
		G.day.hour = spot[4]
		await _wait(0.8)
		var t0 := Time.get_ticks_usec()
		var n := 0
		var worst := 0.0
		var cpu := 0.0
		while Time.get_ticks_usec() - t0 < 2500000:
			var a := Time.get_ticks_usec()
			await get_tree().process_frame
			worst = maxf(worst, (Time.get_ticks_usec() - a) / 1000.0)
			cpu += Performance.get_monitor(Performance.TIME_PROCESS) + Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
			n += 1
		print("%-11s %5.1f fps  worst %5.1f ms  script %4.1f ms  draws %d  tris %dk" % [spot[0], n / 2.5, worst, cpu / n * 1000.0,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
	get_tree().quit()


func _check(what: String, ok: bool, info = "") -> void:
	print(("PASS  " if ok else "FAIL  ") + what + ("" if ok else "   " + str(info)))
	if not ok:
		fails += 1


func _auto() -> void:
	Engine.time_scale = 1.0
	_go()
	var d := G.dog
	await _wait(0.5)
	_check("stands on the ground", d.grounded and absf(d.position.y - G.ground(d.position.x, d.position.z)) < 0.2, d.position)
	var p := d.position
	d.yaw = 0.0
	d.auto = Vector2(0, 1)
	await _wait(1.0)
	_check("walks forward", p.z - d.position.z > 4.0, d.position)
	var y := d.position.y
	d.jump()
	await _wait(0.3)
	_check("jumps", d.position.y > y + 0.8, d.position.y - y)
	await _wait(1.0)
	_check("lands", d.grounded)
	_check("companion keeps up", G.pal.position.distance_to(d.position) < 8.0, G.pal.position.distance_to(d.position))
	_put(0, -26)
	d.auto = Vector2(0, 1)
	await _wait(1.6)
	_check("walks in the workshop door", d.inside and d.position.z < -36.0, d.position)
	_put(12, -28)
	await _wait(1.4)
	_check("workshop wall is solid", d.position.z > -35.5, d.position)
	d.auto = Vector2.ZERO
	# every hall can be entered along its own path
	for e in [["tav", "tav_in"], ["fac", "fac_in"], ["dock", "dock_in"], ["cab", "cab_in"]]:
		var a: Vector2 = G.world.nodes[e[0]]
		var b: Vector2 = G.world.nodes[e[1]]
		_put(a.x, a.y)
		d.yaw = atan2(a.x - b.x, a.y - b.y)
		d.auto = Vector2(0, 1)
		await _wait(1.7)
		_check("can enter " + e[1], d.inside, d.position)
	d.auto = Vector2.ZERO
	var r: Reindeer = G.deer[0]
	_put(-95, 50)
	r.position = G.land.at(-94, 50)
	d.mount(r)
	d.yaw = -PI * 0.5
	d.auto = Vector2(0, 1)
	p = d.position
	await _wait(1.6)
	_check("rides a reindeer", d.ride == r and d.position.distance_to(p) > 9.0, d.position.distance_to(p))
	d.auto = Vector2.ZERO
	d.dismount()
	await _wait(1.2)
	_check("gets off the reindeer", d.ride == null and d.grounded)
	var tr := G.train
	tr.wait = 0.1
	var o := tr.at
	await _wait(3.0)
	_check("train moves", fposmod(tr.at - o, tr.length) > 3.0, tr.at - o)
	d.position = tr.cars[2].position + tr.cars[2].basis.x * 2.5
	_check("train can be boarded", tr.can_board(d.position) or tr.speed >= 5.0)
	d.mount(tr)
	await _wait(1.0)
	_check("rides the train", d.position.distance_to(tr.cars[2].position) < 4.0)
	d.dismount()
	await _wait(1.0)
	_check("steps off the train clear of it", d.grounded and tr.nearest(d.position) > 1.5)
	_put(-90, -76)
	_check("sleigh can be boarded", G.sleigh.can_board(d.position))
	d.mount(G.sleigh)
	var top := 0.0
	Engine.time_scale = 6.0
	for i in 200:
		await _wait(0.5)
		top = maxf(top, d.position.y - G.ground(d.position.x, d.position.z))
		if d.ride == null:
			break
	Engine.time_scale = 1.0
	_check("sleigh flies and comes home", d.ride == null and top > 20.0 and d.position.distance_to(G.world.sleigh_at) < 9.0, [top, d.position])
	d.mount(G.sleigh)
	Engine.time_scale = 4.0
	await _wait(14.0)
	d.dismount()
	await _wait(12.0)
	Engine.time_scale = 1.0
	_check("floats down after hopping off", d.grounded and absf(d.position.y - G.ground(d.position.x, d.position.z)) < 6.0, d.position)
	# let the residents live through a whole day
	var seen := {}
	var stuck := 0
	Engine.time_scale = 8.0
	var before := {}
	for n in G.npcs:
		before[n] = n.position
	for h in [8.0, 13.0, 18.0, 23.5]:
		G.day.hour = h
		await _wait(48.0 if h < 23.0 else 110.0)
		var c := {}
		for n in G.npcs:
			c[n.state] = c.get(n.state, 0) + 1
			if absf(n.position.y - G.ground(n.position.x, n.position.z)) > 0.4:
				stuck += 1
		seen[h] = c
	Engine.time_scale = 1.0
	print("states by hour (0 go, 1 stay, 2 home, 3 skate): ", seen)
	var moved := 0
	for n in G.npcs:
		if n.position.distance_to(before[n]) > 1.0:
			moved += 1
	_check("residents move about", moved > G.npcs.size() * 0.8, moved)
	_check("residents stay on the ground", stuck == 0, stuck)
	_check("skaters on the lake by day", seen[13.0].get(3, 0) > 0, seen[13.0])
	_check("some go home at night", seen[23.5].get(2, 0) > 3, seen[23.5])
	var out := 0
	for x in G.deer:
		if not x.wild and Vector2(x.position.x, x.position.z).distance_to(World.MEADOW) > 27.0:
			out += 1
	_check("meadow herd stays home", out <= 1, out)
	print("AUTOTEST ", "OK" if fails == 0 else "%d FAILED" % fails)
	get_tree().quit(1 if fails else 0)


## Which effect costs what, on the heaviest views.
func _cost() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_go()
	G.day.running = false
	var vp := get_viewport()
	var e := G.day.env
	var tests := {
		"base": [func() -> void: pass, func() -> void: pass],
		"no glow": [func() -> void: e.glow_enabled = false, func() -> void: e.glow_enabled = true],
		"no msaa": [func() -> void: vp.msaa_3d = Viewport.MSAA_DISABLED, func() -> void: vp.msaa_3d = Viewport.MSAA_2X],
		"no shadow": [func() -> void: G.day.sun.shadow_enabled = false, func() -> void: G.day.sun.shadow_enabled = true],
		"no snow": [func() -> void: m.snow.multimesh.visible_instance_count = 0, func() -> void: m.snow.multimesh.visible_instance_count = -1],
		"scale .8": [func() -> void: vp.scaling_3d_scale = 0.8, func() -> void: vp.scaling_3d_scale = 1.0],
		"no adjust": [func() -> void: e.adjustment_enabled = false, func() -> void: e.adjustment_enabled = true],
		"no npc tick": [func() -> void: m.set_process(false), func() -> void: m.set_process(true)],
		"no terrain": [func() -> void: G.land.visible = false, func() -> void: G.land.visible = true]}
	for spot in [["pole", 6.0, -140.0, PI, 19.0], ["plaza", 3.0, 30.0, 0.35, 19.0]]:
		_put(spot[1], spot[2])
		G.dog.yaw = spot[3]
		G.day.hour = spot[4]
		await _wait(1.0)
		for k in tests:
			tests[k][0].call()
			await _wait(0.3)
			var t0 := Time.get_ticks_usec()
			var n := 0
			while Time.get_ticks_usec() - t0 < 1500000:
				await get_tree().process_frame
				n += 1
			print("%-6s %-12s %5.1f fps" % [spot[0], k, n / 1.5])
			tests[k][1].call()
	get_tree().quit()
