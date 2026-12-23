shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled;
uniform float phase;
uniform float fuel = 1.;
void fragment(){
	float r = distance(UV, vec2(.5))*2.;
	float flicker = .86+.083*sin(TIME*8.+phase)+.058*sin(TIME*12.3+phase*.7);
	float falloff = (1.-smoothstep(.13,1.,r));
	ALBEDO = vec3(1.,.385,.076);
	ALPHA = fuel*flicker*falloff*falloff*.48;
}
