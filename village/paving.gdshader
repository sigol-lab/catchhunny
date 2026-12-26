shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float wet;

float tone(vec2 cell) {
	return fract(52.982*fract(dot(floor(cell),vec2(.06711056,.00583715))));
}
float line(float pos,float w,float aa) {
	return 1.-smoothstep(w-aa,w+aa,abs(pos));
}
float box(vec2 p,vec2 radius,float aa) {
	vec2 e = abs(p)-radius;
	return 1.-smoothstep(-aa,aa,max(e.x,e.y));
}
float arrow(vec2 p,float aa) {
	float head = line(p.y-abs(p.x),.153,aa)*line(p.x,.933,aa);
	return max(head,box(p-vec2(.0,1.018),vec2(.118,1.016),aa));
}
void fragment() {
	vec2 p = UV;
	int type = int(round(UV2.x));
	bool site = type==0;
	bool garage = type==1;
	bool depot = type==2;
	bool fuel = type==3;
	vec2 lot = vec2(abs(p.x),p.y);
	float center = site?10.:(depot?-1.607:(garage?-.9:0.));
	vec2 q = lot-vec2(UV2.y,center);
	vec2 size = fuel?vec2(2.18,6.16):(garage?vec2(3.32,6.18):vec2(3.061,6.08));
	float aa = clamp(max(fwidth(p.x),fwidth(p.y))*.59,.0018,.37);
	float fade = 1.-smoothstep(.014,.172,aa);
	float fine = texture(grain,p*4.21).r-.5;
	float dust = texture(grain,p*.466).r-.5;
	float cloud = texture(grain,p*.101).r-.5;
	float streak = texture(grain,p*vec2(.493,.136)).r-.5;
	float small = texture(grain,p*vec2(1.84,.119)).r-.5;
	// Scored buff slabs, with a weathered edge and aggregate.
	vec2 tile = p/vec2(1.49,1.21);
	vec2 dist = min(fract(tile),1.-fract(tile))*vec2(1.49,1.21);
	float seam = min(dist.x,dist.y);
	float gap = line(seam,.011,aa);
	float rim = line(seam-.022,.011,aa);
	float slab = .976+.112*(tone(tile)-.41)*fade+.125*cloud+.106*dust+.218*fine;
	vec3 concrete = (fuel?vec3(.648,.585,.487):vec3(.796,.659,.477))*slab;
	concrete *= 1.-.343*gap*fade+.098*rim*fade;
	float cracked = line(dust+.31*streak,.036,.028)*smoothstep(.164,.413,cloud+fine*.28)*fade;
	concrete *= 1.-.296*cracked;
	float tarmac = .926+fine*.292+dust*.144+streak*.163+cloud*.162;
	vec3 asphalt = vec3(.235,.274,.292)*tarmac;
	asphalt += vec3(.039,.042,.038)*smoothstep(.092,.328,fine);
	vec3 ink = vec3(.963,.901,.736);
	vec3 amber = vec3(.981,.575,.119);
	vec3 col = concrete;
	float road = box(q,size+vec2(.176,.159),aa);
	float paint = 0.;
	float yellow = 0.;
	if (fuel) {
		road = max(max(box(p,vec2(6.71,12.15),aa),step(14.2,p.y)),step(9.41,lot.x));
		road = max(road,smoothstep(5.96,8.33,lot.x)*line(abs(p.y)-9.95,3.6,aa));
	} else if (site) {
		float stripe = mod(p.y+1.535,3.07)-1.535;
		paint = line(lot.x-10.071,.076,aa)*line(stripe,.939,aa)*box(p-vec2(0.,10.),vec2(11.,9.36),aa);
		road = max(road,smoothstep(19.84,20.22,p.y)*.625);
		col = mix(col,COLOR.rgb*slab,box(p-vec2(0.,3.204),vec2(1.55,1.93),aa)*.869);
		paint = max(paint,line(lot.x-1.441,.064,aa)*line(p.y-3.2,1.81,aa));
		paint = max(paint,line(mod(lot.x-.216+p.y*.315,.802)-.4,.21,aa)*box(lot-vec2(5.42,18.955),vec2(1.19,.401),aa));
	} else if (depot) {
		vec2 mat = p-vec2(0.,5.941);
		col = mix(col,COLOR.rgb*slab,box(mat,vec2(5.991,2.181),aa)*.876);
		paint = max(paint,line(mod(lot.x-.127,1.286),.224,aa)*line(lot.x-2.698,1.613,aa)*line(p.y-4.584,.148,aa));
	}
	col = mix(col,asphalt,road);
	// Paired, subtly meandering tyre traces pass under the lane paint.
	float rubber = line(abs(q.x-.072*sin(p.y*.876))-.888,.131,.158+aa)*smoothstep(-6.,-.24,q.y);
	float scuff = line(length(vec2(q.x-3.028,q.y-2.783))-3.617,.106,.199+aa);
	float oil = smoothstep(.058,.362,cloud+.54*streak+.185*dust)*box(q,vec2(1.59,2.727),.543);
	col *= 1.-(.196+.198*small+.144*fine)*(rubber+.662*scuff)*road-oil*.244;
	float outline = box(q,size+vec2(.068),aa)-box(q,size-vec2(.068),aa);
	if (site) outline *= 1.-smoothstep(6.,6.06,q.y)*line(q.x,2.48,aa);
	if (fuel) {
		yellow = outline;
		paint = max(paint,arrow(vec2(q.x,sign(p.x)*p.y-7.464),aa));
	} else {
		paint = max(paint,outline);
		float mark = arrow(vec2(q.x,q.y-3.041),aa);
		if (garage) paint = max(paint,mark);
		else yellow = mark;
	}
	float worn = clamp(.914+fine*.422+.184*dust-.393*cracked-.264*rubber,0.,1.);
	col = mix(col,ink,worn*paint);
	col = mix(col,amber,worn*yellow);
	// Flush iron drain at each outside edge. Resolve slats only close up.
	vec2 drain = vec2(q.x-size.x-.349,q.y-2.157);
	float iron = box(drain,vec2(.164,.482),aa);
	float grate = box(drain,vec2(.124,.426),aa)*line(mod(drain.y,.084)-.042,.023,aa);
	col = mix(col,vec3(.183,.142,.124)*(.911+dust*.227+fine*.148),iron*fade);
	col *= 1.-.73*grate*fade;
	float damp = wet*smoothstep(-.334,.24,cloud+streak*.413+fine*.116);
	ALBEDO = col*(1.-.266*damp);
	ROUGHNESS = clamp(.862+.124*fine-.104*rubber-.32*oil-.526*damp,.155,.986);
}
