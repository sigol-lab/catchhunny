shader_type spatial;
render_mode cull_disabled, blend_mix, depth_prepass_alpha;
uniform sampler2D noise_map: repeat_enable,filter_linear_mipmap_anisotropic;
varying vec3 local;
void vertex() {
	local = VERTEX;
	VERTEX.y += 0.017*sin(local.z*.921 - TIME*2.54+local.x*1.16)+0.008*sin(local.x*3.4 + TIME*1.6);
}
void fragment() {
	vec2 p = local.xz+vec2(0.,-TIME*.83);
	float r1 = texture(noise_map,p*.138).r;
	float r2 = texture(noise_map,p*vec2(.362,.678)+TIME*.092).r;
	float r3 = texture(noise_map,p*vec2(.277,.596)-TIME*.124).r;
	float foam = smoothstep(.702,.821,mix(r1,r2,.648));
	vec3 tint = mix(vec3(.047,.207,.212),vec3(.126,.406,.427),r3);
	ALBEDO = mix(tint,vec3(.88,1.,.917),foam*.77);
	ROUGHNESS = .192+.172*foam;
	SPECULAR = .56;
	NORMAL_MAP = vec3(.5+(r1-.5)*.825,.5+(r2-.5)*.385,1.);
	ALPHA = .75+.226*foam;
}
