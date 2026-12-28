shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 tint : source_color = vec3(1., .86, .63);
uniform float strength = 1.;
varying vec3 window;

void vertex() {
	window = INSTANCE_CUSTOM.xyz;
}

float mullion(float u) {
	float frame = 1.-smoothstep(.405,.485,abs(u-.5));
	return frame * (.22+.78*smoothstep(.006,.029,abs(abs(u-.5)-.147)));
}

void fragment() {
	float pane = mullion(UV.x);
	float alpha;
	if(COLOR.g<.5){
		float slat = smoothstep(.009,.047,abs(UV.y-.548));
		float wash = smoothstep(.028,.161,UV.y)*(1.-smoothstep(.854,.983,UV.y));
		alpha = wash*(.041+.204*pane*(.34+.66*slat));
	} else {
		// Each slice goes from the floor to the top of its sash.
		float falloff = smoothstep(.015,.58,UV.y)*(1.-smoothstep(.84,1.,UV.y));
		float shafts = .68+.12*sin(UV.x*34.+window.y)+.14*sin(UV.x*91.+window.y*8.);
		vec2 seed = UV*vec2(22.,16.)+vec2(window.y+TIME*.092,TIME*.167);
		float pick = fract(sin(dot(floor(seed),vec2(12.93,17.321)))*938.151);
		vec2 position = fract(seed)-.5-.22*vec2(sin(TIME*.72+pick*60.),cos(TIME*.5+pick*31.));
		float fleck = (1.-smoothstep(.004,.052,length(position)))*smoothstep(.923,.98,pick);
		alpha = window.z*falloff*pane*(.031*shafts+.37*fleck);
	}
	ALBEDO = tint;
	ALPHA = min(.42,strength*window.x*alpha);
}
