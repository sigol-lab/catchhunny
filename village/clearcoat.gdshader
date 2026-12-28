shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley, specular_schlick_ggx;
void fragment() {
	vec3 direction=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	float edge=pow(1.-clamp(dot(VIEW,NORMAL),0.,1.),3.);
	float stripe=abs(fract(.75+direction.x*.64-direction.z*.67+direction.y*.129)-.5);
	float soft=1.-smoothstep(.035,.121,stripe);
	float trim=1.-smoothstep(.005,.011,abs(stripe-.13));
	float ray=smoothstep(.009,.71,direction.y+.32);
	ALBEDO=mix(vec3(.326,.629,.655),vec3(.923,.997,1.),ray*.71+.24*soft);
	ROUGHNESS=.106;
	METALLIC=.134;
	EMISSION=vec3(.133,.158,.198)*(.5*ray+.71*edge+trim);
	ALPHA=.105+.296*edge+.123*soft+.082*trim;
}