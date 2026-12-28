shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
void vertex(){
	vec3 sz=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),1.);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0]*sz.x,INV_VIEW_MATRIX[1]*sz.y,INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
	float radius = length(UV-vec2(.5));
	ALBEDO = COLOR.rgb+vec3(.28)*smoothstep(.87,1.,1.-radius);
	ALPHA = COLOR.a*(.42*exp(-21.*radius*radius)+.76*(1.-smoothstep(.028,.091,radius)));
}