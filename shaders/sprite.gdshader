shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, world_vertex_coords, alpha_to_coverage;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 size = vec2(1.0);
uniform vec2 texsize = vec2(256.0);
uniform float flip = 1.0;
uniform float lift = 0.0;
uniform float lean = 0.0;
uniform float squash = 1.0;
uniform float legs = 0.0;    // 0..1 pulls the feet together: a two-frame walk from one painting
uniform float hue = 0.0;     // recolours the green elf outfits
uniform vec3 warm = vec3(1.0);
uniform float indoor = 0.0;
uniform float fade = 1.0;
global uniform vec4 char_tint;
void vertex(){
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 r = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	vec3 u = normalize(mix(vec3(0.0,1.0,0.0), INV_VIEW_MATRIX[1].xyz, 0.35));
	float x = (UV.x - 0.5) * size.x / squash * flip;
	float h = 1.0 - UV.y;
	float y = h * size.y * squash;
	x *= 1.0 - legs * smoothstep(0.34, 0.0, h) * 0.75;
	y += legs * smoothstep(0.3, 0.0, h) * 0.02 * size.y;
	float ca = cos(lean); float sa = sin(lean);
	vec2 p = vec2(x * ca + y * sa, -x * sa + y * ca);
	VERTEX = o + r * p.x + u * (p.y + lift);
	NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment(){
	vec4 c = texture(tex, UV);
	vec3 a = c.rgb;
	if (hue > 0.5) {
		float g = clamp((a.g - max(a.r, a.b)) * 9.0, 0.0, 1.0);
		vec3 t = a;
		if (hue < 1.5) t = vec3(a.g * 1.35, a.r * 0.35, a.b * 0.6);          // red
		else if (hue < 2.5) t = vec3(a.r * 0.75, a.g * 0.78, a.g * 1.5);     // blue
		else if (hue < 3.5) t = vec3(a.g * 1.05, a.r * 0.7, a.g * 1.3);      // plum
		else t = vec3(a.g * 1.55, a.g * 1.0, a.b * 0.55);                    // gold
		a = mix(a, t, g);
	}
	ALBEDO = a * mix(char_tint.rgb, vec3(1.05,0.93,0.80), indoor) * warm;
	ALPHA = c.a * fade;
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	ALPHA_ANTIALIASING_EDGE = 0.25;
	ALPHA_TEXTURE_COORDINATE = UV * texsize;
}
