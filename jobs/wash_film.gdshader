shader_type spatial;
render_mode unshaded, depth_draw_never;

uniform mat4 to_truck;
uniform vec4 patches[24];
uniform bool brushing;
uniform float clock;
varying vec3 position_in_truck;
varying vec3 face;

float hash21(vec2 p) {
	vec3 p3 = fract(p.xyx * vec3(.1031,.1030,.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(hash21(cell),hash21(cell+vec2(1,0)),f.x),
		mix(hash21(cell+vec2(0,1)),hash21(cell+vec2(1)),f.x),f.y);
}

void vertex() {
	mat4 local = to_truck * MODEL_MATRIX;
	position_in_truck = (local*vec4(VERTEX,1.)).xyz;
	face = normalize(mat3(local)*NORMAL);
	// Small reverse-Z bias for the second pass on the same painted panel.
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX,1.);
	POSITION.z += .000006 * POSITION.w;
}

void fragment() {
	float best = 100.;
	float state = 0.;
	vec2 uv = vec2(0.);
	float seed = 0.;
	float end = brushing ? 3. : 2.;
	for (int i=0; i<24; i++) {
		vec4 layer = patches[i];
		bool side = i%12<7;
		vec3 d = position_in_truck-layer.xyz;
		float depth = side ? d.x : d.z;
		float facing = side ? face.x*sign(layer.x) : face.z*sign(layer.z);
		if (facing<.045 || abs(depth)>.34 || layer.w>=end+1.) {
			continue;
		}
		vec2 delta = vec2(side ? d.z : d.x,d.y);
		float dist = dot(delta*vec2(.92,1.05),delta*vec2(.92,1.05)) + depth*depth*.17;
		if (dist<best) {
			best = dist;
			state = layer.w;
			seed = float(i)*11.174;
			uv = delta;
		}
	}
	if (best>.247) {discard;}
	vec2 p = uv+vec2(seed,0.);
	float cake = noise(p*9.3)*.61+noise(p*27.4)*.28+noise(p*113.1)*.11;
	float speckle = noise(p*156.18);
	float radius = sqrt(best) + (.5-cake)*.274;
	float dirt = 1.-smoothstep(.233,.266,radius);
	dirt += smoothstep(.743,.93,speckle)*(1.-smoothstep(.3,.41,radius))*.81;
	dirt = clamp(dirt,0.,1.)*min(1.,(1.-smoothstep(.69,1.,state))*1.6);
	float scrub = brushing ? smoothstep(1.,2.,state) : 0.;
	float flush = clamp(state-(end-1.),0.,1.);
	// Start at the impact and spread out, then wash from top to bottom.
	float cap = mix(-.04,.323,sqrt(clamp(state,0.,1.)));
	float patch = 1.-smoothstep(cap-.035,cap,radius);
	float clean = 1.-smoothstep(.34-flush*.83,.45-flush*.83,uv.y+cake*.06);
	float lines = noise(vec2(p.x*57.,seed));
	float drip = smoothstep(.51,.86,lines)*smoothstep(.0,.22,-uv.y);
	drip *= 1.-smoothstep(.11,.286,abs(uv.x));
	float run = noise(vec2(p.x*57.,(p.y+clock*.148)*5.7));
	drip *= smoothstep(.05,.8,state)*smoothstep(.12,.69,run)*(1.-smoothstep(.3,.45,-uv.y));
	float lather = max(patch,drip)*clean;
	vec2 beads = vec2(p.x*45.,(p.y+.012*clock)*35.);
	vec2 q = fract(beads)-.5+vec2(hash21(floor(beads)+.27),hash21(floor(beads)+12.1))*.28-.14;
	float bubble = length(q)*mix(.78,1.77,hash21(floor(beads)));
	float shine = (1.-smoothstep(.007,.107,abs(bubble-.289)))*smoothstep(-.3,.3,q.y-q.x);
	float swirl = sin(84.*p.y+6.*sin(p.x*9.+cake*.55));
	vec3 clay = mix(vec3(.32,.16,.095),vec3(.71,.445,.245),cake*.82+speckle*.18);
	vec3 cream = mix(vec3(.628,.824,.91),vec3(1.),clamp(cake+.29*speckle+.38*shine,.0,1.));
	vec3 wiped = mix(vec3(.204,.815,.766),vec3(.923,1.,.974),.35+.33*cake+.25*swirl);
	vec3 suds = mix(cream,wiped,scrub);
	float wet = (1.-smoothstep(end,end+1.,state))*smoothstep(.0,.5,flush);
	wet *= (1.-smoothstep(.23,.35,radius))*(.14+shine*.72+run*.21);
	vec3 tint = mix(vec3(.78,.96,1.),clay,dirt);
	tint = mix(tint,suds,lather);
	ALBEDO = OUTPUT_IS_SRGB ? tint : pow(tint,vec3(2.2));
	ALPHA = max(max(dirt*.93,lather*(.97-.15*scrub)),wet);
}
