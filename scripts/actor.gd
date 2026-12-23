class_name Actor
extends Node3D
## One painted character: a camera-facing sprite with pose swaps, bob, lean and squash.

const HEIGHT := {"keeley": 1.2, "sniper": 1.45, "elf": 1.5, "robot": 1.45, "santa": 2.3, "reindeer": 2.9, "item": 0.6}
const TWEAK := {"sniper_run2": 1.12, "sniper_run3": 1.12, "reindeer_run2": 1.08}
static var all: Array[Actor] = []
static var _quad: QuadMesh
static var _tex := {}
static var _px := {}

var kind := ""
var pose := ""
var mat: ShaderMaterial
var mesh: MeshInstance3D
var side := 1.0          # which way the painting faces on screen
var turn := 1.0
var grow := 1.0
var shadow := 0.62       # blob radius in metres, 0 = none
var air := 0.0           # height above ground, softens the shadow
var step := 0.0          # walk cycle phase
var _size := Vector2.ONE
var _squash := 1.0
var _indoor := -1.0


static func tex(n: String) -> Texture2D:
	if not _tex.has(n):
		_tex[n] = load("res://assets/sprites/%s.png" % n)
	return _tex[n]


static func quad() -> QuadMesh:
	if _quad == null:
		_quad = QuadMesh.new()
	return _quad


static func metres_per_px(k: String) -> float:
	if not _px.has(k):
		_px[k] = HEIGHT[k] / (tex(k + "_idle").get_height() - 6.0)
	return _px[k]


func setup(k: String, scale_by := 1.0) -> void:
	kind = k
	grow = scale_by
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/sprite.gdshader")
	mesh = MeshInstance3D.new()
	mesh.mesh = quad()
	mesh.material_override = mat
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.custom_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 5, 4))
	add_child(mesh)
	shadow = {"keeley": 0.62, "sniper": 0.72, "elf": 0.42, "robot": 0.5, "santa": 0.75, "reindeer": 1.05}.get(k, 0.4) * grow
	all.append(self)
	set_pose("idle")


func _exit_tree() -> void:
	all.erase(self)


func set_pose(p: String) -> void:
	if p == pose:
		return
	pose = p
	var n := kind + "_" + p
	var t := tex(n)
	var m: float = metres_per_px(kind) * grow * TWEAK.get(n, 1.0)
	_size = Vector2(t.get_width(), t.get_height()) * m
	mat.set_shader_parameter("tex", t)
	mat.set_shader_parameter("texsize", Vector2(t.get_width(), t.get_height()))


func height() -> float:
	return _size.y


## Turn the painting to match a world direction.
func face(d: Vector3) -> void:
	var l := d.length()
	if l < 0.01:
		return
	var s := d.dot(G.right) / l
	if absf(s) > 0.16:
		side = signf(s)
	turn = lerpf(turn, lerpf(0.78, 1.0, minf(1.0, absf(s) * 1.5)), 0.15)


func hop(amount := 0.18) -> void:
	_squash = 1.0 + amount


## Push the look to the GPU. walk 0..1 blends in the step cycle.
func draw_me(dt: float, walk := 0.0, lift := 0.0, lean := 0.0) -> void:
	_squash = lerpf(_squash, 1.0, minf(1.0, dt * 9.0))
	var c := absf(sin(step))
	var breathe := 1.0 + sin(Time.get_ticks_msec() * 0.0024 + position.x) * 0.012 * (1.0 - walk)
	mat.set_shader_parameter("size", Vector2(_size.x * turn, _size.y))
	mat.set_shader_parameter("flip", side)
	mat.set_shader_parameter("legs", (1.0 - c) * walk)
	mat.set_shader_parameter("lift", lift + (1.0 - c) * walk * 0.05 * _size.y)
	mat.set_shader_parameter("lean", (lean + sin(step) * 0.045 * walk) * side)
	mat.set_shader_parameter("squash", _squash * breathe)


func set_indoor(v: bool) -> void:
	var f := 1.0 if v else 0.0
	if f != _indoor:
		_indoor = f
		mat.set_shader_parameter("indoor", f)
