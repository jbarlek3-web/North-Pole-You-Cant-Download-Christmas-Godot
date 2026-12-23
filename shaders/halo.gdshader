shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
uniform sampler2D tex : filter_linear_mipmap, repeat_disable;
uniform bool flat_pool = false;
uniform float day_level = 0.1;
global uniform float night;
void vertex(){
	if (!flat_pool) {
		float s = length(MODEL_MATRIX[0].xyz);
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
	}
}
void fragment(){ ALBEDO = COLOR.rgb * texture(tex, UV).a * mix(day_level, 1.0, night); }
