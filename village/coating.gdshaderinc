// Linear vertex pigment and baked contact occlusion. Material class and
// local flexibility live in UV. One opaque pass for all parts of a model.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
// Packed linear surface fields. The interior atlas and the two sky probes
// are sRGB; they are shared by all windows regardless of instance count.
uniform sampler2D tile_timber : repeat_enable, filter_linear_mipmap;
uniform sampler2D tile_trunk : repeat_enable, filter_linear_mipmap;
uniform sampler2D tile_crown : repeat_enable, filter_linear_mipmap;
uniform sampler2D tile_render : repeat_enable, filter_linear_mipmap;
uniform sampler2D rooms : source_color, repeat_disable, filter_linear_mipmap;
#include "res://village/horizon.gdshaderinc"
uniform bool coach = false;
uniform bool alpine = false;
// 1 = all customisable surfaces, 2 = sofa seat covers only.
uniform int fabric = 0;
uniform vec4 accent : source_color = vec4(0.);
uniform int quarter = 2;
uniform float shop_power = 1.;
uniform float wind = .45;
uniform vec3 car_a;
uniform vec2 cushion = vec2(0.);
uniform vec3 car_b;
uniform float wet : hint_range(0, 1) = 0.;
uniform float snow : hint_range(0, 1) = 0.;
varying vec3 local;
varying vec3 local_normal;
varying vec3 dye;

#ifdef CLEAR_SIGHT
// Only tall scenery uses this branch. Skip both the shadow pass and any
// other camera (map, preview, title screen) without testing scene geometry.
global uniform vec4 hunny_sight;
varying flat float clear_depth;
#endif

void vertex() {
#ifdef CLEAR_SIGHT
	vec3 delta_eye = INV_VIEW_MATRIX[3].xyz - hunny_sight.xyz;
	clear_depth = (dot(delta_eye, delta_eye) < .0025 && PROJECTION_MATRIX[3].w == .0)
		? hunny_sight.w-.28 : -1.;
#endif
	local = VERTEX;
	local_normal = NORMAL;
	// Only the pegs and roots stay still. Negative tags on the small sky
	// models are reserved for wing beats, outside the paint-mask range.
	if (UV.x>11.85 && UV.x<12.15 && UV.y>.0001) {
		float phase = TIME*(2.91+wind)+MODEL_MATRIX[3].x*.95;
		VERTEX.z += UV.y*(.7+wind)*(.71+sin(phase+VERTEX.x*3.)*.88);
		VERTEX.y += UV.y*.36*sin(phase+VERTEX.x*5.);
	}
	if (UV.x<.1 && UV.y<-.04 && UV.y>-.071) {
		bool small_wing = UV.y<-.058;
		float phase = TIME*(small_wing?31.4:10.31)+MODEL_MATRIX[3].z*.44;
		float turn = (small_wing?.56:.04) + sin(phase)*(small_wing?.86:.67);
		VERTEX.y += sin(turn)*abs(local.x);
		VERTEX.x *= cos(turn);
	}

	if (abs(cushion.x)+abs(cushion.y)>.001 && UV.x>11.5 && UV.x<12.5) {
		float edge = smoothstep(.32,1.17,abs(local.x));
		float hold = mix(cushion.x,cushion.y,smoothstep(-.27,.27,local.x));
		VERTEX.x += sign(local.x)*.041*edge*hold;
		VERTEX.y += hold*(.059*edge-.033*(1.-edge))*smoothstep(-.48,.17,local.y);
		VERTEX.z *= 1.-edge*hold*.046;
	}
	dye = OUTPUT_IS_SRGB ? 1.055*pow(max(COLOR.rgb,vec3(0.00004)),vec3(0.416667))-.055 : COLOR.rgb;
	// Splash phases are baked per bead, so the entire arc is one draw.
	if (UV.x>13.7 && UV.x<14.4 && UV.y>.001) {
		float f = fract(2.44*TIME+8.*UV.y);
		VERTEX.y += f*(1.-f)*(.347+UV.y*4.38);
		VERTEX.xz += normalize(VERTEX.xz)*(.123*f-.062);
	}
	if ((UV.x>5.7 && UV.x<6.4) || (UV.x>10.7 && UV.x<11.4) || (UV.x>20.7 && UV.x<22.4)) {
		float wave = TIME*1.79+MODEL_MATRIX[3].x*0.57+MODEL_MATRIX[3].z*0.34;
		float gust = (.749+.251*sin(TIME*.647+local.z))*(.54+wind);
		// Deflect low leaves only. Rigid trunks, traffic and furniture use
		// their untouched local coordinates, even in a passing squall.
		if (UV.y>.001 && VERTEX.y<.86 && (car_a.z>0. || car_b.z>0.)) {
			vec2 p = (MODEL_MATRIX*vec4(VERTEX,1.)).xz;
			float nearby = min(distance(p,car_a.xy)-car_a.z,distance(p,car_b.xy)-car_b.z);
			float press = (1.-smoothstep(-.42,.0,nearby))*smoothstep(.0,.19,VERTEX.y);
			VERTEX.y *= 1.-press*.67;
			VERTEX.x += press*.061;
		}
		VERTEX.xz += vec2(sin(wave+local.y)+.304*cos(wave*2.01+local.z),cos(wave*.68+local.x))*UV.y*gust;
	}
}

