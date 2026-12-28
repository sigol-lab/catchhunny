shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never;
varying vec4 dye;
void vertex() {
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0]*size.x,INV_VIEW_MATRIX[1]*size.y,INV_VIEW_MATRIX[2]*size.z,MODEL_MATRIX[3]);
	dye = COLOR;
}
void fragment() {
	vec2 p = UV*2.-1.;
	float fade = max(0.,1.-dot(p,p));
	ALBEDO = dye.rgb;
	ALPHA = fade*fade*dye.a;
}
