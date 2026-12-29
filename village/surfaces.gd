extends RefCounted
## Surfaces are anchored to the island, even while the origin is rebased.
const Maps = preload("res://village/surface_maps.gd")
const Coast = preload("res://village/coast.gd")
enum { GRASS, SAND, WATER, ASPHALT, SHOULDER, FIELDS, LANE, WHEAT, LAVENDER, LEAVES, FURROWS, TIDE, PLAZA }
static var grain: ImageTexture
static var shader: Shader
static var finishes := {}
static var wet := 0.
static var snow := 0.
static var night := 0.
static var quarter := 2

static func calendar(n: int):
	if n==quarter: return
	quarter = n
	for mat in finishes.values(): mat.set_shader_parameter("quarter",n)

static func weather(rain: float,frost: float,dark: float):
	if is_equal_approx(rain,wet) and is_equal_approx(frost,snow) and is_equal_approx(dark,night): return
	night = dark
	wet = rain
	snow = frost
	for mat in finishes.values():
		mat.set_shader_parameter("wet",rain)
		mat.set_shader_parameter("snow",frost)
		mat.set_shader_parameter("night",dark)

static var chart: ImageTexture
const TINT := ["78a566","efd099","449fad","666e72","c6ac86","9dc678","656c72"]
var site
var runs := preload("res://village/road_profile.gd").new()
var buffers := {}
const PROGRAM := """
shader_type spatial;
render_mode cull_disabled;
#include "res://village/horizon.gdshaderinc"
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D crushed : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mineral : repeat_enable, filter_linear_mipmap;
uniform sampler2D turf : repeat_enable, filter_linear_mipmap_anisotropic;
uniform int surface;
uniform float wet;
uniform float snow;
uniform int quarter = 2;
uniform vec4 base : source_color;
uniform vec4 grass_base : source_color;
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
	float px = clamp(.5*max(fwidth(p.x),fwidth(p.y)),.001,.08);
	float mortar = (1.-smoothstep(.006-px,.006+px,s+grain0*.003))*fade;
	float glint = (1.-smoothstep(.005,.013,s))*fade*(1.-mortar);
	float shade = mix(.51,tile(uv),fade);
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
vec3 meadow(vec2 p,vec3 col,float detail,float field,float grit,out vec2 slope) {
	float soil = smoothstep(-0.33,0.23,field+detail*0.34);
	vec3 sunlit = vec3(1.125,1.052,0.87);
	col *= mix(vec3(0.74,0.923,1.025),sunlit,soil);
	float tuft = noise_at(p*vec2(3.6,1.815)+.079*grit);
	float path = smoothstep(.231,.395,detail+grit*.414);
	col *= 1.+.176*field+.121*detail+.131*grit+.091*tuft;
	col = mix(col,vec3(.791,.754,.381),path*.23);
	float sprigs = noise_at(p*vec2(1.69,0.536)+detail*0.022);
	col += vec3(0.091,0.092,0.019)*smoothstep(0.24,0.42,sprigs+0.151*field);
	vec4 blades = texture(turf,p*.346);
	vec4 clump = texture(turf,vec2(p.y,-p.x)*.189+vec2(.21,.367));
	float mix0 = smoothstep(-.267,.239,detail+grit*.29);
	float leaves = mix(blades.b,clump.b,.28+.43*mix0)-.451;
	col *= vec3(.921,.965,.916)*(1.+.562*leaves+.098*(blades.a-.5));
	col += vec3(.11,.075,.014)*smoothstep(.664,.978,blades.a)*mix0;
	slope = (blades.rg-.5)*.728+vec2(.5-clump.g,clump.r-.5)*.388;
	return col;
}
vec3 seasonal(vec3 col,float detail,float field,float grit) {
	float cover = smoothstep(-.37,.34,.747*field+grit*.47+detail*.618);
	if (quarter==0) {
		col = mix(col,vec3(.835,.91,.924)*(1.+grit*.137+field*.114),.197+cover*.445);
	} else if (quarter==1) {
		col = mix(col,vec3(.636,.783,.336)*(.961+grit*.143),.11+cover*.254);
	} else {
		col = mix(col,vec3(.875,.561,.243)*(.85+detail*.132),.186+cover*.444);
	}
	return col;
}
void fragment() {
	vec2 p = UV;
	float detail = noise_at(p * 0.085);
	float field = noise_at(p * 0.0071);
	float grit = noise_at(p * 0.493);
	vec3 col = base.rgb;
	float runoff = 0.;
	float verge = 0.;
	vec2 slope = vec2(0.);
	ROUGHNESS = 0.91;
	if (surface==12) {
		col = square_tiles(p,grit,detail);
		vec4 clay = texture(mineral,p*.47);
		vec2 q = p/vec2(.428,.231);
		q.x += mod(floor(q.y),2.)*.5;
		vec2 edge = (fract(q)-.5)*vec2(.428,.231);
		float fade = 1.-smoothstep(.009,.059,max(fwidth(p.x),fwidth(p.y)));
		vec2 lip = smoothstep(vec2(.189,.091),vec2(.211,.114),abs(edge));
		float paving = smoothstep(6.52,6.62,length(p-vec2(0.,.54)));
		slope = .71*(clay.rg-.5)+.322*lip*sign(edge)*fade*paving;
		col *= vec3(.996,.973,.955)*(.982+.548*(clay.b-.5)+.121*(clay.a-.5)+.098*field);
		ROUGHNESS = .804+.12*clay.a;
	} else if (surface==4 && COLOR.r<.5) {
		// The pavement clipper owns coverage. Blend the outer few inches
		// of paths back into the same meadow without another ground plane.
		float rut = 1.-smoothstep(.079,.172,abs(abs(UV2.x)-.446)+grit*.061);
		vec4 gravel = texture(crushed,p*.205);
		float pebbles = noise_at(p*2.726)*.61+(gravel.b-.5);
		slope = (gravel.rg-.5)*1.11;
		float sand = smoothstep(.112,.341,grit*.294+pebbles);
		col *= 1.+field*.148+detail*.218+grit*.176+pebbles*.161-rut*.087;
		col += vec3(.094,.096,.072)*sand;
		// Fade only free ends. Taper the noise to zero at the true edge,
		// including corners, so gravel never cuts a square out of the grass.
		float border = abs(UV2.x);
		if (COLOR.g<.5) border = max(border,1.-smoothstep(0.,.067,UV2.y));
		if (COLOR.b<.5) border = max(border,smoothstep(.933,1.,UV2.y));
		float fray = .21*detail+.186*grit+.134*pebbles;
		verge = smoothstep(.63,.958,border+fray*(1.-smoothstep(.71,.96,border)));
		vec2 turf_slope;
		vec3 green = meadow(p,grass_base.rgb,detail,field,grit,turf_slope);
		if (quarter!=2) green = seasonal(green,detail,field,grit);
		col = mix(col,green,verge);
		slope = mix(slope,turf_slope,verge);
		ROUGHNESS = mix(.936,.91,verge);
	} else if (surface==4 && COLOR.g<.5) {
		// Slabs at the pavement boundary use the existing clipped shoulder.
		// UV2.x runs away from the curb even where a trail cuts the strip.
		float width = UV2.x;
		float z = UV2.y;
		vec4 aggregate = texture(mineral,p*.472);
		float aa = clamp(fwidth(z)*.51,.0019,.15);
		float side = clamp(fwidth(width)*.57,.002,.21);
		float groove = edge_aa(mod(z,1.18)-.59,.012,aa);
		float lip = edge_aa(width-.148,.011,side);
		float trim = smoothstep(.13-side,.13+side,width);
		vec3 chalk = mix(vec3(.81,.772,.674),vec3(.658,.594,.522),trim);
		chalk *= (.966+.117*detail+.47*(aggregate.b-.5)+.091*grit);
		chalk *= 1.-.319*groove-.382*lip-.183*edge_aa(width,.041,side);
		vec2 along = vec2(z,width);
		vec3 border = blocks(along,grit,detail,vec3(.763,.596,.462),1.);
		float urban = 1.-smoothstep(178.,198.,max(abs(p.x),abs(p.y)*1.11));
		col = mix(chalk,border,trim*urban*.926);
		col *= 1.-.26*lip;
		float weeds = smoothstep(.51,.761,width+.21*grit+.164*detail+.076*(aggregate.a-.5));
		col = mix(col,vec3(.442,.539,.271)*(.946+.139*field+.238*grit),weeds*.783);
		slope = (aggregate.rg-.5)*.86;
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
		col = meadow(p,col,detail,field,grit,slope);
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
		vec3 crest = mat3(VIEW_MATRIX)*vec3(wave1*.186+ripple*.061,0.,wave2*.128);
		NORMAL = normalize(NORMAL+crest);
		vec3 ray = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
		vec3 reflected = skyline(ray,1.927+wet*1.051);
		col = mix(depth,reflected*vec3(.817,.931,.973),.054+view_angle*.478);
		EMISSION = reflected*(.041+.082*view_angle);
		col += vec3(.173,.234,.219)*smoothstep(.438,.653,water+ripple*.33);
		col += vec3(.353,.39,.345)*foam*smoothstep(-.062,.434,ripple+water);
		ROUGHNESS = .287+water*.12;
	} else if(surface==3 || surface==6) {
		float off = abs(UV2.x);
		bool city = surface==6 && COLOR.b<.5;
		bool east = COLOR.r<.5;
		float road = city ? (COLOR.g<.5?4.75:5.75) : 5.6;
		float aa = clamp(fwidth(UV2.x)*.63,.004,.17);
		float dl = clamp(fwidth(UV2.y)*.61,.008,.34);
		vec4 chips = texture(crushed,p*.265);
		vec4 patch = texture(crushed,p.yx*.059+vec2(.196,.73));
		float grainy = chips.b-.5;
		float clearance = city?junction(p,east):24.;
		float free = smoothstep(5.91,8.57,clearance);
		float line_side = off-road*.495+.116*noise_at(vec2(UV2.y*.014,2.8));
		float tyre = abs(abs(line_side)-.843);
		float worn = (1.-smoothstep(.028,.339,tyre+.097*grit))*(.61+.39*free);
		float wash = smoothstep(road-1.18,road,off+detail*.313+grit*.151)*free;
		float fade = 1.-smoothstep(.019,.16,max(aa,dl));
		float dry = noise_at(vec2(UV2.x*.813,UV2.y*.146));
		float crack = smoothstep(.115,.647,patch.a)*(.21+.79*smoothstep(-.169,.243,detail+.48*field+.174*wash))*fade;
		// A darker strip where hot asphalt was laid, lighter exposed fines
		// at the edges. No overlays, even at a junction or under the paint.
		float repair = smoothstep(.116,.172,detail+grit*.064-.148*field+.043*grainy);
		float grit_light = smoothstep(.104,.345,grainy);
		col = mix(col,vec3(.33,.367,.383),city?.627:.527);
		col *= 1.+detail*.087+field*.134+grit*.162+grainy*.813+dry*.148;
		col *= 1.-(.103+.084*dry)*worn+.123*grit_light-.097*repair-.31*crack;
		col = mix(col,col*vec3(1.292,1.16,1.017),wash);
		col += vec3(.073,.064,.048)*grit_light*wash;
		float open = smoothstep(5.93,6.14,clearance);
		float abrasion = .023*grainy+.03*grit;
		float outside = edge_aa(off-road+.584+abrasion,.067,aa)*open;
		float dash = edge_aa(mod(UV2.y,5.2)-2.6+abrasion,1.489,dl);
		float spine = edge_aa(off+abrasion,.088,aa)*dash*smoothstep(8.96,9.038+dl,clearance);
		float chipped = smoothstep(.124,.339,.81*grainy-.52*grit+.184*detail);
		float chalk = clamp(.86+grit*.184+grainy*.288-.49*crack-.66*chipped-.109*worn,.14,1.);
		float channel = 0.;
		float ink = 0.;
		if (city || surface==3) {
			float limit = city ? smoothstep(10.,11.,abs(p.x-62.)) : 1.;
			float stop = 0.;
			float crossing = 0.;
			if (city) {
				// Choose only the lane approaching the intersection. Positive
				// cross distance is on the left of the increasing road axis.
				float sense = junction(p+(east?vec2(1.,0.):vec2(0.,1.)),east)-clearance;
				float approach = smoothstep(.018,.148,sense*UV2.x);
				stop = edge_aa(clearance-8.98+abrasion,.146,dl)*approach*(1.-smoothstep(road-.79,road-.55,off));
				if (abs(p.x)<187. && abs(p.y)<154.) {
					float zebra = edge_aa(mod(UV2.x+.571,1.142)-.571+abrasion,.319,aa);
					crossing = edge_aa(clearance-7.35,.925,dl)*zebra*(1.-smoothstep(road-.82,road-.606,off));
					// A tapered diamond in advance of the pedestrian crossing.
					// End the mark before the shortest filling-station apron at 12.375 m.
					float diamond = abs(off-2.24)+abs(clearance-10.947)*.58;
					stop = max(stop,edge_aa(diamond-.654+abrasion,.088,max(aa,.58*dl))*approach);
				}
				channel = smoothstep(road-.405-aa,road-.394+aa,off)*smoothstep(5.74,6.,clearance);
				float joint = edge_aa(mod(UV2.y,1.18)-.59,.012,dl);
				vec3 concrete = vec3(.608,.592,.544)*(1.+grit*.111+grainy*.329+dry*.077);
				concrete *= 1.-.337*joint*fade-.437*edge_aa(off-road+.366,.021,aa)*fade;
				concrete *= 1.-.198*edge_aa(off-road+.029,.039,aa)-.133*repair;
				col = mix(col,concrete,channel);
			}
			float paint = max(max(stop,crossing),outside);
			ink = max(paint,spine)*chalk*limit;
			col = mix(col,vec3(.968,.944,.871),chalk*paint*limit);
			col = mix(col,vec3(1.,.683,.179),clamp(chalk*spine*limit*1.151,0.,1.));
		}
		runoff = .123*wash+.047*worn-.131*ink-.184*channel;
		ROUGHNESS = clamp(.801+grit*.14+grainy*.26-worn*.102-.094*ink-.14*crack,.42,.942);
		slope = (chips.rg-.5)*(.973-.539*ink-.337*channel)*(1.-.729*wet);
	} else {
		col *= 1.0+0.17*field+0.135*detail+0.21*grit;
	}
	if (quarter!=2 && (surface==0 || surface==5 || surface==9 || surface==10)) {
		col = seasonal(col,detail,field,grit);
	}
	// Existing forecast drives the finish, no second clock or extra geometry.
	if (wet>.003 && (surface==3 || surface==6 || surface==12 || surface==4)) {
		float low = smoothstep(-.045,.232,detail+.31*field+.14*grit);
		float basin = noise_at(p*.038);
		float pool = .672*basin+.532*detail+.078*grit-.156*field+runoff;
		float rain = wet*(1.-verge);
		float puddle = smoothstep(.096,.314,pool)*rain;
		vec2 drift = vec2(.082,-.063)*TIME;
		float ripple = noise_at(p*.974+drift)+noise_at(p*1.29-drift);
		float rake = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
		float footprint = max(fwidth(p.x),fwidth(p.y));
		vec2 drop = rain_ripple(p,TIME,footprint);
		slope = mix(slope, drop+vec2(.018,-.015)*ripple,puddle);
		vec3 top = normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(slope.x,0.,slope.y));
		vec3 ray = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,top);
		vec3 sky = rain_sky(ray,puddle);
		col *= 1.-rain*(.218+low*.178);
		float reflection = puddle*(.114+.394*rake);
		col = mix(col,sky*(.937+ripple*.113),reflection);
		EMISSION = sky*reflection*.327;
		ROUGHNESS = mix(ROUGHNESS,.151+.057*ripple,.232*rain+.768*puddle);
	} else if (snow>.003 && surface!=2 && surface!=11) {
		float cover = smoothstep(-.327,.175,.876*detail+grit*.459+field*.441);
		if (surface==3 || surface==6) {
			float edge = smoothstep(3.3,5.29,abs(UV2.x)+.514*detail);
			cover *= .128+.842*edge;
		} else if (surface==12 || surface==4) {
			cover *= mix(.326,1.,verge);
		} else if (surface==1) {
			cover *= .134;
		}
		vec3 dusting = vec3(.881,.934,.923)*(1.+grit*.097+detail*.041);
		col = mix(col,dusting,cover*snow*.877);
	}
	if (surface==0 || surface==3 || surface==4 || surface==5 || surface==6 || surface==12) {
		NORMAL = normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(slope.x,0.,slope.y)*(1.-.46*snow));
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
	Maps.pavement(mat)
	Maps.sky(mat)
	mat.set_shader_parameter("night",night)
	mat.set_shader_parameter("turf",Maps.tile("meadow"))
	mat.set_shader_parameter("grass_base",Color(TINT[GRASS]))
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
var verges: Array[Array] = []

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
	runs.lane(a,b,width*.5)
	var st := buffer(LANE)
	var section := Color(axis.y,1. if width>10. else 0.,0.)
	for part in uncovered(rectangle(region)):
		for i in Geometry2D.triangulate_polygon(part):
			var delta: Vector2 = part[i]-a
			point(st,part[i],GRADE,Vector2(delta.dot(normal),delta.dot(axis)),section)
	# Two narrow rims only. No dirt slab beneath the whole carriageway.
	var size := b-a+side*edge
	verges.append([Rect2(region.position-side*edge,size),region.position,-side,axis])
	verges.append([Rect2(a+half_span,size),a+half_span,side,axis])

func trail(a: Vector2,b: Vector2,width: float):
	var axis := a.direction_to(b)
	var length := a.distance_to(b)
	if length<.01: return
	var side := axis.orthogonal()*width*.5
	runs.lane(a,b,width*.5,false)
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
	# Match the gravel mask in tools/terrain.gd. Continuous distance also
	# covers the long bridges where the terrain texture ends at the water.
	for i in Coast.Country.roads.size():
		var width := 12.4 if i<=Coast.Country.SPOKES.size() else 7.72
		runs.route(Coast.Country.roads[i],width*.53,false)
	for i in Coast.roads.size():
		var route: PackedVector2Array = Coast.roads[i]
		runs.route(route,5.6)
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
		var st := buffer(SHOULDER)
		for part in uncovered(rectangle(strip[0])):
			for i in Geometry2D.triangulate_polygon(part):
				var delta: Vector2 = part[i]-strip[1]
				point(st,part[i],GRADE,Vector2(delta.dot(strip[2]),delta.dot(strip[3])),Color(1,0,1))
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