// UV2 is local to a pane. The point on the back wall moves more quickly
// than a shelf next to the glass. Half-texel gutters grow with mip level.
vec3 interior(int id,vec2 tc,vec3 view_local,vec3 wall_normal) {
	vec3 right = normalize(cross(vec3(0.,1.,0.),wall_normal));
	vec2 look = vec2(-dot(view_local,right),view_local.y);
	look /= max(.484,abs(dot(view_local,wall_normal)));
	float lod = clamp(log2(max(.99,461.*length(fwidth(tc)))),0.,5.);
	float pad = .009+.679*exp2(lod)/512.;
	vec2 tile = vec2(.25,.5);
	vec2 corner = vec2(float(id)*.25,0.);
	vec2 wall = clamp(tc+look*.181,vec2(pad),vec2(1.-pad));
	vec2 plants = clamp(tc+look*.062,vec2(pad),vec2(1.-pad));
	vec3 back = textureLod(rooms,corner+wall*tile,lod).rgb;
	vec4 front = textureLod(rooms,corner+(plants+vec2(0.,1.))*tile,lod);
	return mix(back,front.rgb,front.a);
}

void fragment() {
#ifdef CLEAR_SIGHT
	float z = -VERTEX.z;
	if (z < clear_depth) {
		// Cut out an elliptical tunnel to the subject. Widen near the eye
		// when entering a canopy, taper at the subject, keep the edges in
		// the same opaque batch using an ordered screen-space feather.
		float envelope = smoothstep(.0, .55, clear_depth-z);
		float width = mix(1.4,2.33,1.-smoothstep(1.2,4.,z));
		float d = length(VERTEX.xy * vec2(.8,1.));
		float edge = smoothstep(width-.35,width+.2,d);
		float noise = fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))));
		if ((1.-edge)*envelope > noise) discard;
	}
