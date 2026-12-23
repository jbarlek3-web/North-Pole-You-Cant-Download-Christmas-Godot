class_name Npc
extends Actor
## Elves, robots and Santa. Each keeps their own day: work, errands, a chat, the tavern, a skate, home.

const SAY := {
	"day": ["Back to work!", "Double pay? Deal!", "These trains won't paint themselves.", "Real toys. No downloads!", "Mind the wet paint.", "Good dogs! Both of you.",
		"I wrapped forty today. Forty!", "Is that a biscuit in your collar?", "Hold still, I need to measure you for boots.", "You can't download Christmas, you know.", "Have you seen my hammer?"],
	"evening": ["I missed the cocoa!", "The band's playing by the tree!", "Look at those lights.", "First cocoa's on me.", "Who wants to skate?", "I love this song."],
	"night": ["Shh. The reindeer are asleep.", "See the aurora?", "One more gift, then bed.", "Goodnight, pups.", "The snow glows when it's this late."],
	"skate": ["Wheee!", "Watch this spin!", "Can't... stop...!", "Paws make terrible skates!"],
	"carry": ["Coming through!", "This one's fragile.", "Off to the sleigh!", "It's heavier than it looks."],
	"robot": ["MORE HAM?", "BEEP. SNOW DETECTED.", "DOG: APPROVED.", "I MADE JEANS. SORRY.", "TOYS: 412. JEANS: 0.", "PLEASE DO NOT CHEW ME.", "I AM LEARNING TO WRAP.", "HUG PROTOCOL READY."],
	"robot_bark": ["ALERT! ALERT! ...OH. DOG.", "LOUD PUPPY!", "BARK RECEIVED."],
	"elf_bark": ["Oh! You made me jump!", "Woof to you too!", "Ha! Good dog!", "My ears!"],
	"santa": ["Ho ho ho! Keeley! Sniper!", "Room for one more on the sleigh!", "Best noses at the North Pole.", "You can't download Christmas. But you can share it.", "Have you been good? Of course you have.", "Go on, explore! It's all yours."],
}
static var _said: Array[String] = []
enum {GO, STAY, HOME, SKATE}
var state := STAY
var job := "villager"
var spot = null
var node := "p0"
var path: PackedVector2Array = []
var leg := 0
var lane := 0.7
var pace := 1.8
var carrying := false
var timer := 1.0
var hello := 0.0
var react := 0.0
var react_pose := ""
var home = null
var skate_a := 0.0
var skate_r := 12.0
var skate_v := 5.0
var inside := false
var hue := 0
var shove := Vector2.ZERO
var idx := 0
var _acc := 0.0
var _look := Vector3.ZERO


func begin(i: int, k: String, j: String) -> void:
	idx = i
	job = j
	setup(k, randf_range(0.9, 1.1) if k != "santa" else 1.0)
	if k == "elf":
		hue = i % 5
		mat.set_shader_parameter("hue", float(hue))
	lane = randf_range(0.4, 1.5)
	pace = randf_range(1.6, 2.5) if k == "elf" else randf_range(1.5, 2.1)
	node = "p%d" % (i % 8)
	position = _v3(G.world.nodes[node])
	_choose()
	# start the day already in full swing
	if state == GO and not path.is_empty():
		if randf() < 0.65:
			leg = path.size()
			_arrive()
		else:
			leg = randi_range(1, path.size()) if path.size() > 1 else 0
			var a := path[leg - 1]
			var b := path[leg] if leg < path.size() else a
			position = _v3(a.lerp(b, randf()))
	draw_me(0.016)


func _v3(p: Vector2) -> Vector3:
	return Vector3(p.x, G.ground(p.x, p.y), p.y)


