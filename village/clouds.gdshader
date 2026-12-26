shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;

// A single distant layer, independent of the floating origin. Placing it at
// the far plane keeps terrain, windows and close particles in front.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float darkness;
uniform float sunset;
uniform float storm;
uniform float seconds;
varying vec3 ray;
void vertex() {
	POSITION = vec4(VERTEX.xy,CLIP_SPACE_FAR,1.);
	vec4 eye = INV_PROJECTION_MATRIX*vec4(VERTEX.xy,CLIP_SPACE_FAR,1.);
	ray = mat3(INV_VIEW_MATRIX)*eye.xyz;
}
float bank(vec2 p) {
	return texture(grain,p*.63).r*.65+texture(grain,p*1.69).r*.245+
		texture(grain,p*4.813).r*.105;
}
void fragment() {
	vec3 dir = normalize(ray);
	vec2 p = dir.xz*(.091/max(.101,dir.y+.12))+vec2(seconds*.00049,seconds*.000236);
	float density = bank(p);
	float top = bank(p+vec2(.002,-.008));
	float billow = smoothstep(.47-storm*.112,.592,density);
	float bright = smoothstep(.413,.673,density+.8*(density-top));
	float horizon = smoothstep(.014,.151,dir.y);
	float wisp = smoothstep(.564,.749,texture(grain,p*vec2(.636,2.22)).r);
	vec3 cream = mix(vec3(.806,.877,.914),vec3(1.0,.989,.943),bright);
	cream = mix(cream,vec3(.717,.759,.806),storm*.76);
	cream = mix(cream,mix(vec3(.661,.479,.562),vec3(1.,.832,.626),bright),sunset*.877);
	cream = mix(cream,vec3(.163,.233,.396)+bright*.087,darkness);
	ALBEDO = cream;
	ALPHA = horizon*clamp(billow*.95+.24*wisp,0.,.96)*(1.-darkness*.544);
}
