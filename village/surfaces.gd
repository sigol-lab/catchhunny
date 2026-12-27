extends RefCounted
## Surfaces are anchored to the island, even while the origin is rebased.
const Coast = preload("res://village/coast.gd")
enum { GRASS, SAND, WATER, ASPHALT, SHOULDER, FIELDS, LANE, WHEAT, LAVENDER, LEAVES, FURROWS, TIDE, PLAZA }
static var grain: ImageTexture
static var shader: Shader
static var finishes := {}
static var wet := 0.
static var snow := 0.
static var quarter := 2

static func calendar(n: int):
	if n==quarter: return
	quarter = n
	for mat in finishes.values(): mat.set_shader_parameter("quarter",n)

static func weather(rain: float,frost: float):
	if is_equal_approx(rain,wet) and is_equal_approx(frost,snow): return
	wet = rain
	snow = frost
	for mat in finishes.values():
		mat.set_shader_parameter("wet",rain)
		mat.set_shader_parameter("snow",frost)

static var chart: ImageTexture
const TINT := ["78a566","efd099","449fad","666e72","c6ac86","9dc678","656c72"]
var site
var buffers := {}
const PROGRAM := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform int surface;
uniform float wet;
uniform float snow;
uniform int quarter = 2;
uniform vec4 base : source_color;
float noise_at(vec2 p) {
	return texture(grain,p).r-0.5;
}
float tile(vec2 v) {
	return fract(52.982*fract(dot(floor(v),vec2(.06711056,.00583715))));
}
float edge_aa(float x,float width,float aa) {
	return 1.-smoothstep(width-aa,width+aa,abs(x));
}
vec3 blocks(vec2 p,float grain0,float coarse,vec3 base_col,float variation) {
	vec2 block = vec2(.428,.231);
	vec2 uv = p/block;
	uv.x+=mod(floor(uv.y),2.)*.5;
	vec2 dist = min(fract(uv),1.-fract(uv))*block;
	float s = min(dist.x,dist.y);
	float fade = 1.-smoothstep(.012,.079,max(fwidth(p.x),fwidth(p.y)));
	float mortar = (1.-smoothstep(.003,.009,s+grain0*.002))*fade;
	float glint = (1.-smoothstep(.005,.013,s))*fade*(1.-mortar);
	float shade = tile(uv);
	vec3 bricks = mix(vec3(.925,.796,.714),vec3(1.,1.047,1.02),shade);
	vec3 tint = mix(base_col,base_col*bricks,variation*(.28+.72*fade));
	return tint*(1.-mortar*.364+glint*.117+grain0*.16+coarse*.096);
}
// The original, clipped street triangles own paint, gutter joints and
// zebra crossings as well. No lane decals fight the asphalt at a distance.
float junction(vec2 p,bool east) {
	float d;
	if (east) {
		d = min(min(abs(abs(p.x)-670.),abs(abs(p.x)-395.)),abs(abs(p.x)-195.));
		if (p.y>-195. && p.y<177.) {
			d = min(d,min(min(abs(p.x+124.),abs(p.x+20.)),min(abs(p.x-100.),abs(p.x-158.))));
		}
	} else {
		d = min(min(abs(p.y+450.),abs(p.y-440.)),min(abs(p.y+186.),abs(p.y-168.)));
		d = min(d,abs(p.y+12.));
		if (abs(p.x)<205.) { d=min(d,min(abs(p.y+106.),abs(p.y-86.))); }
	}
	return d;
}
vec3 square_tiles(vec2 p,float grit,float detail) {
	vec2 q = p - vec2(0.,.54);
	float d = length(q);
	float a = atan(q.y,q.x);
	float fade = 1.-smoothstep(.015,.145,fwidth(d));
	float aa = clamp(fwidth(d)*.56,.002,.08);
	vec3 color = blocks(p,grit,detail,vec3(.829,.689,.535),.95);
	vec3 stone = vec3(.993,.917,.727);
	vec3 border = vec3(.513,.305,.205);
	float outside = min(14.5-abs(p.x),7.2445-abs(p.y-.1));
	if (d<6.54) {
		float row = floor(d*4.);
		float sectors = 8.*max(1.,floor(1.+row*.5));
		vec2 unit = vec2(d*4.,a*sectors/6.283185+mod(row,2.)*.5);
		vec2 edge = min(fract(unit),1.-fract(unit));
		float joists = (1.-smoothstep(.003,.031,min(edge.x,edge.y)))*fade;
		float red = tile(unit)*fade+(1.-fade)*.54;
		color = mix(vec3(.855,.57,.399),vec3(1.,.791,.554),red*.96);
		if (row==20. || row==24.) { color = stone; }
		if (row==23. || row==26.) { color = mix(color,border,.754); }
		if (row==21. || row==22.) {
			float leaf = length(vec2((d-5.49)*6.42,(fract(a*5.09296)-.5)*3.1));
			color = mix(color,stone,1.-smoothstep(.737,.91,leaf));
		}
		float rim = max(edge_aa(d-5.,.039,aa),edge_aa(d-5.246,.034,aa));
		color = mix(color,border,rim*.81);
		color *= 1.-.218*joists+grit*.097+detail*.081;
		// Honeycomb inlay with a double band around the well.
		float hex = max(abs(q.x),dot(abs(q),vec2(.5,.8660254)));
		if (hex<2.137) {
			color = mix(color,vec3(.845,.474,.269),.56);
			float line = max(edge_aa(hex-1.89,.053,aa),edge_aa(hex-2.097,.037,aa));
			color = mix(color,stone,line);
		}
	}
	if (outside<.272) {
		color = mix(color,stone*(1.+grit*.103),.762);
		color *= 1.-.229*edge_aa(outside-.21,.018,aa);
	}
	return color;
}
vec3 meadow(vec2 p,vec3 col,float detail,float field,float grit) {
	float soil = smoothstep(-0.33,0.23,field+detail*0.34);
	vec3 sunlit = vec3(1.125,1.052,0.87);
	col *= mix(vec3(0.74,0.923,1.025),sunlit,soil);
	float tuft = noise_at(p*vec2(3.6,1.815)+.079*grit);
	float path = smoothstep(.231,.395,detail+grit*.414);
	col *= 1.+.184*field+.193*detail+.178*grit+.226*tuft;
	col = mix(col,vec3(.791,.754,.381),path*.23);
	float blades = noise_at(p*vec2(1.69,0.536)+detail*0.022);
	col += vec3(0.091,0.092,0.019)*smoothstep(0.24,0.42,blades+0.151*field);
	return col;
}
void fragment() {
	vec2 p = UV;
	float detail = noise_at(p * 0.085);
	float field = noise_at(p * 0.0071);
	float grit = noise_at(p * 0.493);
	vec3 col = base.rgb;
	ROUGHNESS = 0.91;
	if (surface==12) {
		col = square_tiles(p,grit,detail);
	} else if (surface==4 && COLOR.r<.5) {
		// The pavement clipper owns coverage. Blend the outer few inches
		// of paths back into the same meadow without another ground plane.
		float rut = 1.-smoothstep(.079,.172,abs(abs(UV2.x)-.446)+grit*.061);
		float pebbles = noise_at(p*2.726);
		float sand = smoothstep(.112,.341,grit*.294+pebbles);
		col *= 1.+field*.148+detail*.218+grit*.176+pebbles*.161-rut*.087;
		col += vec3(.094,.096,.072)*sand;
		float outside = abs(UV2.x)+.131*detail+.148*grit+.096*pebbles;
		if (COLOR.g<.5) outside += .963*(1.-smoothstep(0.,.049,UV2.y));
		if (COLOR.b<.5) outside += .852*smoothstep(.946,1.,UV2.y);
		vec3 green = vec3(.470588,.647059,.4);
		if (!OUTPUT_IS_SRGB) green = vec3(.18782,.376262,.132868);
		col = mix(col,meadow(p,green,detail,field,grit),smoothstep(.709,.965,outside));
		ROUGHNESS = .936;
	} else if (surface==11) {
		// The same continuous shore as the physical barriers. A thin
		// shallow-water band covers the 10 m height grid at sea level.
		float d = -UV2.x-5.5;
		float surge = .36*sin(TIME*1.16+field*4.+p.y*.33+p.x*.24)+detail*.49+grit*.28;
		float shore_wet = smoothstep(-1.55,.42,d+surge);
		vec2 drift = vec2(TIME*.013,TIME*.007);
		float water = noise_at(p*vec2(.035,.19)+drift)+noise_at(p*vec2(.091,.21)-drift);
		vec3 sand = vec3(.885,.75,.526)*(1.+detail*.16+field*.12+grit*.18);
		vec3 surf = base.rgb*(1.+field*.19+water*.3);
		surf += vec3(.18,.24,.225)*smoothstep(.38,.66,water);
		surf = mix(surf,vec3(.432,.79,.745),.71*(1.-smoothstep(.3,4.48,d)));
		col = mix(sand*(1.-.21*shore_wet),surf,smoothstep(-.21,.96,d+surge));
		float froth = (1.-smoothstep(.076,.41,abs(d+surge-.51)))*(.58+grit);
		col += vec3(.51,.48,.41)*froth;
		ROUGHNESS = mix(.91,.39,shore_wet);
	} else if(surface>=7) {
		float plant = sin(UV2.x*5.77+detail*0.35)*0.5+0.5;
		float light = smoothstep(0.31,0.69,plant);
		vec3 stem = surface==10 ? vec3(0.26,0.122,0.051) : vec3(0.109,0.244,0.056);
		col = mix(stem,col,0.15+0.85*light);
		col *= 1.0+0.16*field+0.13*detail+0.29*grit;
	} else if(surface==0 || surface==5) {
		col = meadow(p,col,detail,field,grit);
		if (surface==5) {
			col *= 1.0+0.087*sin(p.x*2.0+p.y*0.61);
		}
	} else if(surface==2) {
		vec2 drift = vec2(TIME*.012,TIME*.007);
		float wave1 = noise_at(p*vec2(.034,.137)+drift);
		float wave2 = noise_at(p*vec2(.082,.203)-drift);
		float ripple = noise_at(p*vec2(.34,.89)+drift*1.3);
		float water = wave1+wave2;
		float shore = 8.05-abs(p.x-62.);
		float foam = 1.-smoothstep(.14,.96,shore+.37*water+.2*ripple);
		float shallow = 1.-smoothstep(.43,3.98,shore+detail*.39);
		float view_angle = pow(1.-clamp(dot(NORMAL,VIEW),.0,1.),3.);
		vec3 depth = mix(base.rgb*vec3(.75,.894,.974),vec3(.432,.764,.66),shallow);
		depth *= 1.+.094*field+water*.179;
		vec3 reflected = mix(vec3(.355,.529,.478),vec3(.758,.902,.975),smoothstep(-.3,.3,water));
		col = mix(depth,reflected,view_angle*.569);
		col += vec3(.173,.234,.219)*smoothstep(.438,.653,water+ripple*.33);
		col += vec3(.353,.39,.345)*foam*smoothstep(-.062,.434,ripple+water);
		ROUGHNESS = .287+water*.12;
		NORMAL = normalize(NORMAL+vec3(wave1*.198,ripple*.084,wave2*.108));
	} else if(surface==3 || surface==6) {
		float off = abs(UV2.x);
		bool city = surface==6 && COLOR.b<.5;
		bool east = COLOR.r<.5;
		float road = city ? (COLOR.g<.5?4.75:5.75) : 5.6;
		float aa = clamp(fwidth(UV2.x)*.63,.004,.17);
		float dl = clamp(fwidth(UV2.y)*.61,.008,.34);
		float worn = 1.-smoothstep(.038,.524,abs(abs(off-road*.49)-.816)+.07*grit);
		float edge = smoothstep(road-1.16,road,off+detail*.68);
		float grainy = noise_at(p*4.033);
		float tar = noise_at(p*.455+.031*detail);
		float crack = (1.-smoothstep(.0,.062,abs(tar+.096*sin(p.x*.285)+detail*.23)))*smoothstep(.151,.318,field+detail*.38);
		float fade = 1.-smoothstep(.019,.157,aa);
		float dry = noise_at(p*vec2(.524,.176));
		float pepper = smoothstep(.092,.324,grainy);
		col *= 1.+detail*.154+field*.115+grit*.153+grainy*.314+dry*.13-worn*.109+pepper*.146-.155*crack*fade;
		float clearance = city?junction(p,east):15.;
		col = mix(col,col*vec3(1.28,1.146,.984),edge*smoothstep(5.74,6.23,clearance));
		float open = smoothstep(5.93,6.14,clearance);
		float outside = edge_aa(off-road+.584,.065,aa)*open;
		float dash = edge_aa(mod(UV2.y,5.2)-2.6,1.489,dl);
		float spine = edge_aa(off,.082,aa)*dash*smoothstep(8.96,9.038+dl,clearance);
		float chalk = .812+grit*.194+grainy*.294-.211*crack;
		if (city || surface==3) {
			float limit = city ? smoothstep(10.,11.,abs(p.x-62.)) : 1.;
			float stop = 0.;
			float crossing = 0.;
			if (city) {
				stop = edge_aa(clearance-8.98,.146,dl)*smoothstep(.072,.179,east?UV2.x:-UV2.x)*(1.-smoothstep(road-.79,road-.55,off));
				if (abs(p.x)<187. && abs(p.y)<154.) {
					float zebra = edge_aa(mod(UV2.x+.571,1.142)-.571,.319,aa);
					crossing = edge_aa(clearance-7.35,.925,dl)*zebra*(1.-smoothstep(road-.82,road-.606,off));
				}
				float channel = smoothstep(road-.402-aa,road-.391+aa,off)*smoothstep(5.74,6.,clearance);
				vec3 concrete = vec3(.685,.656,.592)*(1.+grit*.14+grainy*.184+dry*.11);
				concrete *= 1.-.267*edge_aa(mod(UV2.y,1.22)-.61,.012,dl)*fade;
				concrete *= 1.-.326*edge_aa(off-road+.366,.018,aa)*fade;
				col = mix(col,concrete,channel);
			}
			float paint = max(max(stop,crossing),outside);
			col = mix(col,vec3(.96,.93,.836),clamp(1.03*chalk*paint*limit,0.,1.));
			col = mix(col,vec3(1.,.724,.257),clamp(chalk*spine*limit,0.,1.));
		}
		ROUGHNESS = .762+grit*.14+grainy*.176-worn*.064;
	} else {
		col *= 1.0+0.17*field+0.135*detail+0.21*grit;
	}
	if (quarter!=2 && (surface==0 || surface==5 || surface==9 || surface==10)) {
		float cover = smoothstep(-.37,.34,.747*field+grit*.47+detail*.618);
		if (quarter==0) {
			col = mix(col,vec3(.835,.91,.924)*(1.+grit*.137+field*.114),.197+cover*.445);
		} else if (quarter==1) {
			col = mix(col,vec3(.636,.783,.336)*(.961+grit*.143),.11+cover*.254);
		} else {
			col = mix(col,vec3(.875,.561,.243)*(.85+detail*.132),.186+cover*.444);
		}
	}
	// Existing forecast drives the finish, no second clock or extra geometry.
	if (wet>.003 && (surface==3 || surface==6 || surface==12 || surface==4)) {
		float low = smoothstep(-.045,.232,detail+.31*field+.14*grit);
		float puddle = smoothstep(.132,.376,detail+.081*grit-.21*field)*wet;
		vec2 drift = vec2(.082,-.063)*TIME;
		float ripple = noise_at(p*.974+drift)+noise_at(p*1.29-drift);
		float rake = pow(1.-max(dot(NORMAL,VIEW),0.),3.);
		vec3 sky = mix(vec3(.319,.427,.473),vec3(.625,.719,.744),field+.5);
		col *= 1.-wet*(.186+low*.138);
		col = mix(col,sky*(1.+ripple*.122),puddle*(.091+.283*rake));
		ROUGHNESS = mix(ROUGHNESS,.163+.065*ripple,(.233*wet+.768*puddle));
	} else if (snow>.003 && surface!=2 && surface!=11) {
		float cover = smoothstep(-.327,.175,.876*detail+grit*.459+field*.441);
		if (surface==3 || surface==6) {
			float edge = smoothstep(3.3,5.29,abs(UV2.x)+.514*detail);
			cover *= .128+.842*edge;
		} else if (surface==12 || surface==4) {
			cover *= .326;
		} else if (surface==1) {
			cover *= .134;
		}
		vec3 dusting = vec3(.881,.934,.923)*(1.+grit*.097+detail*.041);
		col = mix(col,dusting,cover*snow*.877);
	}
	ALBEDO = col;
}
"""

static func noise_texture() -> ImageTexture:
	if not grain:
		var n := FastNoiseLite.new()
		n.seed = 65732
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = 0.045
		n.fractal_octaves = 5
		n.fractal_gain = 0.57
		var image := n.get_seamless_image(256,256,false,false,0.24)
		image.generate_mipmaps()
		grain = ImageTexture.create_from_image(image)
	return grain

static func paper() -> ImageTexture:
	if not chart:
		var n := FastNoiseLite.new()
		n.seed = 3127
		n.frequency = 0.019
		n.fractal_octaves = 5
		var image := n.get_image(768,512)
		# One-channel image reused for the island, water and town plan.
		image.generate_mipmaps()
		chart = ImageTexture.create_from_image(image)
	return chart

func material(mode: int) -> ShaderMaterial:
	if finishes.has(mode): return finishes[mode]
	if not shader:
		shader = Shader.new()
		shader.code = PROGRAM
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("grain",noise_texture())
	mat.set_shader_parameter("surface",mode)
	mat.set_shader_parameter("snow",snow)
	mat.set_shader_parameter("quarter",quarter)
	mat.set_shader_parameter("wet",wet)
	finishes[mode] = mat
	mat.set_shader_parameter("base",Color("ffefce" if mode==PLAZA else TINT[WATER] if mode==TIDE else Coast.FIELD_TINT[mode-WHEAT] if mode>=WHEAT else TINT[mode]))
	return mat

func buffer(mode: int) -> SurfaceTool:
	if not mode in buffers:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_normal(Vector3.UP)
		buffers[mode] = st
	return buffers[mode]

func point(st: SurfaceTool,p: Vector2,y: float,lane:=Vector2.ZERO,section:=Color.WHITE):
	st.set_color(section)
	st.set_uv(p)
	st.set_uv2(lane)
	st.add_vertex(Vector3(p.x,y,p.y))

func polygon(outline: PackedVector2Array,mode: int,y: float):
	var st := buffer(mode)
	var tri := Geometry2D.triangulate_polygon(outline)
	for i in tri:
		point(st,outline[i],y)

func ribbon(path: PackedVector2Array,half_width: float,y: float,mode: int):
	var st := buffer(mode)
	var closed := path[0]==path[-1]
	var prev_left := Vector2.ZERO
	var prev_right := Vector2.ZERO
	var length := 0.0
	var prior := 0.0
	for i in path.size():
		var a: Vector2 = path[i-1] if i else path[-2] if closed else path[0]
		var b: Vector2 = path[i+1] if i+1<path.size() else path[1] if closed else path[-1]
		var across := a.direction_to(b).orthogonal()*half_width
		var left := path[i]+across
		var right := path[i]-across
		if i:
			length += path[i-1].distance_to(path[i])
			point(st,prev_left,y,Vector2(-half_width,prior))
			point(st,left,y,Vector2(-half_width,length))
			point(st,right,y,Vector2(half_width,length))
			point(st,prev_left,y,Vector2(-half_width,prior))
			point(st,right,y,Vector2(half_width,length))
			point(st,prev_right,y,Vector2(half_width,prior))
		prior = length
		prev_left = left
		prev_right = right

# Street, trail and shoulder triangles share a grade. Cut the footprint of
# earlier surfaces out of later ones, even for a diagonal or through trail.
# Changing height by millimetres leaves the two materials fighting at range.
const GRADE := -0.0025
var city_masks := []
var streets: Array[Rect2] = []
var verges: Array[Rect2] = []

func uncovered(outline: PackedVector2Array) -> Array[PackedVector2Array]:
	var bounds := Rect2(outline[0],Vector2.ZERO)
	for p in outline:
		bounds = bounds.expand(p)
	var parts: Array[PackedVector2Array] = [outline]
	for mask in city_masks:
		if not bounds.intersects(mask[0]):
			continue
		var cut: Array[PackedVector2Array] = []
		for part in parts:
			cut.append_array(Geometry2D.clip_polygons(part,mask[1]))
		parts = cut
		if parts.is_empty():
			break
	city_masks.append([bounds,outline])
	return parts

func lane(a: Vector2,b: Vector2,width: float,edge: float):
	var axis := a.direction_to(b)
	var normal := axis.orthogonal()
	var side := normal.abs()
	var half_span := side*width*.5
	var region := Rect2(a-half_span,b-a+half_span*2.)
	streets.append(region)
	var st := buffer(LANE)
	var section := Color(axis.y,1. if width>10. else 0.,0.)
	for part in uncovered(rectangle(region)):
		for i in Geometry2D.triangulate_polygon(part):
			var delta: Vector2 = part[i]-a
			point(st,part[i],GRADE,Vector2(delta.dot(normal),delta.dot(axis)),section)
	# Two narrow rims only. No dirt slab beneath the whole carriageway.
	var size := b-a+side*edge
	verges.append(Rect2(region.position-side*edge,size))
	verges.append(Rect2(a+half_span,size))

func trail(a: Vector2,b: Vector2,width: float):
	var axis := a.direction_to(b)
	var length := a.distance_to(b)
	if length<.01: return
	var side := axis.orthogonal()*width*.5
	var section := Color(0.,1. if on_asphalt(a,.14) else 0.,1. if on_asphalt(b,.14) else 0.)
	var st := buffer(SHOULDER)
	for part in uncovered(PackedVector2Array([a+side,b+side,b-side,a-side])):
		for j in Geometry2D.triangulate_polygon(part):
			var v: Vector2 = part[j]-a
			point(st,part[j],GRADE,Vector2(v.dot(side)/side.length_squared(),v.dot(axis)/length),section)

func on_asphalt(p: Vector2,radius: float) -> bool:
	for rect in streets:
		if rect.grow(radius).has_point(p):
			return true
	return false

func crop(patch: Dictionary):
	var corners: PackedVector2Array = patch.outline
	var st := buffer(WHEAT+int(patch.kind))
	# A patch's own coordinates keep the furrows aligned with the bend.
	for j in [0,1,2,0,2,3]:
		var local: Vector2 = corners[j]-patch.mid
		point(st,corners[j],-0.015,Vector2(local.dot(patch.side),local.dot(patch.axis)))

func terrain(s):
	site = s
	Coast.prepare()
	var sea := Rect2(-Coast.EXTENT-Vector2.ONE*940,Coast.EXTENT*2+Vector2.ONE*1880)
	polygon(rectangle(sea),WATER,-0.106)
	for coastline in [Coast.Country.rim,Coast.Country.lagoon]:
		var edge: PackedVector2Array = coastline.duplicate()
		if coastline==Coast.Country.lagoon:
			edge.reverse()
		var strip := PackedVector2Array()
		for k in edge.size()-1:
			var along := (edge[k-1] if k else edge[-2]).direction_to(edge[k+1])
			strip.append(edge[k]-along.orthogonal()*5.5)
		strip.append(strip[0])
		ribbon(strip,10.,-.038,TIDE)
	var shape := Coast.shore.slice(0,Coast.shore.size()-1)
	for x in [-1600,70]:
		var bank := Rect2(x,-820,1654 if x<0 else 1530,1640)
		for section in Geometry2D.intersect_polygons(shape,rectangle(bank)):
			polygon(section,GRASS,-0.02)
	# Beach and tidal band meet the same line as the solid shore.
	ribbon(Coast.shore,9.8,-0.017,SAND)
	ribbon(Coast.shore,1.77,-0.016,SHOULDER)
	for i in range(1,Coast.shore.size()):
		var a := Coast.shore[i-1]
		var b := Coast.shore[i]
		if not Coast.Islet.rail(s,a,b): Coast.Country.barrier(s,a,b)
	Coast.Islet.ground(self,s)
	for i in Coast.roads.size():
		var route: PackedVector2Array = Coast.roads[i]
		ribbon(route,6.51,-0.014,SHOULDER)
		ribbon(route,5.6,(-0.009 if i%2 else -0.0085) if i else -0.007,LANE if i else ASPHALT)
		for j in range(1,route.size()):
			var a := route[j-1]
			var b := route[j]
			s.game.village.index.reserve((a+b)*0.5,(b-a).abs()+Vector2.ONE*10.6,"해안 순환도로는 비워 두세요",true)
	for patch in Coast.fields:
		crop(patch)
	for place in Coast.STOPS:
		var stop: Vector2 = place[2]
		var slip: Vector2 = place[1].lerp(stop,0.58)
		ribbon(PackedVector2Array([place[1],slip]),5.12,-0.011,SHOULDER)
		polygon(rectangle(Rect2(slip-Vector2(7.5,4.7),Vector2(15,9.4))),LANE,-0.006)
		s.game.village.index.reserve(slip,Vector2(15,9.4),"전망대 주차칸이에요",true)

static func rectangle(rect: Rect2) -> PackedVector2Array:
	return PackedVector2Array([rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)])

func finish():
	polygon(rectangle(Rect2(-14.5,-7.1445,29.,14.489)),PLAZA,.006)
	for strip in verges:
		for part in uncovered(rectangle(strip)):
			polygon(part,SHOULDER,GRADE)
	city_masks.clear()
	streets.clear()
	verges.clear()
	for mode in buffers:
		var builder: SurfaceTool = buffers[mode]
		var node := MeshInstance3D.new()
		node.name = "Terrain"+str(mode)
		node.mesh = builder.commit()
		node.material_override = material(mode)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		site.land.add_child(node)
	buffers.clear()