func _choose() -> void:
	if spot != null:
		spot.by = null
		spot = null
	var h := G.day.hour
	var want: Array = []
	match job:
		"carrier":
			want = ["carry_to"] if carrying else ["carry_from"]
			if h > 22.0 or h < 5.5:
				want = ["home", "tavern", "tree"]
				carrying = false
		"maker":
			want = ["work", "work", "work", "chat"]
			if h > 18.5 or h < 6.5:
				want = ["tavern", "dance", "home", "tree"]
		"robot":
			want = ["robot", "robot", "patrol"]
		"patrol":
			want = ["patrol"]
		"santa":
			want = ["santa"]
		"skater":
			want = ["skate"]
			if h > 22.5 or h < 7.0:
				want = ["home", "tavern"]
		_:
			if h > 6.5 and h < 16.5:
				want = ["chat", "chat", "look", "vendor", "tree", "patrol", "skate"]
			elif h >= 16.5 and h < 22.0:
				want = ["tavern", "dance", "dance", "tree", "tree", "chat", "vendor", "skate"]
			else:
				want = ["home", "home", "tavern", "tree", "chat", "patrol"]
	var w: String = want[randi() % want.size()]
	if w == "home":
		home = G.world.homes[idx % G.world.homes.size()]
		_travel(home.node, home.pos)
		return
	home = null
	if w == "skate":
		_travel("lk", World.LAKE + Vector2(-20, -10))
		return
	if w == "patrol":
		var k: Array = G.world.nodes.keys()
		var n: String = k[randi() % k.size()]
		while n.begins_with("home") or n.ends_with("_in"):
			n = k[randi() % k.size()]
		_travel(n, G.world.nodes[n] + Vector2(randf_range(-1.5, 1.5), randf_range(-1.5, 1.5)))
		return
	var free: Array = []
	for s in G.world.spots:
		if s.kind == w and s.by == null:
			free.append(s)
	if free.is_empty():
		var n2 := "p%d" % (randi() % 8)
		_travel(n2, G.world.nodes[n2] + Vector2(randf_range(-2, 2), randf_range(-2, 2)))
		return
	spot = free[randi() % free.size()]
	spot.by = self
	_travel(spot.node, spot.pos)


func _travel(to: String, last: Vector2) -> void:
	var w := G.world
	path = w.astar.get_point_path(w.node_id[node], w.node_id[to])
	path.append(last)
	leg = 0
	node = to
	state = GO


func _arrive() -> void:
	var end := path[path.size() - 1]
	position = _v3(end)
	timer = randf_range(8.0, 26.0)
	state = STAY
	if home != null:
		state = HOME
		visible = false
		timer = randf_range(40.0, 120.0)
		return
	if spot == null:
		if job == "skater" or (end - World.LAKE).length() < World.LAKE_R:
			state = SKATE
			skate_r = randf_range(7.0, 21.0)
			skate_v = randf_range(4.5, 8.0) * (1.0 if idx % 2 == 0 else -1.0)
			skate_a = (end - World.LAKE).angle()
			timer = randf_range(40.0, 90.0)
			return
		timer = randf_range(2.0, 7.0)
		_look = position + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1))
		return
	_look = Vector3(spot.look.x, 0, spot.look.y)
	if spot.kind == "carry_from":
		timer = 2.5
		carrying = true
	elif spot.kind == "carry_to":
		timer = 2.5
		carrying = false
	elif spot.kind == "work" or spot.kind == "robot":
		timer = randf_range(20.0, 60.0)


func greet() -> String:
	hello = 5.0
	react = 1.8
	match kind:
		"robot":
			react_pose = ["action", "gift", "idle"][randi() % 3]
			G.sfx.play_at("beep", position)
			return _line("robot")
		"santa":
			react_pose = ["wave", "cheer", "thumbs", "flex"][randi() % 4]
			G.sfx.play_at("bell", position)
			return _line("santa")
	react_pose = "cheer"
	G.sfx.play_at("elf", position, randf_range(0.9, 1.2))
	if state == SKATE:
		return _line("skate")
	if carrying:
		return _line("carry")
	var h := G.day.hour
	return _line("day" if h > 6.5 and h < 16.5 else ("evening" if h >= 16.5 and h < 22.0 else "night"))


func _line(k: String) -> String:
	var a: Array = SAY[k]
	var s: String = a[randi() % a.size()]
	for i in 6:  # nobody repeats what was just said
		if not s in _said:
			break
		s = a[randi() % a.size()]
	_said.append(s)
	if _said.size() > 4:
		_said.pop_front()
	return s


func hear_bark(p: Vector3) -> void:
	var d := p.distance_to(position)
	if d > 11.0 or not visible or kind == "santa":
		return
	react = 1.5
	react_pose = "alarm" if kind == "robot" else "surprised"
	hop(0.2)
	hello = 4.0
	if d < 6.0:
		G.ui.say(self, _line("robot_bark" if kind == "robot" else "elf_bark"), 2.2)
		G.sfx.play_at("beep" if kind == "robot" else "elf", position, 1.3)


