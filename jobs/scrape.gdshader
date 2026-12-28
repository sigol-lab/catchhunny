shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never;
uniform vec3 center;
uniform vec3 along;
uniform vec3 above;
uniform float radius = .61;
varying vec3 delta;

void vertex() {
	delta = VERTEX - center;
	VERTEX += NORMAL*.0023;
}
void fragment() {
	vec2 p = vec2(dot(delta,along),dot(delta,above))/radius;
	float mask = 1.-smoothstep(.31,.975,length(delta)/radius);
	float jitter = .056*sin(9.*p.x)+.017*sin(29.*p.x);
	float seam = abs(p.y+.137*p.x+jitter);
	float wire = 1.-smoothstep(.011,.031+fwidth(p.y),seam);
	float scratch = 1.-smoothstep(.014,.076,abs(p.y+.06*cos(11.*p.x)-.143));
	float wear = (1.-smoothstep(.11,.42,abs(p.y)))*.59;
	float feather = (.74+.26*sin(59.*p.x+87.*p.y));
	ALBEDO = mix(vec3(.139,.108,.092),vec3(.832,.819,.733),clamp(wire+scratch*.87,0.,1.));
	ROUGHNESS = .62;
	METALLIC = .47;
	ALPHA = mask*clamp(wire+scratch*.72+wear*feather,.0,.86);
}
