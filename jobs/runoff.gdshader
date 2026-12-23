shader_type spatial;
render_mode unshaded, depth_draw_never;
uniform vec3 splash_left;
uniform vec3 splash_right;
uniform float clock;
varying vec2 pt;

float noise(vec2 p) {
	return sin(p.x*1.73+cos(p.y*3.17))*.41+cos(p.x*3.52+sin(p.y*4.12))*.24
		+cos(p.y*2.84+p.x*.73)*.22+sin(p.y*8.03-p.x*6.89)*.13;
}
float waves(vec3 impact) {
	float d = length(pt-impact.xy);
	float wave = abs(fract(d*4.33-clock*1.98+noise(pt*3.17)*.18)-.5);
	return (1.-smoothstep(.02,.137,wave))*(1.-smoothstep(.0,1.28,d))*impact.z*(.31+.22*noise(pt*6.89+clock*.55));
}
void vertex() {
	pt = VERTEX.xz;
}
void fragment() {
	vec2 p = abs(pt);
	float n = noise(pt*1.7)+noise(pt*4.)*.35;
	float runoff = length(vec2((p.x-1.73)*.454,p.y*.344))-.83;
	float pool = 1.-smoothstep(.01,.028,runoff-.226*n);
	float wet = 1.-smoothstep(.0,.016,runoff-.247*n-.159);
	float flecks = noise(pt*19.);
	float roll = noise(pt*vec2(1.78,5.77)+vec2(clock*.41,clock*.343));
	float reflect = smoothstep(.42,.86,roll+n*.23);
	float ripples = max(waves(splash_left),waves(splash_right));
	float film = smoothstep(.58,.962,n+flecks*.362);
	vec3 tint = mix(vec3(.19,.339,.382),vec3(.488,.754,.791),.4+.46*pool+.14*n);
	tint = mix(tint,vec3(.96,1.,1.),clamp(.55*reflect+film*.44+ripples,0.,1.));
	float alpha = .17*wet + pool*(.36+.1*film+.19*reflect)+.75*ripples;
	// Two long stainless channels beside the pad, recessed black slots.
	vec2 gutter = vec2(abs(p.x-2.384),p.y);
	if (gutter.x<.133 && gutter.y<3.48) {
		float steel = .65 + .12*roll;
		float holes = smoothstep(.01,.021,abs(fract((pt.y+.051)*7.9)-.5)-.16);
		if(gutter.x<.109 && gutter.y<3.44 && abs(fract(pt.y*.873)-.5)>.015) {
			steel = mix(.15,steel,holes);
		}
		if(gutter.x>.121 || gutter.y>3.47) {steel=.29;}
		tint = vec3(.84,.974,1.)*steel;
		alpha = .946;
	}
	ALBEDO = OUTPUT_IS_SRGB ? tint : pow(tint,vec3(2.2));
	ALPHA = min(alpha,1.);
}
