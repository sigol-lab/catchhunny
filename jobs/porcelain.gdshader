shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec4 skin : source_color = vec4(1.,.837,.668,1.);
varying vec3 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	// Soft plush nap and the shallow occlusion from the fabric opening.
	float lip = 1.-smoothstep(.09,.29,at.z+.082*at.y);
	float rosy = 1.-smoothstep(.048,.175,length(vec2(abs(at.x)-.30,(at.y+.014)*1.34)));
	float brow = 1.-smoothstep(.02,.24,length(vec2(abs(at.x)-.19,(at.y-.07)*1.31)));
	vec3 warmth = mix(skin.rgb,vec3(1.,.53,.46),.49*rosy);
	ALBEDO = warmth * (1. - .187*lip - .046*brow);
	ROUGHNESS = .84;
	SPECULAR = .26;
	RIM = .13;
	RIM_TINT = .63;
}
