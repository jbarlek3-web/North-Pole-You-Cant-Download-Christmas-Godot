class_name Companion
extends Node3D
## The other dog, trotting along in your paw prints.

var who := "sniper"
var act: Actor
var speed := 0.0
var still := 0.0
var dist_run := 0.0
var bark_in := 0.0
var bark_t := 0.0
var hop_v := 0.0
var hop_y := 0.0


func _ready() -> void:
	_make()


func _make() -> void:
	if act != null:
		act.queue_free()
	act = DogActor.new()
	add_child(act)
	act.setup(who)


func become(n: String) -> void:
	who = n
	_make()
	act.hop(0.3)


func answer() -> void:
	bark_in = randf_range(0.45, 0.8)


func _physics_process(dt: float) -> void:
	var d := G.dog
	if bark_in > 0.0:
		bark_in -= dt
		if bark_in <= 0.0:
			bark_t = 0.4
			act.hop(0.12)
			G.sfx.play_at("bark", position, 0.82 if who == "sniper" else 1.12, -3.0)
	bark_t = maxf(0.0, bark_t - dt)
	if d.ride != null and not d.ride is Reindeer:
		position = d.ride.seat(1)
		act.air = 99.0
		act.side = d.ride.facing_side()
		act.set_pose("bark" if bark_t > 0.0 else "sit")
		act.draw_me(dt, 0.0, d.ride.bounce())
		return
	var gap := position.distance_to(d.position)
	if gap > 45.0:
		position = d.trail[0] if not d.trail.is_empty() else d.position + Vector3(1.5, 0, 1.0)
	# aim for a crumb a couple of metres behind
	var goal := d.position
	var back := 0.0
	var tr := d.trail
	for i in range(tr.size() - 1, 0, -1):
		back += tr[i].distance_to(tr[i - 1])
		goal = tr[i - 1]
		if back > (4.5 if d.ride != null else 2.3):
			break
	# catch up along the trail, not across walls
	var best := goal
	var near := 1e9
	for i in tr.size():
		var q := position.distance_squared_to(tr[i])
		if q < near:
			near = q
			best = tr[mini(i + 3, tr.size() - 1)]
	if position.distance_to(goal) > 4.0 and near < 16.0:
		goal = best
	var to := Vector3(goal.x - position.x, 0, goal.z - position.z)
	var far := to.length()
	var want := 0.0
	if gap > 2.6 and far > 0.5:
		want = clampf(gap * 2.6, 3.0, 26.0)
	speed = move_toward(speed, want, 40.0 * dt)
	if speed > 0.2 and far > 0.05:
		position += to / far * minf(speed * dt, far)
		act.face(to)
		still = 0.0
	else:
		speed = 0.0
		still += dt
		if still > 0.5 and gap > 0.4:
			act.face(d.position - position)
	position = G.world.push_trees(position, 0.3)
	var g := G.ground(position.x, position.z)
	var ins := G.world.is_indoor(position)
	if ins:
		g += 0.08
	if near < 6.0 and d.grounded:
		g = maxf(g, minf(goal.y, g + 1.4))
	if not d.grounded and d.velocity.y > 4.0 and hop_y <= 0.0 and gap < 7.0 and speed > 2.0:
		hop_v = 6.5
	hop_v -= 22.0 * dt
	hop_y = maxf(0.0, hop_y + hop_v * dt)
	if hop_y <= 0.0:
		hop_v = maxf(hop_v, 0.0)
	position.y = lerpf(position.y, g, minf(1.0, dt * 14.0)) if absf(position.y - g) < 3.0 else g
	act.air = hop_y
	(act as DogActor).speed = speed
	var lift := hop_y
	if bark_t > 0.0:
		act.set_pose("bark")
	elif hop_y > 0.05:
		act.set_pose("jump")
	elif speed > 0.5:
		dist_run += speed * dt
		act.set_pose(["run1", "run2", "run3", "run2"][int(dist_run / 0.66) % 4])
		lift += absf(sin(dist_run * 2.4)) * 0.07
	elif d.bow_t > 0.0:
		act.set_pose("bow")
	elif still > 10.0:
		act.set_pose("happy")
	elif still > 3.5:
		act.set_pose("sit")
	else:
		act.set_pose("idle")
	act.set_indoor(ins)
	act.draw_me(dt, 0.0, lift)
