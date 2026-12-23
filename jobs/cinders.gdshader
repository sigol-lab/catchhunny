shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, skip_vertex_transform, fog_disabled;
uniform float phase;
uniform float fuel = 1.;
uniform float indoors;
varying float brilliance;
varying float kind;

void vertex() {
	vec2 seed = UV2;
	kind=COLOR.r;
	float age = fract(phase+seed.x+TIME*(.48+.447*seed.y));
	vec3 base = VERTEX;
	vec3 center = vec3(0.);
	float size = .02;
	float spin = phase+seed.y*79.;
	vec3 tangent = vec3(.0,1.,.0);
	if (kind>.5){
		// Drag slows the ascent and carries the last hot flecks downwind.
		float v = 1.39+.755*seed.y;
		float lift = v*age-.716*age*age;
		float wobble = spin+age*6.98;
		float swing = .068+.09*seed.x;
		float height = (.42+.58*fuel)*(1.-.366*indoors);
		center=vec3(cos(wobble)*swing+.116*age,(.12+lift)*height,sin(wobble)*swing*.87);
		tangent=vec3(-sin(wobble)*swing*6.98+.116,(v-1.432*age)*height,cos(wobble)*swing*6.06);
		float flicker = .721+.279*cos(spin+TIME*26.);
		brilliance=smoothstep(.04,.17,age)*(1.-smoothstep(.55,.971,age))*fuel*flicker;
		size = (.0041+.0042*seed.y)*(1.-age*.469)*mix(1.,.79,indoors);
	} else {
		float r = .265*sqrt(seed.x);
		center = vec3(cos(spin)*r,.037+seed.y*.051,sin(spin)*r);
		size = .025+.024*seed.y;
		brilliance = (.566+.22*sin(spin+TIME*5.6)+.212*sin(spin*7.31+TIME*7.3))*sqrt(fuel);
	}
	vec3 eye = (MODELVIEW_MATRIX*vec4(center,1.)).xyz;
	vec2 drift = (MODELVIEW_MATRIX*vec4(tangent,0.)).xy;
	vec2 axis = normalize(drift+vec2(.00001,.00001));
	vec2 plane = vec2(-axis.y,axis.x)*base.x+axis*base.y*(kind>.5?2.83:1.);
	VERTEX = eye + vec3(plane*size*length(MODELVIEW_MATRIX[0].xyz),0.);
}
void fragment() {
	vec2 p = UV*2.-1.;
	float d = length(p);
	float edge = 1.-smoothstep(.21,.98,d);
	ALBEDO = mix(vec3(1.,.176,.024),vec3(1.,.709,.157),kind*edge);
	ALPHA = brilliance*edge;
}
