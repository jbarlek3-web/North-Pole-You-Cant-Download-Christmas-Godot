class_name Day
extends Node3D
## Sun, moon, sky, fog and the colour of everything through a full day.

# hour: top, mid, horizon, sun colour, sun energy, ambient colour, ambient energy, character tint, night, aurora
const KEYS := [
	[0.0, "#0b1744", "#1b3a78", "#3b5fa6", "#9fb8ff", 0.42, "#6f8fe0", 0.80, "#a9b8ee", 1.0, 1.0],
	[5.2, "#132358", "#37508f", "#7d78b4", "#b7b8ff", 0.42, "#7d94dc", 0.80, "#b3bdf0", 0.95, 0.75],
	[7.0, "#4a78c0", "#e3a6b8", "#ffd0a4", "#ffb27c", 0.72, "#b7b5e2", 0.6, "#ffe4da", 0.45, 0.0],
	[9.0, "#3f86d8", "#8fc0ee", "#dcebf8", "#fff0d8", 0.78, "#aac8f2", 0.52, "#ffffff", 0.05, 0.0],
	[14.0, "#3b84da", "#8cc0f0", "#d8eafa", "#fff2dc", 0.8, "#aac8f2", 0.52, "#ffffff", 0.0, 0.0],
	[15.8, "#5588cc", "#f0bcc0", "#ffd9ae", "#ffbe86", 0.78, "#bcb6e0", 0.56, "#fff0e4", 0.2, 0.0],
	[17.2, "#33468f", "#b0709f", "#ff9f78", "#ff9560", 0.66, "#8f92d8", 0.7, "#f2ccd2", 0.65, 0.12],
	[18.4, "#162a6c", "#3f539c", "#a07cb4", "#a9a4f2", 0.5, "#7a8fe0", 0.86, "#bcc0f0", 0.95, 0.7],
	[20.0, "#0b1744", "#1b3a78", "#3f62a8", "#9fb8ff", 0.42, "#6f8fe0", 0.82, "#a9b8ee", 1.0, 1.0],
	[24.0, "#0b1744", "#1b3a78", "#3b5fa6", "#9fb8ff", 0.42, "#6f8fe0", 0.80, "#a9b8ee", 1.0, 1.0],
]
const DAY_SECONDS := 900.0

var hour := 17.6
var sun: DirectionalLight3D
var env: Environment
var sky_mat: ShaderMaterial
var running := true
var night := 0.0
var _skip := 0.0


func _ready() -> void:
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 62.0
	sun.shadow_opacity = 0.82
	sun.shadow_bias = 0.08
	sun.shadow_normal_bias = 1.6
	add_child(sun)
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	sky_mat = Mats.shader_mat("sky", {"noise_tex": Mats.tex("noise")})
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 1.6
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 45.0
	env.fog_depth_end = 420.0
	env.fog_depth_curve = 1.1
	env.fog_density = 0.55
	env.fog_sky_affect = 0.0
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_strength = 0.95
	env.glow_bloom = 0.02
	env.glow_hdr_threshold = 0.95
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.1
	env.adjustment_contrast = 1.04
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	_apply()


func skip_ahead() -> void:
	# glide to the next interesting time of day
	for t in [7.0, 12.0, 17.2, 21.0, 31.0]:
		if t > hour + 0.6:
			_skip = t - hour
			return


func _process(dt: float) -> void:
	if _skip > 0.0:
		var s := minf(_skip, dt * 2.6)
		_skip -= s
		hour += s
	elif running:
		hour += dt * 24.0 / DAY_SECONDS
	if hour >= 24.0:
		hour -= 24.0
	_apply()


func _apply() -> void:
	var i := 0
	while i < KEYS.size() - 2 and KEYS[i + 1][0] <= hour:
		i += 1
	var a: Array = KEYS[i]
	var b: Array = KEYS[i + 1]
	var t := smoothstep(0.0, 1.0, (hour - a[0]) / (b[0] - a[0]))
	var c := func(k: int) -> Color: return Color(a[k]).lerp(Color(b[k]), t)
	var f := func(k: int) -> float: return lerpf(a[k], b[k], t)
	var hor: Color = c.call(3)
	night = f.call(9)
	sky_mat.set_shader_parameter("top_col", c.call(1))
	sky_mat.set_shader_parameter("mid_col", c.call(2))
	sky_mat.set_shader_parameter("hor_col", hor)
	sky_mat.set_shader_parameter("aurora", f.call(10))
	sky_mat.set_shader_parameter("stars", smoothstep(0.7, 1.0, night))
	# sun rises in the east, stays low like a polar sun; the moon takes over at night
	var sa := (hour - 6.5) / 11.0 * PI
	var sd := Vector3(cos(sa) * 0.95, sin(sa) * 0.62, 0.62).normalized()
	var md := Vector3(-0.45, 0.62, 0.66).normalized()
	var is_sun := hour > 6.2 and hour < 17.9
	sky_mat.set_shader_parameter("sun_dir", sd)
	sky_mat.set_shader_parameter("moon_dir", Vector3(-0.38, 0.42, -0.82))
	sky_mat.set_shader_parameter("sun_col", c.call(4) if is_sun else Color(0.12, 0.08, 0.14))
	var dir := sd if is_sun else md
	dir.y = maxf(dir.y, 0.3)
	# fade the light out while it swaps between sun and moon
	var fade := clampf(minf(absf(hour - 6.2), absf(hour - 17.9)) / 0.35, 0.0, 1.0)
	sun.look_at_from_position(dir * 50.0, Vector3.ZERO)
	sun.light_color = c.call(4)
	sun.light_energy = f.call(5) * lerpf(0.25, 1.0, fade)
	env.ambient_light_color = c.call(6)
	env.ambient_light_energy = f.call(7)
	env.fog_light_color = hor.lerp(c.call(2), 0.35)
	RenderingServer.global_shader_parameter_set("night", night)
	RenderingServer.global_shader_parameter_set("char_tint", c.call(8))
	RenderingServer.global_shader_parameter_set("horizon_col", hor)


func label() -> String:
	var h := int(hour)
	var m := int((hour - h) * 60.0) / 10 * 10
	return "%d:%02d %s" % [(h + 11) % 12 + 1, m, "am" if h < 12 else "pm"]