func tick(dt: float, frame: int) -> void:
	var pp := G.dog.position
	var d := Vector2(position.x - pp.x, position.z - pp.z).length()
	_acc += dt
	if d > 120.0:
		if visible:
			visible = false
		if (frame + idx) % 12 != 0:
			return
	elif d > 55.0 and (frame + idx) % 2 != 0:
		return
	dt = _acc
	_acc = 0.0
	hello = maxf(0.0, hello - dt)
	react = maxf(0.0, react - dt)
	var near := d < 4.2 and G.dog.ride == null
	var walk := 0.0
	var lean := 0.0
	var lift := 0.0
	match state:
		HOME:
			timer -= dt
			if timer <= 0.0:
				if G.day.hour > 5.8 and G.day.hour < 21.5 or randf() < 0.12:
					state = STAY
					home = null
					timer = 0.0
				else:
					timer = 30.0
			return
		GO:
			var held := (react > 0.0 and d < 9.0) or (near and d < 2.4 and hello > 0.0)
			if not held:
				walk = _walk(dt)
			if held:
				face(pp - position)
				set_pose(react_pose if react > 0.0 else "idle")
			elif walk > 0.0:
				if kind == "robot":
					set_pose("gift" if carrying else "walk")
				elif kind == "santa":
					set_pose("walk")
				else:
					set_pose("carry" if carrying else "walk")
			else:
				set_pose("idle")
			if state == GO and near and hello <= 0.0 and randf() < dt * 0.5:
				G.ui.say(self, greet(), 3.0)
		STAY:
			timer -= dt
			if near or react > 0.0:
				face(pp - position)
				set_pose(react_pose if react > 0.0 else _rest())
				if near and hello <= 0.0 and randf() < dt * 0.8:
					G.ui.say(self, greet(), 3.2)
			else:
				face(_look - Vector3(position.x, 0, position.z))
				set_pose(_rest())
				if timer <= 0.0:
					_choose()
			if pose == "work" or pose == "cheer":
				lift = absf(sin(Time.get_ticks_msec() * (0.006 if pose == "work" else 0.0085) + idx)) * (0.03 if pose == "work" else 0.13)
				lean = sin(Time.get_ticks_msec() * 0.007 + idx) * 0.05
			_ground()
		SKATE:
			timer -= dt
			skate_a += skate_v / skate_r * dt
			var r := skate_r + sin(skate_a * 3.0 + idx) * 2.0
			position.x = World.LAKE.x + cos(skate_a) * r
			position.z = World.LAKE.y + sin(skate_a) * r
			_ground()
			face(Vector3(-sin(skate_a), 0, cos(skate_a)) * signf(skate_v))
			set_pose("cheer" if react > 0.0 or fmod(timer, 11.0) < 1.3 else "run")
			lean = 0.12 + sin(skate_a * 4.0) * 0.06
			if d < 5.0 and hello <= 0.0:
				G.ui.say(self, greet(), 2.0)
			if timer <= 0.0:
				node = "lk"
				_choose()
	if not visible and state != HOME and d < 118.0:
		visible = true
	if visible and d < 120.0:
		if (frame + idx) % 10 == 0:
			inside = G.world.is_indoor(position)
			set_indoor(inside)
			_spread()
		draw_me(dt, walk, lift, lean)


func _rest() -> String:
	if spot == null:
		return "idle" if kind != "robot" or idx % 2 == 0 else "action"
	if kind == "santa" or (kind == "elf" and spot.pose in ["idle", "cheer", "clipboard", "gift", "work"]):
		return spot.pose
	if kind == "robot" and spot.pose == "work":
		return "work"
	return "idle"


func _ground() -> void:
	position.y = G.ground(position.x, position.z) + (0.08 if inside else 0.0)


func _walk(dt: float) -> float:
	if leg >= path.size():
		_arrive()
		return 0.0
	var goal := path[leg]
	var here := Vector2(position.x, position.z)
	var last := leg == path.size() - 1
	if not last:  # keep to one side of the road
		var next := path[leg + 1]
		goal += (next - goal).normalized().orthogonal() * -lane * (0.5 if inside else 1.0)
	var to := goal - here
	var l := to.length()
	if l < 0.35 or (not last and l < 1.0):
		leg += 1
		if leg >= path.size():
			_arrive()
			return 0.0
		return 1.0
	if G.train != null and G.train.blocks(position):
		face(Vector3(to.x, 0, to.y))
		return 0.0
	var sp := pace * (0.85 if carrying else 1.0)
	var mv := to / l * minf(sp * dt, l) + shove * dt
	position.x += mv.x
	position.z += mv.y
	shove *= 0.9
	step += sp * dt * 3.3 / grow
	_ground()
	face(Vector3(to.x, 0, to.y))
	return 1.0


func _spread() -> void:
	shove = Vector2.ZERO
	var me := Vector2(position.x, position.z)
	for n in G.npcs:
		if n == self or not n.visible:
			continue
		var o := me - Vector2(n.position.x, n.position.z)
		var l := o.length_squared()
		if l < 1.0 and l > 0.0001:
			shove += o.normalized() * (1.0 - l) * 1.4
	var p := me - Vector2(G.dog.position.x, G.dog.position.z)
	if p.length_squared() < 1.4:
		shove += p.normalized() * 2.0
