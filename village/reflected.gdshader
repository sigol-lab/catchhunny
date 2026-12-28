shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled;
varying vec4 lamp;
varying float distance_to_camera;
varying float ahead;
void vertex() {
	lamp = INSTANCE_CUSTOM;
	ahead = VERTEX.z + 0.5;
	distance_to_camera = length((MODELVIEW_MATRIX * vec4(VERTEX,1.)).xyz);
}
void fragment() {
	vec2 p = UV*2.-1.;
	float r = length(p);
	float core = 1.-smoothstep(.02,.87,r);
	float halo = 1.-smoothstep(.24,1.,r);
	// The soft part remains under a dry lamp, with a subtle elongated
	// glint on the road that breaks up toward the observer.
	float flute = max(.0,1.-abs(p.x)*5.2) * (.71+.29*sin(p.y*87.+sin(p.x*23.)));
	float film = (.36*core*core+.14*core+.059*halo+.15*flute*core);
	// The lane is parallel to local +Z. Spread the pair of headlamp
	// footprints away from the bumper and soften the far ends.
	if (lamp.a < 0.0) {
		float edge = abs(p.x) / (.21 + .79*ahead);
		float length_fade = smoothstep(.0,.14,ahead)*(1.-smoothstep(.17,1.,ahead));
		film = (.42*(1.-smoothstep(.07,.97,edge))+.13*flute)*length_fade;
	}
	ALBEDO = lamp.rgb;
	ALPHA = abs(lamp.a) * film * (1.-smoothstep(24.,45.,distance_to_camera));
}
