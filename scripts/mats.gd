class_name Mats
extends RefCounted
## Shared materials, looked up by name. Tints come from vertex colours.

const REPEAT := {"planks": 2.6, "timber": 2.0, "logs": 2.4, "floor": 3.2, "brick": 2.2, "stone": 2.6, "cream": 3.2,
	"cobble": 4.0, "gingerbread": 3.0, "metal": 5.0, "steel": 5.0, "stripe": 1.6, "needles": 1.2, "snow": 5.0, "plain": 1.0, "gold": 1.0, "glow": 1.0, "gloss": 1.0}
static var _m := {}
static var _t := {}


static func tex(n: String) -> Texture2D:
	if not _t.has(n):
		_t[n] = load("res://assets/tex/%s.png" % n)
	return _t[n]


static func shader_mat(n: String, params := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % n)
	for k in params:
		m.set_shader_parameter(k, params[k])
	return m


static func get_mat(n: String) -> Material:
	if _m.has(n):
		return _m[n]
	var out: Material
	if n in ["window", "window_arch", "door"]:
		out = shader_mat("window", {"tex": tex(n)})
	elif n.begins_with("art:"):
		var a := StandardMaterial3D.new()
		a.albedo_texture = load("res://assets/art/%s.jpg" % n.substr(4))
		a.emission_enabled = true
		a.emission_texture = a.albedo_texture
		a.emission_energy_multiplier = 0.35
		a.roughness = 1.0
		out = a
	else:
		var s := StandardMaterial3D.new()
		s.vertex_color_use_as_albedo = true
		s.vertex_color_is_srgb = true
		s.roughness = 1.0
		s.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		s.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
		match n:
			"plain", "snow":
				pass
			"glow":
				s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			"gold", "gloss":
				s.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
				s.roughness = 0.32
				s.metallic_specular = 0.8
				s.rim_enabled = true
				s.rim = 0.5
			"crystal":
				s.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
				s.roughness = 0.15
				s.emission_enabled = true
				s.emission = Color(0.25, 0.55, 0.85)
				s.emission_energy_multiplier = 0.5
				s.rim_enabled = true
				s.rim = 1.0
			_:
				s.albedo_texture = tex(n)
				s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		out = s
	_m[n] = out
	return out
