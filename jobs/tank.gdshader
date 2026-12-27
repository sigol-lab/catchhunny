shader_type spatial;
render_mode cull_disabled, blend_mix, depth_prepass_alpha;
uniform vec4 tint : source_color = vec4(0.2,0.75,0.8,0.58);
uniform vec3 extent = vec3(1.0);
uniform vec2 slope = vec2(0.0);
uniform float fill = 0.8;
varying float depth0;
varying vec3 panel;
void vertex() {
	vec2 p = VERTEX.xz / extent.xz;
	float t = clamp(VERTEX.y/extent.y+0.5, 0.0, 1.0);
	float level = clamp(fill + dot(slope,p) + sin(p.x*8.0+p.y*4.0+TIME*3.1)*0.007,0.02,1.0);
	VERTEX.y = extent.y*(t*level-0.5);
	depth0 = 1.0-t;
	panel = VERTEX;
	if (NORMAL.y>0.7) NORMAL = normalize(vec3(-slope.x*extent.y/extent.x,1.0,-slope.y*extent.y/extent.z));
}
void fragment() {
	float fresnel = pow(1.0-abs(dot(normalize(VIEW),normalize(NORMAL))),2.0);
	float caustic = 0.5 + 0.5*sin(panel.x*22.0+sin(panel.z*21.0+TIME)+panel.y*14.0+TIME*2.0);
	ALBEDO = tint.rgb*(1.0-0.33*depth0)+vec3(0.05,0.09,0.1)*caustic;
	EMISSION = vec3(0.22,0.27,0.28)*fresnel+vec3(0.17)*(1.0-smoothstep(0.0,0.04,depth0));
	ROUGHNESS = 0.17;
	SPECULAR = 0.54;
	ALPHA = tint.a + 0.1*fresnel;
}
