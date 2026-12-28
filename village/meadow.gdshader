shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
uniform float wind = .45;
uniform int quarter = 2;
uniform vec3 car_a;
uniform vec3 car_b;
uniform vec3 trail_a;
uniform vec3 trail_b;
uniform float rain = 0.;
varying vec3 tint;
float flattened(vec2 p,vec3 a,vec3 b) {
	if (a.z<.01) return .0;
	vec2 edge = b.xy-a.xy;
	float u = clamp(dot(p-a.xy,edge)/max(.003,dot(edge,edge)),0.,1.);
	float d = distance(p,a.xy+u*edge);
	return (1.-smoothstep(a.z*.47,a.z,d))*(1.-.74*u);
}
void vertex() {
	vec3 spot = MODEL_MATRIX[3].xyz;
	float phase = dot(spot.xz,vec2(.37,.185))+TIME*1.73;
	float distance_eye = distance(spot,CAMERA_POSITION_WORLD);
	float growth = (1.-smoothstep(12.,21.,distance_eye))*smoothstep(.0,1.,INSTANCE_CUSTOM.x);
	float blade = UV.y;
	float press = max(flattened(spot.xz,car_a,trail_a),flattened(spot.xz,car_b,trail_b));
	float gust = sin(phase)+.37*sin(phase*.42+TIME*.61);
	VERTEX.y *= (1.-press*.879)*growth*(quarter==0?.65:1.);
	VERTEX.xz *= growth;
	VERTEX.x += growth*(press*.147+gust*wind*.081)*blade*blade;
	VERTEX.z += growth*blade*blade*cos(phase)*.035;
	vec3 summer = mix(vec3(.203,.381,.209),vec3(.691,.796,.342),blade);
	vec3 autumn = mix(vec3(.359,.283,.128),vec3(.875,.66,.212),blade);
	vec3 winter = mix(vec3(.433,.45,.343),vec3(.901,.906,.864),blade);
	tint = (quarter==0?winter:(quarter==3?autumn:summer)) * (.78+.31*INSTANCE_CUSTOM.y);
	tint *= 1.-rain*.14-press*.17;
}
void fragment() {
	ALBEDO = OUTPUT_IS_SRGB ? tint : pow(tint,vec3(2.2));
	ROUGHNESS = .91;
}
