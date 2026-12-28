shader_type spatial;
render_mode cull_disabled;
uniform int quarter = 2;
uniform float rain = 0.;
uniform float frost = 0.;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tracks : repeat_disable, filter_linear_mipmap_anisotropic;
varying vec3 world;
varying float slope;
void vertex() {
	world = VERTEX;
	slope = NORMAL.y;
}
float noise(vec2 p) {
	return texture(grain,p).r-.5;
}
void fragment() {
	vec2 p = world.xz;
	float h = world.y;
	float valley = noise(p*.0037);
	float grass = noise(p*.047);
	float grit = noise(p*.874);
	float pebbles = noise(p*vec2(.31,.49));
	float distance_road = texture(tracks,(p+vec2(2280.5,1500.5))/vec2(4561.,3001.)).r;
	float meadow = smoothstep(-.27,.24,valley+grass*.32);
	float south = smoothstep(600.,1010.,p.y+valley*195.);
	float red = smoothstep(1160.,1690.,-p.x)*smoothstep(75.,510.,-p.y+135.*valley);
	float high = smoothstep(18.,68.,h+valley*16.);
	vec3 pine = mix(vec3(.31,.539,.369),vec3(.562,.73,.35),meadow);
	vec3 field = mix(pine,mix(vec3(.52,.679,.312),vec3(.845,.732,.37),meadow),south);
	field = mix(field,vec3(.64,.493,.248),red*.78);
	field = mix(field,vec3(.29,.489,.372),high*.78);
	vec3 rock = mix(vec3(.501,.481,.429),vec3(.781,.427,.231),red);
	field = mix(field,rock,1.-smoothstep(.821,.935,slope+grass*.127));
	field = mix(field,vec3(.912,.945,.907),smoothstep(66.,75.,h+valley*14.+grass*3.)*smoothstep(.84,.973,slope));
	field = mix(vec3(.882,.748,.516),field,smoothstep(.01,1.79,h+grass*.43));
	float soil = smoothstep(.48,2.4,h)*smoothstep(.78,.91,slope);
	if (quarter==0) {
		field = mix(field,vec3(.86,.91,.946),soil*smoothstep(-.44,.35,valley+.22+grass*.33)*.83);
	} else if (quarter==1) {
		field = mix(field,vec3(.709,.832,.35),soil*(.22+.15*valley));
	} else if (quarter==3) {
		field = mix(field,vec3(.809,.521,.212),soil*(.45+.19*valley));
	}
	field *= 1.+grass*.166+pebbles*.11+grit*.104;
	float t = 1.-distance_road;
	float edge = smoothstep(.426,.548,t+grass*.068+grit*.062);
	float track = 1.-smoothstep(.017,.086,abs(abs(t-.209)-.095)+grass*.01);
	vec3 gravel = mix(vec3(.777,.622,.435),vec3(.69,.478,.308),smoothstep(-.21,.31,grass+valley*.71));
	gravel *= (1.+grit*.237+pebbles*.15+grass*.082-track*.129);
	gravel += vec3(.162,.159,.148)*smoothstep(.305,.396,grit+pebbles*.25);
	gravel = mix(gravel,field,smoothstep(.23,.41,grass)*.41*(1.-track));
	// Long strata break up bare cuts, fine grit stays on the banks.
	float cliff = 1.-smoothstep(.794,.923,slope+.064*grass);
	float band = sin(h*1.74+pebbles*2.5+valley*4.);
	float scree = smoothstep(.06,.42,grit+pebbles*.39);
	field *= 1.+cliff*(band*.062-.045+.09*scree);
	vec3 tint = mix(gravel,field,edge);
	float puddles = rain*smoothstep(.07,.31,pebbles-.28*grass)*smoothstep(.91,.998,slope);
	float blanket = frost*soil*(.44+.41*edge)*(1.-track*.43);
	tint *= 1.-.137*rain-.144*puddles;
	tint = mix(tint,vec3(.862,.91,.975),blanket);
	ALBEDO = OUTPUT_IS_SRGB ? tint : pow(tint,vec3(2.2));
	ROUGHNESS = .957-.224*rain-.49*puddles;
}
