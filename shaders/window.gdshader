shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
global uniform float night;
void fragment(){
	vec4 c = texture(tex, UV);
	if (c.a < 0.015) discard;
	float g = step(0.6, c.a);
	ALBEDO = c.rgb * COLOR.rgb * mix(1.0, 0.45, g);
	EMISSION = c.rgb * c.rgb * g * (0.42 + night * 0.95) * COLOR.rgb;
	ROUGHNESS = 1.0;
}