#endif
	int type = int(UV.x+.5);
	float depth_snow = alpine ? 1. : snow;
	int season = alpine ? 0 : quarter;
	vec3 n = abs(local_normal);
	vec2 p = n.y>max(n.x,n.z) ? local.xz : (n.x>n.z ? local.zy : local.xy);
	vec2 relief = vec2(0.);
	float small = texture(grain,p*1.3).r-.5;
	float broad = texture(grain,p*.142).r-.5;
	vec3 col = dye;
	if (fabric>0) {
		if (UV.y < (fabric==2 ? -.104 : -.08)) {
			float value = dot(col,vec3(.229,.654,.117));
			col = accent.rgb*(.528+.758*value);
		}
	} else if (coach && type==15) {
		col = accent.rgb*(.718+.338*min(1.,dot(col,vec3(.282,.567,.151))*1.5));
	} else if (!coach && accent.a>.0 && type!=3 && type!=7 && type!=8 && type!=10 && type!=13 && (type<16 || type>20) && type!=27) {
		float light = dot(col,vec3(.285,.574,.141));
		float chroma = max(max(col.r,col.b),col.g)-min(min(col.r,col.b),col.g);
		float mask = smoothstep(.036,.162,chroma)*(1.-smoothstep(.797,.951,light));
		col = mix(col,accent.rgb*(.447+light),mask*(type==1?.45:.83));
	}
	float rough = .62;
	float metal = 0.;
	SPECULAR = .5;
	if (type==1 || type==24 || type==25) {
		bool vertical = type==24;
		vec2 board = vertical ? p.yx : p;
		vec4 wood = texture(tile_timber,board*vec2(.572,.933));
		float seam = 0.;
		if (type==25) {
			// Painted weatherboards have a shadow line under each lap.
			float a = clamp(fwidth(p.y)*.51,.001,.08);
			float y = mod(p.y+.01,.237);
			float edge = min(y,.237-y);
			float fade = 1.-smoothstep(.019,.096,a);
			seam = (1.-smoothstep(.007-a,.008+a,edge))*fade;
			float lip = 1.-smoothstep(.014,.056,y);
			col *= (1.+.117*(y/.237-.5)-.117*lip*fade-.294*seam);
			relief.y -= seam*.178;
		}
		col *= 1.+(wood.b-.5)*(type==25?.312:.495)+.062*(wood.a-.5)+broad*.117+small*.047;
		relief += (vertical ? wood.gr : wood.rg)*.663-vec2(.3315);
		rough = .665+(wood.b-.5)*.218;
	} else if (type==20) {
		vec4 bark = texture(tile_trunk,p*vec2(1.122,.643));
		float moss = bark.a*(1.-smoothstep(.36,1.72,local.y+broad*.47));
		col = mix(col*(.988+.98*(bark.b-.461)+.178*broad),vec3(.295,.369,.151),.672*moss);
		relief = (bark.rg-.5)*1.495;
		rough = .917;
	} else if (type==23 || type==28) {
		bool brick = type==23;
		vec2 size = brick ? vec2(.337,.126) : vec2(.553,.263);
		vec2 unit = p/size;
		unit.x += mod(floor(unit.y),2.)*.5;
		float variance = fract(52.982*fract(dot(floor(unit),vec2(.06711056,.00583715))))-.5;
		vec4 render = texture(tile_render,p*.67);
		vec2 inside = fract(unit)-.5;
		vec2 edge = (.5-abs(inside))*size+vec2(render.b-.5)*.01;
		float px = clamp(max(fwidth(p.x),fwidth(p.y))*.53,.001,.06);
		float fade = 1.-smoothstep(.013,.052,px);
		float s = min(edge.x,edge.y);
		float mortar = 1.-smoothstep(.006-px,.006+px,s);
		float worn = 1.-smoothstep(.009-px,.017+px,s);
		col *= 1.+variance*fade*.245+(render.b-.5)*.562+(render.a-.5)*.127+broad*.156;
		vec3 joint = brick ? vec3(.813,.716,.603) : vec3(.364,.337,.291);
		col = mix(col,joint,mortar*fade*(brick?.659:.82));
		relief = (render.rg-.5)*1.282+sign(inside)*(1.-smoothstep(vec2(.002),vec2(.02),edge))*.269*fade;
		col *= 1.-.093*worn*fade;
		rough = .884;
	} else if ((type>=16 && type<=19) || type==27) {
		vec3 ray = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
		float facing = abs(dot(NORMAL,VIEW));
		float rim = pow(1.-clamp(facing,0.,1.),3.);
		ray.y += .091+.019*small+.022*broad;
		vec3 world = skyline(normalize(ray),1.02+1.2*rim+.216*wet);
		vec3 inside = vec3(.145,.306,.291);
		if (type!=27) {
			vec3 view_local = normalize(VIEW*(mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)));
			inside = interior(type-16,UV2,view_local,normalize(local_normal));
		}
		float mirror = (.316+.535*rim+.109*wet+.133*(1.-facing))*(1.-.672*night);
		vec3 tint = mix(vec3(.657,.783,.835),vec3(.716,.894,.857),float(type==19));
		vec3 lit = inside*mix(tint,vec3(1.11,.856,.719),night);
		if (type==27) {
			mirror = .527+.253*rim;
			lit *= .789+texture(tile_crown,p*.502).b*.396;
		}
		if (shop_power<.995) {
			float slat = smoothstep(.08,.22,fract(UV2.y*11.));
			lit = mix(vec3(.16,.21,.23)*(.73+.23*slat),lit,shop_power);
		}
		col = mix(lit,world*vec3(.837,.977,1.045),mirror);
		col *= .912+.117*small;
		EMISSION = col*(.071+.752*night*shop_power)+world*mirror*(.161-.139*night);
		metal = .138;
		rough = .191+.061*wet;
	} else if (type==26) {
		vec3 ray = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
		col *= 1.+.096*small+.11*broad;
		col = mix(col,skyline(ray,3.1),.117+.072*wet);
		metal = .391;
		rough = .418+.058*small;
	} else if (type==15) {
		rough = .328+.093*small;
		metal = .24;
		col *= 1.+.089*broad+.054*small;
		// The road traffic shares a single opaque surface, even with the
		// grazing clear-coat highlight. Keep the skylight off the other packs.
		if (coach) {
			vec3 reflected = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
			float rim = pow(1.-clamp(dot(VIEW,NORMAL),0.,1.),3.);
			float sky = smoothstep(-.13,.37,reflected.y+.03*small);
			vec3 gloss = mix(vec3(.129,.206,.183),vec3(.68,.822,.89),sky);
			col = mix(col,gloss,(.051+.218*rim+.043*wet)*(1.-.72*night));
		}
	} else if (type == 2 || type == 8) {
		metal = type==2 ? .54 : .41;
		rough = .284+.075*small;
		col *= 1.+small*.056;
	} else if (type == 3 || type == 13) {
		vec3 r = normalize((INV_VIEW_MATRIX*vec4(reflect(-VIEW,NORMAL),0.)).xyz);
		float sky = smoothstep(-.19,.66,r.y+small*.03);
		float rim = pow(1.-max(dot(VIEW,NORMAL),0.),3.);
		float rail = .5+.5*sin((r.x+r.z)*18.+r.y*4.);
		vec3 reflection = mix(vec3(.23,.34,.31),vec3(.78,.91,.98),sky);
		reflection += vec3(.123)*smoothstep(.856,.99,rail)*sky;
		col = mix(col,reflection,.38+.46*rim);
		col *= .88+.13*sky;
		if (type==3) {
			float light = smoothstep(.29,1.6,local.y);
			vec3 panes = skyline(r,2.16);
			col = mix(col,panes,.318+.236*rim);
			col = mix(col,vec3(1.,.716,.349),night*.752);
			EMISSION = vec3(.827,.41,.102)*night*light*(.72+.11*broad)+panes*(.148-.107*night);
		}
		metal = .16;
		rough = .172;
	} else if (type == 4) {
		vec4 fired = texture(tile_render,p*.818);
		col *= 1.+small*.1+broad*.153+(fired.b-.5)*.437;
		relief = (fired.rg-.5)*.932;
		rough = .654+small*.17;
	} else if (type == 5 || type == 9) {
		if (type==5) { col = mix(col, sqrt(col), .41); }
		vec4 stucco = texture(tile_render,p*.769);
		float base = smoothstep(.17,.95,local.y+.131*broad);
		col *= .916+.084*base+small*.095+(stucco.b-.5)*.501+broad*.149+(stucco.a-.5)*.096;
		relief = (stucco.rg-.5)*(type==9?1.14:.784);
		rough = .9;
	} else if (type==6 || type==11 || type==21 || type==22) {
		float leaf_detail = smoothstep(.075,.285,texture(grain,p*.942+broad*.021).r-.5);
		col *= 1.+small*.197+broad*.151+leaf_detail*.128;
		if (type>=21) {
			// Weight three projections by the underlying volume normal. A
			// single projection smears into stripes across the crown sides.
			vec3 weight = n*n*n;
			weight /= max(.001,weight.x+weight.y+weight.z);
			vec3 foliage = local*(type==22?.742:.554);
			vec4 shade = texture(tile_crown,foliage.zy)*weight.x
				+texture(tile_crown,foliage.xz+vec2(.51,.28))*weight.y
				+texture(tile_crown,foliage.xy+vec2(.11,.72))*weight.z;
			col *= .957+.624*(shade.b-.497)+.13*(shade.a-.453)+.061*local_normal.y;
			relief = (shade.rg-.5)*.923;
		}
		if (type==6) {
			float veining = texture(grain,p*vec2(.395,1.784)).r-.5;
			col *= 1.+veining*.211;
		}
		// Seasonal pigment affects only foliage. Keep the contrast in
		// the baked vertex lighting and leave dyed indoor furniture alone.
		if (season!=2 && fabric==0 && accent.a==0. && type!=11) {
			float visible = smoothstep(.01,.13,col.g-col.b) * smoothstep(.0,.08,col.g-col.r+.05);
			float deciduous = smoothstep(.41,.78,col.r/max(.03,col.g));
			float bright = .38+.71*col.g+.17*broad;
			float blossom = smoothstep(.055,.28,col.r-col.g)*smoothstep(.37,.6,col.b);
			if (season==0) {
				col = mix(col,vec3(.66,.731,.727)*bright,blossom*.76);
				col = mix(col,vec3(.53,.69,.68)*bright,.43*visible);
				col = mix(col,vec3(.881,.928,.955)*bright,.73*smoothstep(.41,.89,local_normal.y+broad*.41));
			} else if (season==1) {
				col = mix(col,vec3(1.05,.688,.745)*bright,visible*deciduous*smoothstep(-.23,.26,broad+.15));
			} else {
				col = mix(col,mix(vec3(.954,.302,.108),vec3(1.044,.727,.186),smoothstep(-.194,.197,broad))*bright,visible*(.19+.81*deciduous));
			}
		}
		rough = .893;
		SPECULAR = .178;
		// Soft transmitted light keeps the lower branches from going grey.
		EMISSION = col*(.051+.055*(1.-night)*(1.-smoothstep(.12,.87,local_normal.y)));
	} else if (type == 12) {
		vec2 yarn = p*439.;
		float thread = 1.-smoothstep(.8,2.8,max(fwidth(yarn.x),fwidth(yarn.y)));
		float weave = texture(grain,p*6.35).r-.5;
		col *= 1.+weave*.174+small*.103+broad*.084+thread*.031*sin(yarn.x)*sin(yarn.y);
		rough = .92;
	} else if (type == 14) {
		float t = TIME*.193;
		float foam = texture(grain,local.xz*.581+vec2(t,-t*.71)+local.y*.06).r;
		float stream = texture(grain,vec2(local.x+local.z,local.y+t*9.3)*1.47).r;
		vec3 ray = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
		ray.xz += vec2(foam-.5,stream-.5)*.23;
		float rim = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
		float sparkle = smoothstep(.68,.91,stream*.47+foam*.53);
		col = mix(col*(.767+.264*foam+.143*stream),skyline(normalize(ray),1.69),.192+.43*rim);
		EMISSION = (.082+.188*sparkle+.122*rim)*col+vec3(.218)*sparkle;
		rough = .134;
		metal = .153;
	} else if (type == 7) {
		EMISSION = col*(.23+.93*night);
		rough = .3;
	} else {
		col *= 1.+small*.054+broad*.045;
		rough = type==10 ? .874 : .47;
	}
	if (depth_snow>.003 && (type==4 || type==6 || type==9 || type==1 || type==11 || (type>=21 && type<=28))) {
		float slope = smoothstep(.386,.896,local_normal.y+broad*.263+small*.118);
		float cap = slope*depth_snow*(type==1?.376:.808);
		col = mix(col,vec3(.885,.939,.956)*(1.+.124*small+.067*broad),cap);
		rough = mix(rough,.929,cap);
	}
	if (dot(relief,relief)>.000001) {
		vec3 local_slope = n.y>max(n.x,n.z) ? vec3(relief.x,0.,relief.y)
			: (n.x>n.z ? vec3(0.,relief.y,relief.x) : vec3(relief,0.));
		// Facades may be shortened at intersections. Instance scale must
		// change the footprint, not the strength of a surface highlight.
		mat3 rotation = mat3(normalize(MODEL_MATRIX[0].xyz),normalize(MODEL_MATRIX[1].xyz),normalize(MODEL_MATRIX[2].xyz));
		vec3 bump = mat3(VIEW_MATRIX)*rotation*local_slope;
		NORMAL = normalize(NORMAL+(bump-dot(bump,NORMAL)*NORMAL)*(1.-.67*depth_snow));
	}
	ALBEDO = max(vec3(0.),col)*(1.-.079*wet);
	ROUGHNESS = max(.12,rough-wet*.218);
	METALLIC = metal;
}
