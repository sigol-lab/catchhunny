shader_type spatial;
render_mode blend_mix, depth_draw_never, unshaded, cull_disabled;
uniform float seconds = 0.;
varying vec4 trace;
varying float camera_gap;
void vertex() {
	trace = INSTANCE_CUSTOM;
	camera_gap = length((MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz);
}
float disc(vec2 p, vec2 center, vec2 scale) {
	return length((p-center)/scale);
}
void fragment() {
	vec2 p = UV*2.-1.;
	float age = max(0.,seconds-trace.y);
	float mask = 0.;
	float step_size = max(.014,fwidth(p.x)*.54);
	vec3 tone = vec3(.245,.227,.19);
	float life = 14.;
	if (trace.x<1.5) {
		float cut;
		if (trace.x<.5) {
			float pad = disc(p,vec2(0.,.27),vec2(.79,.61));
			vec2 toes = vec2(abs(p.x),p.y);
			cut = min(pad,min(disc(toes,vec2(.59,-.3),vec2(.215,.245)),disc(toes,vec2(.217,-.588),vec2(.186,.27))));
		} else {
			float toe = disc(p,vec2(0.,-.331),vec2(.736,.613));
			float heel = disc(p,vec2(0.,.59),vec2(.691,.383));
			cut = min(toe,heel);
		}
		mask = (1.-smoothstep(.68-step_size,1.+step_size,cut))*.87;
		tone = mix(vec3(.344,.39,.433),vec3(.171,.246,.341),smoothstep(-.4,.81,p.y));
	} else if (trace.x<3.5) {
		float groove = smoothstep(.69,.9,abs(p.x));
		float tread = sin((p.y-abs(p.x)*.56)*16.);
		float fade = 1.-smoothstep(.06,.48,fwidth(p.y));
		float blocks = smoothstep(-.66,.19,tread);
		mask = (1.-groove) * (.51+.22*fade*blocks+.2*smoothstep(.45,.64,abs(p.x)));
		if (trace.x<2.5) tone = vec3(.211,.284,.376);
		if (trace.x>2.5) life = 7.6;
	} else {
		mask = pow(1.-smoothstep(.07,1.,abs(p.x)),1.3);
		tone = vec3(.27,.143,.078);
		life = 6.;
	}
	float cutoff = 1.-smoothstep(.68*life,life,age);
	ALBEDO = tone;
	ALPHA = mask*cutoff*trace.z*(1.-smoothstep(19.,32.,camera_gap));
}
