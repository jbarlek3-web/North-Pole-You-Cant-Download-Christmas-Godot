class_name DogActor
extends Actor
## Keeley and Sniper as animated 3D models, with the same interface the
## painted Actor had, so Dog and Companion drive them unchanged.
## GLBs face +Z, Y up, root at ground level, clips in place.

const MODEL := {"keeley": "res://assets/models/keeley.glb", "sniper": "res://assets/models/sniper.glb"}
# exported ear-tip heights are 0.80 m (Keeley) and 1.00 m (Sniper);
# scale each to the height its sprite had so the world still fits
const EAR := {"keeley": 0.80, "sniper": 1.00}
# native clip ground speeds at exported scale, m/s
const CLIP_SPEED := {
	"keeley": {"Walk": 0.392, "Trot": 0.988, "Run": 2.088},
	"sniper": {"Walk": 0.647, "Trot": 1.543, "Run": 4.176},
}
const LOOPS := ["Idle", "TailWag", "Pant", "Alert", "SitIdle", "DownIdle", "Sleep",
	"Eat", "Drink", "Dig", "Swim", "Crouch", "Walk", "Trot", "Run", "BackUp",
	"Sneak", "SniffWalk"]

var speed := 0.0          # ground speed m/s, set by Dog/Companion each frame
var model: Node3D
var anim: AnimationPlayer
var _clip := ""
var _yaw := 0.0
var _target_yaw := 0.0
var _scale := 1.0


func setup(k: String, scale_by := 1.0) -> void:
	kind = k
	grow = scale_by
	_scale = HEIGHT[k] / EAR[k] * grow
	var scene: PackedScene = load(MODEL[k])
	model = scene.instantiate()
	model.scale = Vector3.ONE * _scale
	add_child(model)
	anim = model.find_child("AnimationPlayer", true, false)
	if anim != null:
		for n in anim.get_animation_list():
			var a := anim.get_animation(n)
			if a != null and _base(n) in LOOPS:
				a.loop_mode = Animation.LOOP_LINEAR
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	shadow = {"keeley": 0.62, "sniper": 0.72}.get(k, 0.4) * grow
	all.append(self)
	set_pose("idle")


func _base(n: String) -> String:
	return n.get_slice("/", n.get_slice_count("/") - 1)


func _play(clip: String, rate := 1.0) -> void:
	if anim == null:
		return
	# imported clip names may carry a library prefix
	var full := clip
	if not anim.has_animation(full):
		for n in anim.get_animation_list():
			if _base(n) == clip:
				full = n
				break
	if not anim.has_animation(full):
		return
	anim.speed_scale = rate
	if _clip == full and anim.is_playing():
		return
	_clip = full
	anim.play(full, 0.18)


func set_pose(p: String) -> void:
	pose = p
	match p:
		"bark":
			_play("Bark")
		"jump":
			_play("Jump")
		"bow":
			_play("PlayBow")
		"sit":
			_play("SitIdle")
		"happy":
			_play("TailWag")
		"run1", "run2", "run3":
			var clip := "Walk" if speed < 2.2 else "Trot" if speed < 5.5 else "Run"
			var native: float = CLIP_SPEED[kind][clip] * _scale
			_play(clip, clampf(speed / maxf(native, 0.01), 0.7, 3.4))
		_:
			_play("Idle")


func height() -> float:
	return HEIGHT[kind] * grow


## Turn the model to match a world direction (GLB faces +Z).
func face(d: Vector3) -> void:
	var l := d.length()
	if l < 0.01:
		return
	var s := d.dot(G.right) / l
	if absf(s) > 0.16:
		side = signf(s)
	_target_yaw = atan2(d.x, d.z)


func draw_me(dt: float, _walk := 0.0, lift := 0.0, lean := 0.0) -> void:
	_squash = lerpf(_squash, 1.0, minf(1.0, dt * 9.0))
	_yaw = lerp_angle(_yaw, _target_yaw, minf(1.0, dt * 10.0))
	if model != null:
		model.rotation = Vector3(lean, _yaw, 0.0)
		model.position.y = lift
		var sq := _squash
		model.scale = Vector3(_scale / sqrt(sq), _scale * sq, _scale / sqrt(sq))


func set_indoor(_v: bool) -> void:
	pass  # scene lighting handles the model; sprites needed the shader tint
