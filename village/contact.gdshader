shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never;
varying vec2 properties;
varying float dist;

void vertex() {
	properties = INSTANCE_CUSTOM.xy;
	dist = length((MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz);
}

void fragment() {
	vec2 v = abs(UV*2.-1.);
	float circle = length(v);
	float box = length(max(vec2(.0),v-.48))+.48;
	float r = mix(circle,box,properties.y);
	float falloff = 1.-smoothstep(.11+.39*properties.y,1.,r);
	ALBEDO = vec3(.068,.048,.037);
	ALPHA = properties.x*falloff*(1.-smoothstep(28.,43.5,dist));
}
